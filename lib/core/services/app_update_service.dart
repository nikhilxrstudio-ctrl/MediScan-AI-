import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../data/models/app_update_info.dart';
import '../constants/app_constants.dart';
import '../utils/logger.dart';
import 'device_action_service.dart';

/// Result returned when checking the hosted release manifest against the
/// currently installed app build.
class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.installed,
    required this.latest,
    required this.isUpdateAvailable,
  });

  final InstalledAppInfo installed;
  final AppUpdateInfo latest;
  final bool isUpdateAvailable;
}

/// Checks for hosted MediVault AI releases, downloads APKs with live progress,
/// and invokes the native Android package installer.
class AppUpdateService {
  AppUpdateService({
    required DeviceActionService deviceActionService,
    Dio? dio,
    String manifestUrl = AppConstants.versionManifestUrl,
  }) : _deviceActionService = deviceActionService,
       _manifestUrl = manifestUrl,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(minutes: 4),
               sendTimeout: const Duration(seconds: 20),
               followRedirects: true,
             ),
           );

  final DeviceActionService _deviceActionService;
  final Dio _dio;
  final String _manifestUrl;

  Future<InstalledAppInfo> getInstalledAppInfo() async {
    final nativeInfo = await _deviceActionService.getAppInfo();
    return nativeInfo ??
        const InstalledAppInfo(
          versionName: AppConstants.defaultVersionName,
          buildNumber: AppConstants.defaultBuildNumber,
        );
  }

  /// Fetches the live release manifest and checks if a newer version exists.
  Future<AppUpdateCheckResult> checkForUpdates() async {
    final installed = await getInstalledAppInfo();
    final response = await _fetchManifestResponse();

    final rawData = response.data;
    final Map<String, dynamic> map;
    if (rawData is Map<String, dynamic>) {
      map = rawData;
    } else if (rawData is Map) {
      map = Map<String, dynamic>.from(rawData);
    } else if (rawData is String) {
      final decoded = jsonDecode(rawData);
      if (decoded is! Map) {
        throw const FormatException('Invalid version manifest format.');
      }
      map = Map<String, dynamic>.from(decoded);
    } else {
      throw const FormatException('Empty release manifest received.');
    }

    final latest = AppUpdateInfo.fromJson(map);
    if (latest.apkUrl.isEmpty) {
      throw const FormatException('Release manifest is missing apk_url.');
    }

    final isNewer = latest.isNewerThan(
      currentVersion: installed.versionName,
      currentBuild: installed.buildNumber,
    );

    return AppUpdateCheckResult(
      installed: installed,
      latest: latest,
      isUpdateAvailable: isNewer,
    );
  }

  Future<Response<dynamic>> _fetchManifestResponse() async {
    final options = Options(
      responseType: ResponseType.json,
      headers: const <String, String>{
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    );
    final query = <String, dynamic>{
      't': DateTime.now().millisecondsSinceEpoch,
    };

    try {
      return await _dio.get<dynamic>(
        _manifestUrl,
        queryParameters: query,
        options: options,
      );
    } on DioException catch (primaryError) {
      if (_manifestUrl != AppConstants.versionManifestUrl) {
        rethrow;
      }
      AppLogger.warning(
        'Primary manifest fetch failed ($primaryError), trying raw fallback.',
        tag: 'AppUpdate',
      );
      return _dio.get<dynamic>(
        AppConstants.fallbackVersionManifestUrl,
        queryParameters: query,
        options: options,
      );
    }
  }

  /// Downloads the target APK into the FileProvider cache folder and returns its
  /// local file path once complete.
  Future<String> downloadUpdate(
    AppUpdateInfo update, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    final updatesDir = await _deviceActionService.getUpdatesDirectory();
    if (updatesDir == null || updatesDir.isEmpty) {
      throw StateError('In-app APK updates are only supported on Android.');
    }

    final targetDir = Directory(updatesDir);
    if (!targetDir.existsSync()) {
      targetDir.createSync(recursive: true);
    }

    final sanitizedVersion = update.latestVersion.replaceAll(
      RegExp(r'[^0-9A-Za-z._-]'),
      '_',
    );
    final finalPath =
        '$updatesDir/MediVault-AI-v$sanitizedVersion-${update.buildNumber}.apk';
    final tempPath = '$finalPath.part';

    final tempFile = File(tempPath);
    if (tempFile.existsSync()) {
      tempFile.deleteSync();
    }

    final finalFile = File(finalPath);
    if (finalFile.existsSync() &&
        update.apkSizeBytes > 0 &&
        finalFile.lengthSync() == update.apkSizeBytes) {
      onProgress(update.apkSizeBytes, update.apkSizeBytes);
      return finalPath;
    }
    if (finalFile.existsSync()) {
      finalFile.deleteSync();
    }

    await _dio.download(
      update.apkUrl,
      tempPath,
      cancelToken: cancelToken,
      deleteOnError: true,
      onReceiveProgress: (int received, int total) {
        final effectiveTotal = total > 0 ? total : update.apkSizeBytes;
        onProgress(received, effectiveTotal);
      },
      options: Options(
        receiveTimeout: const Duration(minutes: 6),
        followRedirects: true,
      ),
    );

    if (!tempFile.existsSync() || tempFile.lengthSync() <= 0) {
      throw StateError('Downloaded APK file is empty.');
    }

    if (finalFile.existsSync()) {
      finalFile.deleteSync();
    }
    await tempFile.rename(finalPath);

    AppLogger.info(
      'Downloaded update APK (${finalFile.lengthSync()} bytes) to $finalPath',
      tag: 'AppUpdate',
    );
    return finalPath;
  }

  Future<ApkInstallResult> installDownloadedApk(String filePath) {
    return _deviceActionService.installApk(filePath);
  }

  Future<bool> openWebsiteDownloads() {
    return _deviceActionService.openExternalUrl(
      AppConstants.fallbackWebsiteDownloadUrl,
    );
  }
}
