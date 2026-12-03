package com.example.mediscan_ai

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.CalendarContract
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val DEVICE_ACTIONS_CHANNEL = "com.example.mediscan_ai/device_actions"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEVICE_ACTIONS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openCalendarReminder" -> {
                    val startTimeMs = (call.argument<Number>("startTimeMs"))?.toLong()
                    val endTimeMs = (call.argument<Number>("endTimeMs"))?.toLong()
                    val title = call.argument<String>("title").orEmpty()
                    val description = call.argument<String>("description").orEmpty()
                    val location = call.argument<String>("location").orEmpty()

                    if (startTimeMs == null || endTimeMs == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    result.success(
                        launchAvailableCalendarApp(
                            startTimeMs = startTimeMs,
                            endTimeMs = endTimeMs,
                            title = title,
                            description = description,
                            location = location,
                        ),
                    )
                }

                "dialPhoneNumber" -> {
                    val phoneNumber = call.argument<String>("phoneNumber").orEmpty().trim()
                    if (phoneNumber.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    result.success(launchDialer(phoneNumber))
                }

                "openExternalUrl" -> {
                    val url = call.argument<String>("url").orEmpty().trim()
                    if (!url.startsWith("https://") && !url.startsWith("http://")) {
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    result.success(tryStartActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))))
                }

                "getAppInfo" -> {
                    result.success(readInstalledAppInfo())
                }

                "getUpdatesDirectory" -> {
                    val dir = File(cacheDir, "updates").apply { mkdirs() }
                    result.success(dir.absolutePath)
                }

                "installApk" -> {
                    val filePath = call.argument<String>("filePath").orEmpty().trim()
                    result.success(installDownloadedApk(filePath))
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun readInstalledAppInfo(): Map<String, Any> {
        return try {
            val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            val versionName = packageInfo.versionName ?: "1.0.0"
            val buildNumber = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                packageInfo.longVersionCode.toInt()
            } else {
                @Suppress("DEPRECATION")
                packageInfo.versionCode
            }
            mapOf(
                "versionName" to versionName,
                "buildNumber" to buildNumber,
            )
        } catch (_: Exception) {
            emptyMap()
        }
    }

    private fun installDownloadedApk(filePath: String): String {
        if (filePath.isEmpty()) {
            return "FAILED"
        }
        val apkFile = File(filePath)
        if (!apkFile.exists() || !apkFile.isFile) {
            return "FAILED"
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !packageManager.canRequestPackageInstalls()
        ) {
            val permissionIntent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            tryStartActivity(permissionIntent)
            return "PERMISSION_REQUIRED"
        }

        return try {
            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apkFile,
            )
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (tryStartActivity(installIntent)) {
                "LAUNCHED"
            } else {
                "FAILED"
            }
        } catch (_: Exception) {
            "FAILED"
        }
    }

    private fun launchAvailableCalendarApp(
        startTimeMs: Long,
        endTimeMs: Long,
        title: String,
        description: String,
        location: String,
    ): Boolean {
        val insertIntent = Intent(Intent.ACTION_INSERT).apply {
            data = CalendarContract.Events.CONTENT_URI
            putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, startTimeMs)
            putExtra(CalendarContract.EXTRA_EVENT_END_TIME, endTimeMs)
            putExtra(CalendarContract.Events.TITLE, title)
            if (description.isNotEmpty()) {
                putExtra(CalendarContract.Events.DESCRIPTION, description)
            }
            if (location.isNotEmpty()) {
                putExtra(CalendarContract.Events.EVENT_LOCATION, location)
            }
        }

        if (tryStartActivity(insertIntent)) {
            return true
        }

        val fallbackIntent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("content://com.android.calendar/time/$startTimeMs"),
        )
        return tryStartActivity(fallbackIntent)
    }

    private fun launchDialer(phoneNumber: String): Boolean {
        val dialIntent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$phoneNumber"))
        return tryStartActivity(dialIntent)
    }

    private fun tryStartActivity(intent: Intent): Boolean {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            if (intent.resolveActivity(packageManager) == null) {
                false
            } else {
                startActivity(intent)
                true
            }
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}
