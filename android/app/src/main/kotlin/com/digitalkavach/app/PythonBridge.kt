package com.digitalkavach.app

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.system.Os
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.UUID
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Android/Kotlin MethodChannel bridge for the Digital Kavach Python engine.
 *
 * Channel: `com.digitalkavach.app/python_engine`
 * Methods: `initialize`, `health`, `scan`, `shutdown`
 *
 * Uses reflection to bind Chaquopy (`com.chaquo.python.Python`) when linked,
 * so the Android project compiles cleanly both before and after enabling the
 * Chaquopy Gradle plugin (see docs/architecture/phase_01_chaquopy_gradle_patch.md).
 * When Chaquopy is not linked, all calls return explicit `runtime_unavailable`
 * JSON envelopes and NEVER return a false SAFE result.
 */
class PythonBridge(
    private val context: Context,
    flutterEngine: FlutterEngine
) {
    private val channel = MethodChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        CHANNEL_NAME
    )
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val disposed = AtomicBoolean(false)

    @Volatile
    private var adapterInstance: Any? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (disposed.get()) {
                result.success(
                    buildErrorEnvelope(
                        status = "runtime_unavailable",
                        code = "bridge_disposed",
                        message = "Python bridge has been disposed",
                        retryable = true
                    )
                )
                return@setMethodCallHandler
            }

            when (call.method) {
                "initialize" -> runAsync(result) { handleInitialize() }
                "health" -> runAsync(result) { handleHealth() }
                "scan" -> {
                    val requestJson = call.argument<String>("requestJson")
                    if (requestJson.isNullOrBlank()) {
                        result.success(
                            buildErrorEnvelope(
                                status = "error",
                                code = "invalid_request",
                                message = "requestJson argument is required",
                                retryable = false
                            )
                        )
                    } else {
                        runAsync(result) { handleScan(requestJson) }
                    }
                }
                "shutdown" -> runAsync(result) { handleShutdown() }
                else -> result.notImplemented()
            }
        }
    }

    fun dispose() {
        if (disposed.compareAndSet(false, true)) {
            channel.setMethodCallHandler(null)
            executor.execute {
                try {
                    adapterInstance?.let { invokePyMethod(it, "shutdown") }
                } catch (_: Exception) {
                } finally {
                    adapterInstance = null
                }
            }
            executor.shutdown()
        }
    }

    private fun runAsync(result: MethodChannel.Result, block: () -> String) {
        executor.execute {
            val json = try {
                block()
            } catch (e: Exception) {
                Log.w(TAG, "Bridge execution error: ${e.javaClass.simpleName}")
                buildErrorEnvelope(
                    status = "error",
                    code = "bridge_error",
                    message = "Native bridge error (${e.javaClass.simpleName})",
                    retryable = false
                )
            }
            mainHandler.post {
                if (!disposed.get()) {
                    result.success(json)
                }
            }
        }
    }

    private fun ensureAdapter(): Pair<Any?, String?> {
        adapterInstance?.let { return Pair(it, null) }

        val install = PythonResourceInstaller.ensureInstalled(context)
        if (!install.ok) {
            return Pair(null, install.message)
        }

        return try {
            Os.setenv("DK_KB_DIR", install.kbDir.absolutePath, true)
            Os.setenv("DK_DB_PATH", install.dbPath.absolutePath, true)
            Os.setenv("DK_MODELS_DIR", install.modelsDir.absolutePath, true)
            Os.setenv("DK_DATA_DIR", install.baseDir.absolutePath, true)

            val pythonCls = Class.forName("com.chaquo.python.Python")
            val isStarted = pythonCls.getMethod("isStarted").invoke(null) as Boolean
            if (!isStarted) {
                val platformCls = Class.forName("com.chaquo.python.android.AndroidPlatform")
                val platform = platformCls.getConstructor(Context::class.java).newInstance(context)
                val basePlatformCls = Class.forName("com.chaquo.python.Python\$Platform")
                pythonCls.getMethod("start", basePlatformCls).invoke(null, platform)
            }

            val py = pythonCls.getMethod("getInstance").invoke(null)
            val module = py.javaClass.getMethod("getModule", String::class.java)
                .invoke(py, "mobile_bridge")
            val adapter = module.javaClass.getMethod("callAttr", String::class.java, Array<Any?>::class.java)
                .invoke(module, "MobileDetectionAdapter", emptyArray<Any?>())
            adapterInstance = adapter
            Pair(adapter, null)
        } catch (_: ClassNotFoundException) {
            Pair(
                null,
                "Embedded Python runtime (Chaquopy) is not enabled in this build"
            )
        } catch (e: Exception) {
            Pair(null, "Python runtime init failed (${e.javaClass.simpleName})")
        }
    }

    private fun invokePyMethod(target: Any, methodName: String, vararg args: Any?): Any? {
        val callAttr = target.javaClass.getMethod(
            "callAttr",
            String::class.java,
            Array<Any?>::class.java
        )
        return callAttr.invoke(target, methodName, args)
    }

    private fun handleInitialize(): String {
        val (adapter, error) = ensureAdapter()
        if (adapter == null) {
            return buildUnavailableHealth(error ?: "Runtime unavailable")
        }
        invokePyMethod(adapter, "initialize")
        return invokePyMethod(adapter, "health_json")?.toString()
            ?: buildUnavailableHealth("Empty health response")
    }

    private fun handleHealth(): String {
        val (adapter, error) = ensureAdapter()
        if (adapter == null) {
            return buildUnavailableHealth(error ?: "Runtime unavailable")
        }
        return invokePyMethod(adapter, "health_json")?.toString()
            ?: buildUnavailableHealth("Empty health response")
    }

    private fun handleScan(requestJson: String): String {
        val (adapter, error) = ensureAdapter()
        if (adapter == null) {
            val reqId = extractRequestId(requestJson)
            return buildErrorEnvelope(
                requestId = reqId,
                status = "runtime_unavailable",
                code = "engine_unavailable",
                message = error ?: "Embedded Python runtime unavailable",
                retryable = true
            )
        }
        return invokePyMethod(adapter, "scan_json", requestJson)?.toString()
            ?: buildErrorEnvelope(
                requestId = extractRequestId(requestJson),
                status = "error",
                code = "empty_response",
                message = "Python engine returned null response",
                retryable = false
            )
    }

    private fun handleShutdown(): String {
        adapterInstance?.let {
            try {
                invokePyMethod(it, "shutdown")
            } catch (_: Exception) {
            }
        }
        adapterInstance = null
        return JSONObject().put("ok", true).toString()
    }

    private fun extractRequestId(requestJson: String): String {
        return try {
            val obj = JSONObject(requestJson)
            obj.optString("request_id", "").ifBlank { UUID.randomUUID().toString() }
        } catch (_: Exception) {
            UUID.randomUUID().toString()
        }
    }

    private fun buildUnavailableHealth(reason: String): String {
        return JSONObject()
            .put("schema_version", SCHEMA_VERSION)
            .put("status", "unavailable")
            .put("init_error", reason)
            .put(
                "runtime",
                JSONObject()
                    .put("engine_initialized", false)
                    .put("offline_capable", true)
                    .put("android_runtime_verified", false)
            )
            .toString()
    }

    private fun buildErrorEnvelope(
        requestId: String = UUID.randomUUID().toString(),
        status: String,
        code: String,
        message: String,
        retryable: Boolean
    ): String {
        return JSONObject()
            .put("schema_version", SCHEMA_VERSION)
            .put("request_id", requestId)
            .put("status", status)
            .put("result", JSONObject.NULL)
            .put(
                "error",
                JSONObject()
                    .put("code", code)
                    .put("message", message)
                    .put("retryable", retryable)
            )
            .put("duration_ms", 0.0)
            .toString()
    }

    companion object {
        const val CHANNEL_NAME = "com.digitalkavach.app/python_engine"
        const val SCHEMA_VERSION = "1.0.0"
        private const val TAG = "KavachPyBridge"
    }
}
