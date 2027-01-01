package miru.alpha

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// Hosts the in-app update hand-off: the Flutter side downloads the APK, this
/// side hands it to the system package installer through a content:// URI.
///
/// Android 7+ forbids file:// intents between apps, hence the FileProvider
/// (`res/xml/file_paths.xml`, declared in AndroidManifest.xml). Android 8+
/// additionally needs REQUEST_INSTALL_PACKAGES so the installer prompt can
/// appear at all.
class MainActivity : FlutterActivity() {
    private val updateChannel = "miru.alpha/update"
    private val pickDirectoryChannel = "miru.alpha/pickDirectory"
    private val externalPlayerChannel = "miru.alpha/externalPlayer"

    private companion object {
        // A private request code no plugin uses.
        const val PICK_DIRECTORY_CODE = 42701
        const val EXTERNAL_PLAYER_CODE = 42702
        const val VLC = "org.videolan.vlc"
    }

    private var pendingDirectoryResult: MethodChannel.Result? = null
    private var pendingPlayerResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("NO_PATH", "installApk requires a path", null)
                        } else {
                            try {
                                installApk(path)
                                result.success(true)
                            } catch (error: Exception) {
                                result.error("INSTALL_FAILED", error.message, null)
                            }
                        }
                    }
                    "getSupportedAbis" -> {
                        try {
                            result.success(supportedAbis())
                        } catch (error: Exception) {
                            result.error("ABI_UNAVAILABLE", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, externalPlayerChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> openExternalPlayer(call, result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, pickDirectoryChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // file_picker's Android dir intent carries no initial
                    // location, so the system picker never opens at the
                    // previously saved download path. The seed is built here:
                    // a primary-volume path becomes the SAF document URI the
                    // picker honours.
                    "pick" -> {
                        val path = call.argument<String>("initialPath")
                        val initialUri = path?.takeIf { it.isNotBlank() }?.let {
                            DocumentsContract.buildDocumentUri(
                                "com.android.externalstorage.documents",
                                if (it == "/storage/emulated/0") {
                                    "primary:"
                                } else {
                                    "primary:" + it.removePrefix("/storage/emulated/0/")
                                },
                            )
                        }
                        if (initialUri == null) {
                            result.error("NO_URI", "pick requires initialPath", null)
                        } else {
                            try {
                                pickDirectory(initialUri, result)
                            } catch (error: Exception) {
                                result.error("PICK_FAILED", error.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// Answers once the viewer is back: position and duration in ms, or null.
    private fun openExternalPlayer(call: MethodCall, result: MethodChannel.Result) {
        val target = call.argument<String>("package")
        val position = call.argument<Int>("position") ?: 0
        val subtitles = call.argument<List<String>>("subtitles").orEmpty()
            .map(Uri::parse).toTypedArray()
        val uri = try {
            call.argument<String>("path")?.let {
                FileProvider.getUriForFile(this, "$packageName.fileprovider", File(it))
            } ?: Uri.parse(call.argument<String>("url"))
        } catch (error: IllegalArgumentException) {
            result.error("OPEN_FAILED", error.message, null)
            return
        }
        val view = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "video/*")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            putExtra("title", call.argument<String>("title"))
            if (target == VLC) {
                // the activity that reports back
                component = ComponentName(VLC, "$VLC.gui.video.VideoPlayerActivity")
                putExtra("position", position.toLong())
                putExtra("from_start", position == 0)
            } else {
                // MX Player's extras: mpv and most others read them
                setPackage(target)
                putExtra("position", position)
                putExtra("return_result", true)
                putExtra(
                    "headers",
                    call.argument<List<String>>("headers").orEmpty().toTypedArray(),
                )
                if (subtitles.isNotEmpty()) {
                    putExtra("subs", subtitles)
                    putExtra("subs.enable", subtitles.copyOf(1))
                    putExtra(
                        "subs.name",
                        call.argument<List<String>>("subtitleNames").orEmpty().toTypedArray(),
                    )
                }
            }
        }
        pendingPlayerResult?.success(null)
        pendingPlayerResult = null
        try {
            // only while in front: not allowed later
            call.argument<String>("notification")?.let {
                startForegroundService(
                    Intent(this, ExternalPlayerService::class.java)
                        .putExtra(ExternalPlayerService.TEXT, it),
                )
            }
            startActivityForResult(
                if (target == null) Intent.createChooser(view, null) else view,
                EXTERNAL_PLAYER_CODE,
            )
            pendingPlayerResult = result
        } catch (error: ActivityNotFoundException) {
            stopExternalPlayerService()
            result.error("NOT_FOUND", error.message, null)
        } catch (error: Exception) {
            stopExternalPlayerService()
            result.error("OPEN_FAILED", error.message, null)
        }
    }

    private fun stopExternalPlayerService() {
        stopService(Intent(this, ExternalPlayerService::class.java))
    }

    override fun onDestroy() {
        if (isFinishing) stopExternalPlayerService()
        super.onDestroy()
    }

    private fun onExternalPlayerClosed(data: Intent?) {
        stopExternalPlayerService()
        // VLC's own name, then everyone else's
        fun millis(vlc: String, others: String): Long =
            data?.getLongExtra(vlc, 0L)?.takeIf { it > 0 }
                ?: data?.getIntExtra(others, 0)?.toLong()
                ?: 0L
        val position = millis("extra_position", "position")
        pendingPlayerResult?.success(
            if (position > 0) listOf(position, millis("extra_duration", "duration")) else null,
        )
        pendingPlayerResult = null
    }

    private fun pickDirectory(initialUri: Uri, result: MethodChannel.Result) {
        if (pendingDirectoryResult != null) {
            result.error("PICK_IN_PROGRESS", "A directory pick is already open", null)
            return
        }
        pendingDirectoryResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            putExtra(android.provider.DocumentsContract.EXTRA_INITIAL_URI, initialUri)
        }
        startActivityForResult(intent, PICK_DIRECTORY_CODE)
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        if (requestCode == PICK_DIRECTORY_CODE) {
            val pending = pendingDirectoryResult
            pendingDirectoryResult = null
            if (pending != null) {
                val treeUri = data?.data
                if (treeUri != null) {
                    // these two only: any other flag throws
                    val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    try {
                        contentResolver.takePersistableUriPermission(treeUri, flags)
                    } catch (_: SecurityException) {
                        // The provider refused the persistable grant; the
                        // transient one from the pick still covers this run.
                    }
                }
                pending.success(treeUri?.toString())
            }
            return
        }
        if (requestCode == EXTERNAL_PLAYER_CODE) {
            onExternalPlayerClosed(data)
            return
        }
        // Other results (file_picker's own picks) belong to their listeners —
        // super dispatches them.
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun installApk(path: String) {
        val file = File(path)
        if (!file.exists()) error("APK not found: $path")

        val uri: Uri = FileProvider.getUriForFile(
            this,
            "$packageName.fileprovider",
            file,
        )
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(intent)
    }

    /**
     * The ABIs this build can run, most preferred first.
     *
     * Dart cannot ask Android which ABIs it supports, and the update feed
     * carries one APK per ABI — choosing one by name needs this list, or a
     * device is handed an APK it cannot install
     * (INSTALL_FAILED_NO_MATCHING_ABIS).
     */
    private fun supportedAbis(): List<String> =
        android.os.Build.SUPPORTED_ABIS.toList()
}