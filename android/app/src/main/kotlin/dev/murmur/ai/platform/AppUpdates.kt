package dev.murmur.ai.platform

import android.content.Context
import android.content.Intent
import android.content.BroadcastReceiver
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.security.MessageDigest

/** GitHub is used only to fetch Murmur releases. Never receives audio or stats. */
class AppUpdates(private val context: Context) {
    private val prefs = context.getSharedPreferences("murmur_updates", Context.MODE_PRIVATE)
    private val folder = File(context.filesDir, "updates").apply { mkdirs() }
    private val apk = File(folder, "Murmur.apk")
    private val metadata = File(folder, "release.json")
    private val partial = File(folder, "download.apk")
    private val releases = GitHubReleaseClient()

    @Synchronized fun check(force: Boolean = false): Map<String, Any> {
        cleanAfterUpdate()
        var release = runCatching { cachedRelease() }.getOrNull()
        var warning: UpdateFailure? = null
        if (force || release == null || System.currentTimeMillis() - prefs.getLong("checked", 0) > 6 * 3600000L) {
            try {
                val latest = releases.latest()
                val staged = File(folder, "release.json.tmp")
                try {
                    staged.writeText(JSONObject().put("tag_name", latest.tag).put("assets",
                        org.json.JSONArray().put(JSONObject().put("name", "Murmur.apk")
                            .put("browser_download_url", latest.url).put("size", latest.size)
                            .put("digest", "sha256:${latest.sha256}"))).toString())
                    check(staged.renameTo(metadata)) { "Cannot save update metadata" }
                } finally { staged.delete() }
                release = latest
                prefs.edit().putLong("checked", System.currentTimeMillis()).apply()
            } catch (error: UpdateFailure) {
                if (release == null) throw error
                warning = error
            }
        }
        val info = checkNotNull(release)
        val current = context.packageManager.getPackageInfo(context.packageName, 0).versionName.orEmpty()
        val available = newer(info.tag, current)
        if (apk.isFile && context.packageManager.getPackageArchiveInfo(apk.path, 0)?.versionName != info.tag.removePrefix("v")) apk.delete()
        return mutableMapOf<String, Any>("available" to available, "version" to info.tag,
            "current" to current, "downloaded" to (available && apk.isFile),
            "stale" to (warning != null)).apply {
                warning?.let {
                    put("warningCode", it.code)
                    it.httpStatus?.let { status -> put("warningStatus", status) }
                }
            }
    }

    @Synchronized fun download(): Map<String, Any> {
        val status = check()
        if (status["available"] != true) return status
        val release = cachedRelease()
        val digest = release.sha256
        val expected = release.size
        val url = release.url
        try {
            val connection = releases.connect(url)
            val hash = MessageDigest.getInstance("SHA-256")
            var size = 0L
            try {
                val stream = try { connection.inputStream } catch (error: IOException) {
                    throw GitHubReleaseClient.networkFailure(error)
                }
                stream.use { input -> partial.outputStream().buffered().use { output ->
                    val buffer = ByteArray(65536)
                    while (true) {
                        val read = try { input.read(buffer) } catch (error: IOException) {
                            throw GitHubReleaseClient.networkFailure(error)
                        }
                        if (read < 0) break
                        size += read
                        if (size > expected) throw UpdateFailure("update_verification", "APK larger than expected")
                        hash.update(buffer, 0, read)
                        output.write(buffer, 0, read)
                    }
                } }
            } finally { connection.disconnect() }
            if (size != expected || hex(hash.digest()) != digest) {
                throw UpdateFailure("update_verification", "APK checksum mismatch")
            }
            verifyApk(partial)
            if (apk.exists()) apk.delete()
            check(partial.renameTo(apk))
        } finally { partial.delete() }
        return check()
    }

    private fun cachedRelease(): UpdateRelease {
        val release = JSONObject(metadata.readText())
        val assets = release.getJSONArray("assets")
        val asset = (0 until assets.length()).map { assets.getJSONObject(it) }
            .firstOrNull { it.getString("name") == "Murmur.apk" }
            ?: throw UpdateFailure("update_release", "Missing official APK")
        return UpdateRelease(release.getString("tag_name"), asset.getString("browser_download_url"),
            asset.getLong("size"), asset.getString("digest").removePrefix("sha256:"))
    }

    fun install() {
        check(apk.isFile) { "Download the update first" }
        verifyApk(apk)
        if (!context.packageManager.canRequestPackageInstalls()) {
            context.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            return
        }
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.updates", apk)
        context.startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/vnd.android.package-archive")
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    @Suppress("DEPRECATION")
    private fun verifyApk(file: File) {
        try {
            val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
            val archive = context.packageManager.getPackageArchiveInfo(file.path, flags) ?: error("Invalid APK")
            val current = context.packageManager.getPackageInfo(context.packageName, flags)
            check(archive.packageName == context.packageName) { "Incorrect application identity" }
            val nextCode = if (Build.VERSION.SDK_INT >= 28) archive.longVersionCode else archive.versionCode.toLong()
            val currentCode = if (Build.VERSION.SDK_INT >= 28) current.longVersionCode else current.versionCode.toLong()
            check(nextCode > currentCode) { "This update is not newer" }
            val next = if (Build.VERSION.SDK_INT >= 28) archive.signingInfo?.apkContentsSigners else archive.signatures
            val installed = if (Build.VERSION.SDK_INT >= 28) current.signingInfo?.apkContentsSigners else current.signatures
            check(!next.isNullOrEmpty() && !installed.isNullOrEmpty() &&
                next.map { hex(it.toByteArray()) }.toSet() == installed.map { hex(it.toByteArray()) }.toSet()
            ) { "Signature mismatch. Update refused." }
        } catch (error: IllegalStateException) {
            throw UpdateFailure("update_verification", error.message ?: "Invalid APK", cause = error)
        }
    }

    fun cleanAfterUpdate() {
        if (!apk.isFile) return
        @Suppress("DEPRECATION")
        val archive = context.packageManager.getPackageArchiveInfo(apk.path, 0)
        val current = context.packageManager.getPackageInfo(context.packageName, 0)
        @Suppress("DEPRECATION")
        if (archive == null || archive.versionCode <= current.versionCode) { apk.delete(); partial.delete() }
    }

    companion object {
        fun newer(tag: String, current: String): Boolean {
            val regex = Regex("^v?([0-9]+)\\.([0-9]+)\\.([0-9]+)$")
            val a=regex.matchEntire(tag)?.groupValues?.drop(1)?.map { it.toLongOrNull() ?: return false } ?: return false
            val b=regex.matchEntire(current)?.groupValues?.drop(1)?.map { it.toLongOrNull() ?: return false } ?: return false
            for(i in 0..2) if(a[i]!=b[i]) return a[i]>b[i]
            return false
        }
        private fun hex(bytes: ByteArray) = bytes.joinToString("") { "%02x".format(it) }
    }
}

class UpdatedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if(intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) AppUpdates(context).cleanAfterUpdate()
    }
}
