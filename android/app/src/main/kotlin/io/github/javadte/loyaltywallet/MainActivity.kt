package io.github.javadte.loyaltywallet

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException

/**
 * Receives a card file that another app sends to Loyalty Wallet, for example
 * one opened from the share sheet or a file manager.
 *
 * This code only reads the file's bytes (up to a size limit) and hands them to
 * the Dart side. It never opens, runs or parses the file.
 */
class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var pendingUri: Uri? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // After Android restarts the app it hands back the old intent. Only a
        // fresh launch carries a new file.
        if (savedInstanceState == null) {
            rememberFile(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)

        if (rememberFile(intent)) {
            channel?.invokeMethod("fileAvailable", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val methods = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methods.setMethodCallHandler { call, result ->
            if (call.method == "takeFile") {
                takeFile(result)
            } else {
                result.notImplemented()
            }
        }
        channel = methods
    }

    /** Remembers the file in [intent], if it has one. Returns true if it did. */
    private fun rememberFile(intent: Intent?): Boolean {
        if (intent == null) return false

        // Opening the app again from the recent apps list replays the old
        // intent. That is not a new file.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) {
            return false
        }

        val uri: Uri? = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> sharedStream(intent)
            else -> null
        }

        // Only files handed over by another app. Never a web address or a
        // path on the phone.
        if (uri == null || uri.scheme != "content") return false

        pendingUri = uri
        return true
    }

    private fun sharedStream(intent: Intent): Uri? {
        if (Build.VERSION.SDK_INT >= 33) {
            return intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        }

        @Suppress("DEPRECATION")
        return intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
    }

    /** Sends the waiting file's bytes to Dart once, then forgets it. */
    private fun takeFile(result: MethodChannel.Result) {
        val uri = pendingUri
        pendingUri = null

        if (uri == null) {
            result.success(null)
            return
        }

        Thread {
            val reply: Map<String, Any> = try {
                val bytes = readLimited(uri)

                if (bytes == null) {
                    mapOf("error" to "too_large")
                } else {
                    mapOf("bytes" to bytes)
                }
            } catch (e: Exception) {
                mapOf("error" to "unreadable")
            }

            runOnUiThread { result.success(reply) }
        }.start()
    }

    /** Reads the file, or returns null if it is bigger than [MAX_FILE_BYTES]. */
    private fun readLimited(uri: Uri): ByteArray? {
        val input = contentResolver.openInputStream(uri)
            ?: throw IOException("The file could not be opened.")

        input.use { stream ->
            val out = ByteArrayOutputStream()
            val buffer = ByteArray(8192)

            while (true) {
                val read = stream.read(buffer)

                if (read < 0) break

                out.write(buffer, 0, read)

                if (out.size() > MAX_FILE_BYTES) return null
            }

            return out.toByteArray()
        }
    }

    companion object {
        private const val CHANNEL = "io.github.javadte.loyaltywallet/incoming"

        // Keep in step with CardShareCodec.maxFileBytes in the Dart code.
        private const val MAX_FILE_BYTES = 5 * 1024 * 1024
    }
}
