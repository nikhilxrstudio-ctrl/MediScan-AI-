/// Metadata for the latest hosted MediVault AI release manifest (`version.json`).
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.buildNumber,
    required this.versionTag,
    required this.versionTitle,
    required this.apkUrl,
    required this.apkSizeBytes,
    required this.releaseNotes,
    this.releasedAt = '',
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    final latestVersion = (json['latest_version'] as String?)?.trim() ?? '0.0.0';
    final rawBuild = json['build_number'];
    final buildNumber = rawBuild is int
        ? rawBuild
        : int.tryParse(rawBuild?.toString() ?? '') ?? 0;
    final versionTag = (json['version_tag'] as String?)?.trim() ?? '';
    final versionTitle = (json['version_name'] as String?)?.trim() ?? '';
    final apkUrl = (json['apk_url'] as String?)?.trim() ?? '';
    final rawSize = json['apk_size_bytes'];
    final apkSizeBytes = rawSize is int
        ? rawSize
        : int.tryParse(rawSize?.toString() ?? '') ?? 0;
    final releasedAt = (json['released_at'] as String?)?.trim() ?? '';
    final rawNotes = json['release_notes'];
    final releaseNotes = rawNotes is List
        ? rawNotes
            .map((dynamic e) => e.toString().trim())
            .where((String line) => line.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    return AppUpdateInfo(
      latestVersion: latestVersion,
      buildNumber: buildNumber,
      versionTag: versionTag.isNotEmpty
          ? versionTag
          : 'v$latestVersion+$buildNumber',
      versionTitle: versionTitle.isNotEmpty
          ? (versionTitle.contains('($buildNumber)')
                ? versionTitle
                : '$versionTitle ($buildNumber)')
          : 'MediVault AI $latestVersion($buildNumber)',
      apkUrl: apkUrl,
      apkSizeBytes: apkSizeBytes,
      releaseNotes: releaseNotes,
      releasedAt: releasedAt,
    );
  }

  final String latestVersion;
  final int buildNumber;
  final String versionTag;
  final String versionTitle;
  final String apkUrl;
  final int apkSizeBytes;
  final List<String> releaseNotes;
  final String releasedAt;

  String get displayVersion => '$latestVersion($buildNumber)';

  String get formattedSize {
    if (apkSizeBytes <= 0) return 'Release APK';
    final megabytes = apkSizeBytes / (1024 * 1024);
    return '${megabytes.toStringAsFixed(1)} MB';
  }

  /// Returns true when this manifest represents a newer release than the
  /// installed [currentVersion] + [currentBuild].
  bool isNewerThan({
    required String currentVersion,
    required int currentBuild,
  }) {
    final comparison = _compareSemanticVersions(latestVersion, currentVersion);
    if (comparison > 0) return true;
    if (comparison < 0) return false;
    return buildNumber > currentBuild;
  }

  static int _compareSemanticVersions(String a, String b) {
    final partsA = _parseVersionParts(a);
    final partsB = _parseVersionParts(b);
    final maxLen = partsA.length > partsB.length ? partsA.length : partsB.length;
    for (var i = 0; i < maxLen; i++) {
      final segA = i < partsA.length ? partsA[i] : 0;
      final segB = i < partsB.length ? partsB[i] : 0;
      if (segA != segB) {
        return segA.compareTo(segB);
      }
    }
    return 0;
  }

  static List<int> _parseVersionParts(String version) {
    final clean = version.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
    return clean
        .split('.')
        .map((String segment) => int.tryParse(segment.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList(growable: false);
  }
}
