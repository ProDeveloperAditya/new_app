package com.example.ministry_of_truth

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.ministryoftruth/share"
    private var sharedFilePath: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getSharedFile" -> {
                    result.success(sharedFilePath)
                    sharedFilePath = null // Clear after reading
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIncomingIntent(intent)
    }

    private fun handleIncomingIntent(intent: Intent?) {
        if (intent == null) return

        when (intent.action) {
            Intent.ACTION_SEND -> {
                if (intent.type?.startsWith("image/") == true || intent.type?.startsWith("video/") == true) {
                    val uri: Uri? = intent.getParcelableExtra(Intent.EXTRA_STREAM)
                    if (uri != null) {
                        // Copy to cache so Flutter can access it
                        val inputStream = contentResolver.openInputStream(uri)
                        if (inputStream != null) {
                            val extension = if (intent.type?.startsWith("video/") == true) ".mp4" else ".jpg"
                            val tempFile = java.io.File(cacheDir, "shared_media$extension")
                            tempFile.outputStream().use { output ->
                                inputStream.copyTo(output)
                            }
                            inputStream.close()
                            sharedFilePath = tempFile.absolutePath
                        }
                    }
                } else if (intent.type == "text/plain") {
                    sharedFilePath = intent.getStringExtra(Intent.EXTRA_TEXT)
                }
            }
        }
    }
}
