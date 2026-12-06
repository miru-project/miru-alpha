package miru.alpha

import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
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

    private companion object {
        // A private request code no plugin uses.
        const val PICK_DIRECTORY_CODE = 42701
    }

    private var pendingDirectoryResult: MethodChannel.Result? = null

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
                    val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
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