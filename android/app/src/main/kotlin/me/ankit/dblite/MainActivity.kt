package me.ankit.dblite

import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "me.ankit.dblite/file_intent"
    private var pendingFilePath: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialFile" -> {
                    val path = pendingFilePath
                    pendingFilePath = null
                    result.success(path)
                }
                else -> result.notImplemented()
            }
        }

        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val action = intent.action
        if (Intent.ACTION_VIEW == action) {
            val uri = intent.data ?: return
            val resolvedPath = resolveUriToFile(uri)
            if (resolvedPath != null) {
                pendingFilePath = resolvedPath
                flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                    MethodChannel(messenger, CHANNEL).invokeMethod("onFileOpened", resolvedPath)
                }
            }
        }
    }

    private fun resolveUriToFile(uri: Uri): String? {
        return try {
            if ("file".equals(uri.scheme, ignoreCase = true)) {
                return uri.path
            }

            var displayName: String? = null
            if ("content".equals(uri.scheme, ignoreCase = true)) {
                val cursor = contentResolver.query(uri, null, null, null, null)
                cursor?.use {
                    if (it.moveToFirst()) {
                        val nameIndex = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        if (nameIndex >= 0) {
                            displayName = it.getString(nameIndex)
                        }
                    }
                }
            }

            if (displayName.isNullOrBlank()) {
                val lastSegment = uri.lastPathSegment
                displayName = if (!lastSegment.isNullOrBlank() && lastSegment.contains(".")) {
                    lastSegment
                } else {
                    "imported_${System.currentTimeMillis()}.db"
                }
            }

            val importDir = File(cacheDir, "imported_databases")
            if (!importDir.exists()) {
                importDir.mkdirs()
            }

            val destFile = File(importDir, displayName)
            contentResolver.openInputStream(uri)?.use { inputStream ->
                FileOutputStream(destFile).use { outputStream ->
                    inputStream.copyTo(outputStream)
                }
            }
            destFile.absolutePath
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }
}
