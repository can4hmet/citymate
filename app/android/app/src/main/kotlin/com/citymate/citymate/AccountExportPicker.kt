package com.citymate.citymate

import android.net.Uri
import android.provider.DocumentsContract
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/** The picker grants access to a new document only. Never persist a URI grant. */
class AccountExportPicker(private val activity: FlutterFragmentActivity) :
    MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel

    fun register(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "citymate/account_export")
        channel.setMethodCallHandler(this)
    }

    private var pending: MethodChannel.Result? = null
    private var destination: Uri? = null
    private val createDocument = activity.registerForActivityResult(
        ActivityResultContracts.CreateDocument("application/json")
    ) { uri ->
        val reply = pending ?: return@registerForActivityResult
        pending = null
        when {
            uri == null -> reply.success(false)
            uri.scheme != "content" -> reply.error("destination", null, null)
            else -> {
                destination = uri
                reply.success(true)
            }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "choose" -> {
                if (pending != null || destination != null) {
                    result.error("busy", null, null)
                    return
                }
                pending = result
                try {
                    createDocument.launch("CityMate-${System.currentTimeMillis()}.json")
                } catch (_: RuntimeException) {
                    pending = null
                    result.error("picker", null, null)
                }
            }
            "write" -> {
                val uri = destination
                val request = call.arguments as? Number
                if (uri == null || request == null) {
                    result.error("destination", null, null)
                    return
                }
                destination = null
                thread(name = "CityMateExport") {
                    try {
                        val output = checkNotNull(activity.contentResolver.openOutputStream(uri, "w"))
                        val saved = output.use {
                            val data = requestBytes(request) ?: return@use false
                            try {
                                it.write(data)
                                true
                            } finally {
                                data.fill(0)
                            }
                        }
                        if (!saved) removeNewDocument(uri)
                        result.success(saved)
                    } catch (_: Exception) {
                        removeNewDocument(uri)
                        result.error("write", null, null)
                    }
                }
            }
            "discard" -> {
                val uri = destination
                destination = null
                if (uri == null) {
                    result.success(null)
                } else {
                    thread(name = "CityMateDiscard") {
                        removeNewDocument(uri)
                        result.success(null)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    // Only the writer thread waits. Dart revalidates the account after the
    // provider opens the stream, without blocking the platform thread.
    private fun requestBytes(request: Number): ByteArray? {
        val ready = CountDownLatch(1)
        var data: ByteArray? = null
        activity.runOnUiThread {
            if (activity.isDestroyed || activity.isFinishing) {
                ready.countDown()
                return@runOnUiThread
            }
            channel.invokeMethod("payload", request, object : MethodChannel.Result {
                override fun success(result: Any?) {
                    data = result as? ByteArray
                    ready.countDown()
                }
                override fun error(code: String, message: String?, details: Any?) = ready.countDown()
                override fun notImplemented() = ready.countDown()
            })
        }
        return if (ready.await(20, TimeUnit.SECONDS)) data else null
    }

    // ACTION_CREATE_DOCUMENT always creates a distinct file. Only the URI
    // returned by this invocation is eligible for cleanup after a failure.
    private fun removeNewDocument(uri: Uri) {
        try {
            DocumentsContract.deleteDocument(activity.contentResolver, uri)
        } catch (_: Exception) {
            // A removable volume or a cloud provider may have gone offline.
        }
    }
}
