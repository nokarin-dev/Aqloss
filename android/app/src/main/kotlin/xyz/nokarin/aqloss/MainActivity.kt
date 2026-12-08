package xyz.nokarin.aqloss

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {

    private val fileOpenChannel = "xyz.nokarin.aqloss/file_open"
    private var flutterFileChannel: MethodChannel? = null
    private var pendingFilePath: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initAudioContext(applicationContext)
        MediaControlsPlugin.register(this, flutterEngine.dartExecutor.binaryMessenger)
        AudioRoutePlugin.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)

        flutterFileChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            fileOpenChannel,
        )
        // Flush pending path from onCreate
        pendingFilePath?.let { path ->
            flutterFileChannel?.invokeMethod("openFile", path)
            pendingFilePath = null
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    // Intent handling
    private fun handleIntent(intent: Intent?) {
        if (intent?.action != Intent.ACTION_VIEW) return
        val uri = intent.data ?: return
        val path = resolveToLocalPath(uri) ?: return

        val ch = flutterFileChannel
        if (ch != null) {
            ch.invokeMethod("openFile", path)
        } else {
            pendingFilePath = path
        }
    }

    private fun resolveToLocalPath(uri: Uri): String? = when (uri.scheme) {
        "file" -> uri.path
        "content" -> copyContentToCache(uri)
        else -> null
    }

    private fun copyContentToCache(uri: Uri): String? {
        var destination: File? = null
        return try {
            val extension = queryFileName(uri)
                ?.substringAfterLast('.', "")
                ?.takeIf { it.matches(Regex("[A-Za-z0-9]{1,10}")) }
                ?.let { ".$it".lowercase() }
                ?: ""
            val cacheRoot = cacheDir.canonicalFile
            val dest = File.createTempFile("aqloss_import_", extension, cacheRoot)
            destination = dest

            // Never use a provider-controlled display name as a filesystem path.
            if (dest.canonicalFile.parentFile != cacheRoot) {
                dest.delete()
                return null
            }

            val input = contentResolver.openInputStream(uri) ?: run {
                dest.delete()
                return null
            }
            input.use { source ->
                FileOutputStream(dest).use { output -> source.copyTo(output) }
            }
            dest.absolutePath
        } catch (_: Exception) {
            destination?.delete()
            null
        }
    }

    private fun queryFileName(uri: Uri): String? = try {
        contentResolver.query(uri, null, null, null, null)?.use { c ->
            val i = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (c.moveToFirst() && i >= 0) c.getString(i) else null
        }
    } catch (_: Exception) { null }

    // Native init
    private external fun initAudioContext(context: Any)

    companion object {
        init { System.loadLibrary("aqloss_rust_core") }
    }
}