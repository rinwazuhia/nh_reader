package com.nhreader.nh_reader

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val STORAGE_CHANNEL = "com.nhreader.nh_reader/storage"
        private const val UPDATER_CHANNEL = "com.nhreader.nh_reader/updater"
        private const val REQ_LEGACY_STORAGE = 2101
        private const val REQ_MANAGE_STORAGE = 2102
        private const val REQ_PICK_DIR = 2103
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingPickDirResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STORAGE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPublicDownloadsDir" -> {
                        @Suppress("DEPRECATION")
                        val dir = Environment.getExternalStoragePublicDirectory(
                            Environment.DIRECTORY_DOWNLOADS
                        )
                        result.success(dir.absolutePath)
                    }
                    "getInternalStorageDir" -> {
                        @Suppress("DEPRECATION")
                        val dir = Environment.getExternalStorageDirectory()
                        result.success(dir.absolutePath)
                    }
                    "ensureStoragePermission" -> handleEnsureStoragePermission(result)
                    "pickDirectory" -> handlePickDirectory(result)
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersionInfo" -> result.success(getAppVersionInfo())
                    "canRequestPackageInstalls" -> result.success(canInstallPackages())
                    "openUnknownSourcesSettings" -> result.success(openUnknownSourcesSettings())
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_PATH", "APK path is required", null)
                        } else {
                            result.success(installApk(path))
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getAppVersionInfo(): Map<String, Any> {
        val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(packageName, 0)
        }
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pkgInfo.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            pkgInfo.versionCode
        }
        val versionName = pkgInfo.versionName ?: "1.0.0"
        return mapOf(
            "versionName" to versionName,
            "versionCode" to versionCode,
            "supportedAbis" to Build.SUPPORTED_ABIS.toList(),
        )
    }

    private fun canInstallPackages(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openUnknownSourcesSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return true
        }
        return try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun installApk(path: String): Boolean {
        return try {
            val file = File(path)
            if (!file.exists()) return false
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun handlePickDirectory(result: MethodChannel.Result) {
        if (pendingPickDirResult != null) {
            result.error("BUSY", "Folder picker already in progress", null)
            return
        }
        pendingPickDirResult = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_PICK_DIR)
        } catch (_: ActivityNotFoundException) {
            pendingPickDirResult = null
            result.error("NO_PICKER", "No folder picker available on this device", null)
        }
    }

    private fun resolveTreeUriToPath(treeUri: Uri): String? {
        val docId = try {
            DocumentsContract.getTreeDocumentId(treeUri)
        } catch (_: Exception) {
            return null
        }
        when (treeUri.authority) {
            "com.android.externalstorage.documents" -> {
                val idx = docId.indexOf(':')
                val volume = if (idx >= 0) docId.substring(0, idx) else docId
                val relPath = if (idx >= 0 && idx + 1 < docId.length) {
                    docId.substring(idx + 1).trimStart('/')
                } else {
                    ""
                }
                if (volume.equals("primary", ignoreCase = true)) {
                    @Suppress("DEPRECATION")
                    val root = Environment.getExternalStorageDirectory().absolutePath
                    return if (relPath.isEmpty()) root else "$root/$relPath"
                }
                if (volume.equals("home", ignoreCase = true)) {
                    @Suppress("DEPRECATION")
                    val docs = Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_DOCUMENTS
                    ).absolutePath
                    return if (relPath.isEmpty()) docs else "$docs/$relPath"
                }
                return null
            }
            "com.android.providers.downloads.documents" -> {
                if (docId == "downloads") {
                    @Suppress("DEPRECATION")
                    return Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_DOWNLOADS
                    ).absolutePath
                }
                if (docId.startsWith("raw:")) {
                    return docId.removePrefix("raw:")
                }
                return null
            }
            else -> return null
        }
    }

    private fun handleEnsureStoragePermission(result: MethodChannel.Result) {
        if (pendingPermissionResult != null) {
            result.error("BUSY", "Storage permission request already in progress", null)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            if (Environment.isExternalStorageManager()) {
                result.success(true)
                return
            }
            pendingPermissionResult = result
            try {
                val intent = Intent(
                    Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.parse("package:$packageName")
                )
                @Suppress("DEPRECATION")
                startActivityForResult(intent, REQ_MANAGE_STORAGE)
            } catch (_: ActivityNotFoundException) {
                try {
                    val fallback = Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION)
                    @Suppress("DEPRECATION")
                    startActivityForResult(fallback, REQ_MANAGE_STORAGE)
                } catch (_: Exception) {
                    pendingPermissionResult = null
                    result.success(false)
                }
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val writeGranted = checkSelfPermission(
                Manifest.permission.WRITE_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
            val readGranted = checkSelfPermission(
                Manifest.permission.READ_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
            if (writeGranted && readGranted) {
                result.success(true)
                return
            }
            pendingPermissionResult = result
            requestPermissions(
                arrayOf(
                    Manifest.permission.WRITE_EXTERNAL_STORAGE,
                    Manifest.permission.READ_EXTERNAL_STORAGE
                ),
                REQ_LEGACY_STORAGE
            )
        } else {
            result.success(true)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == REQ_LEGACY_STORAGE) {
            val granted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_MANAGE_STORAGE) {
            val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                Environment.isExternalStorageManager()
            } else {
                true
            }
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            return
        }
        if (requestCode == REQ_PICK_DIR) {
            val cb = pendingPickDirResult
            pendingPickDirResult = null
            if (resultCode != RESULT_OK || data?.data == null) {
                cb?.success(null)
                return
            }
            val resolved = resolveTreeUriToPath(data.data!!)
            if (resolved != null) {
                cb?.success(resolved)
            } else {
                cb?.error(
                    "UNSUPPORTED_LOCATION",
                    "Please choose a folder in Internal Storage (SD card and cloud folders are not supported).",
                    null
                )
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}
