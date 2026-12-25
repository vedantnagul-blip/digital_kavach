package com.digitalkavach.app

import android.content.Context
import android.util.Log
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest

/**
 * Atomically provisions the SHA-256-verified Digital Kavach knowledge-base
 * resources into app-private storage (`filesDir/kavach_py/`).
 */
object PythonResourceInstaller {
    private const val TAG = "KavachPyInstaller"
    private const val ASSET_ROOT = "kavach_py"
    private const val ASSET_MANIFEST = "$ASSET_ROOT/PACKAGE_MANIFEST.json"
    private const val ASSET_KB_DIR = "$ASSET_ROOT/knowledge_base"
    private const val PREFS_NAME = "kavach_py_resources"
    private const val KEY_MANIFEST_HASH = "manifest_sha256"

    private val REQUIRED_KB_FILES = listOf(
        "brand_domains.json",
        "verified_domains.json",
        "indian_scam_patterns.json",
        "scam_taxonomy.json",
        "imported_rules_v5_original.json"
    )

    data class InstallStatus(
        val ok: Boolean,
        val baseDir: File,
        val kbDir: File,
        val dbPath: File,
        val modelsDir: File,
        val message: String
    )

    fun ensureInstalled(context: Context): InstallStatus {
        val baseDir = File(context.filesDir, "kavach_py")
        val kbDir = File(baseDir, "knowledge_base")
        val dbDir = File(baseDir, "db")
        val modelsDir = File(baseDir, "models")
        val dbPath = File(dbDir, "digital_kavach.db")

        return try {
            kbDir.mkdirs()
            dbDir.mkdirs()
            modelsDir.mkdirs()

            val manifestBytes = context.assets.open(ASSET_MANIFEST).use { it.readBytes() }
            val manifestSha = sha256Hex(manifestBytes)
            val manifestJson = JSONObject(String(manifestBytes, Charsets.UTF_8))
            val fileHashes = manifestJson.optJSONObject("file_sha256")
                ?: return InstallStatus(
                    ok = false,
                    baseDir = baseDir,
                    kbDir = kbDir,
                    dbPath = dbPath,
                    modelsDir = modelsDir,
                    message = "PACKAGE_MANIFEST.json missing file_sha256 section"
                )

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val installedHash = prefs.getString(KEY_MANIFEST_HASH, null)

            if (installedHash == manifestSha && verifyAllExisting(kbDir, fileHashes)) {
                return InstallStatus(
                    ok = true,
                    baseDir = baseDir,
                    kbDir = kbDir,
                    dbPath = dbPath,
                    modelsDir = modelsDir,
                    message = "Already installed and SHA-256 verified"
                )
            }

            for (fileName in REQUIRED_KB_FILES) {
                val expectedSha = fileHashes.optString("knowledge_base/$fileName", "")
                if (expectedSha.length != 64) {
                    return InstallStatus(
                        ok = false,
                        baseDir = baseDir,
                        kbDir = kbDir,
                        dbPath = dbPath,
                        modelsDir = modelsDir,
                        message = "Missing expected SHA-256 for $fileName"
                    )
                }

                val tempFile = File(kbDir, "$fileName.tmp")
                val targetFile = File(kbDir, fileName)
                context.assets.open("$ASSET_KB_DIR/$fileName").use { input ->
                    FileOutputStream(tempFile).use { output ->
                        input.copyTo(output)
                        output.fd.sync()
                    }
                }

                val actualSha = sha256File(tempFile)
                if (!actualSha.equals(expectedSha, ignoreCase = true)) {
                    tempFile.delete()
                    return InstallStatus(
                        ok = false,
                        baseDir = baseDir,
                        kbDir = kbDir,
                        dbPath = dbPath,
                        modelsDir = modelsDir,
                        message = "SHA-256 mismatch for $fileName"
                    )
                }

                if (targetFile.exists()) {
                    targetFile.delete()
                }
                if (!tempFile.renameTo(targetFile)) {
                    tempFile.delete()
                    return InstallStatus(
                        ok = false,
                        baseDir = baseDir,
                        kbDir = kbDir,
                        dbPath = dbPath,
                        modelsDir = modelsDir,
                        message = "Atomic rename failed for $fileName"
                    )
                }
            }

            prefs.edit().putString(KEY_MANIFEST_HASH, manifestSha).apply()
            InstallStatus(
                ok = true,
                baseDir = baseDir,
                kbDir = kbDir,
                dbPath = dbPath,
                modelsDir = modelsDir,
                message = "Installed and verified ${REQUIRED_KB_FILES.size} KB files"
            )
        } catch (e: Exception) {
            Log.w(TAG, "KB resource install failed: ${e.javaClass.simpleName}")
            InstallStatus(
                ok = false,
                baseDir = baseDir,
                kbDir = kbDir,
                dbPath = dbPath,
                modelsDir = modelsDir,
                message = "Resource install failed (${e.javaClass.simpleName})"
            )
        }
    }

    private fun verifyAllExisting(kbDir: File, fileHashes: JSONObject): Boolean {
        for (fileName in REQUIRED_KB_FILES) {
            val file = File(kbDir, fileName)
            val expected = fileHashes.optString("knowledge_base/$fileName", "")
            if (!file.isFile || expected.length != 64) return false
            if (!sha256File(file).equals(expected, ignoreCase = true)) return false
        }
        return true
    }

    private fun sha256File(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buf = ByteArray(16 * 1024)
            while (true) {
                val read = input.read(buf)
                if (read <= 0) break
                digest.update(buf, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    private fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { "%02x".format(it) }
    }
}
