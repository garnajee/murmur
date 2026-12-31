package dev.cleanvoice.cleanvoice_ai.platform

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
import java.net.HttpURLConnection
import java.net.URI
import java.security.MessageDigest

/** GitHub is used only to fetch Murmur releases. Never receives audio or stats. */
class AppUpdates(private val context: Context) {
    private val prefs = context.getSharedPreferences("murmur_updates", Context.MODE_PRIVATE)
    private val folder = File(context.filesDir, "updates").apply { mkdirs() }
    private val apk = File(folder, "Murmur.apk")
    private val metadata = File(folder, "release.json")
    private val partial = File(folder, "download.apk")

    @Synchronized fun check(force: Boolean = false): Map<String, Any> {
        cleanAfterUpdate()
        if (force || !metadata.isFile || System.currentTimeMillis() - prefs.getLong("checked", 0) > 6 * 3600000L) {
            val release = JSONObject(fetch("https://api.github.com/repos/garnajee/murmur/releases/latest").toString(Charsets.UTF_8))
            require(!release.optBoolean("draft") && !release.optBoolean("prerelease"))
            metadata.writeText(release.toString())
            prefs.edit().putLong("checked", System.currentTimeMillis()).apply()
        }
        val info = JSONObject(metadata.readText())
        val current = context.packageManager.getPackageInfo(context.packageName, 0).versionName.orEmpty()
        val available = newer(info.getString("tag_name"), current)
        if (apk.isFile && context.packageManager.getPackageArchiveInfo(apk.path, 0)?.versionName != info.getString("tag_name").removePrefix("v")) apk.delete()
        return mapOf("available" to available, "version" to info.getString("tag_name"),
            "current" to current, "downloaded" to (available && apk.isFile))
    }

    @Synchronized fun download(): Map<String, Any> {
        val status = check()
        if (status["available"] != true) return status
        val release = JSONObject(metadata.readText())
        val assets = release.getJSONArray("assets")
        val asset = (0 until assets.length()).map { assets.getJSONObject(it) }
            .firstOrNull { it.getString("name") == "Murmur.apk" }
            ?: error("Murmur.apk is not published yet. Try again later.")
        val digest = asset.optString("digest").removePrefix("sha256:")
        check(Regex("[a-f0-9]{64}").matches(digest)) { "Missing release SHA-256. Update refused." }
        val expected = asset.getLong("size")
        check(expected in 1024..500_000_000) { "Invalid APK size" }
        val url = asset.getString("browser_download_url")
        check(url.startsWith("https://github.com/garnajee/murmur/releases/download/")) { "Invalid release source" }
        try {
            val connection = connect(url)
            val hash = MessageDigest.getInstance("SHA-256")
            var size = 0L
            try {
                connection.inputStream.use { input -> partial.outputStream().buffered().use { output ->
                    val buffer = ByteArray(65536)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        size += read
                        check(size <= expected) { "APK larger than expected" }
                        hash.update(buffer, 0, read)
                        output.write(buffer, 0, read)
                    }
                } }
            } finally { connection.disconnect() }
            check(size == expected && hex(hash.digest()) == digest) { "APK checksum mismatch" }
            verifyApk(partial)
            if (apk.exists()) apk.delete()
            check(partial.renameTo(apk))
        } finally { partial.delete() }
        return check()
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
        val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
        val archive = context.packageManager.getPackageArchiveInfo(file.path, flags) ?: error("Invalid APK")
        val current = context.packageManager.getPackageInfo(context.packageName, flags)
        check(archive.packageName == context.packageName) { "Incorrect application identity" }
        val nextCode = if (Build.VERSION.SDK_INT >= 28) archive.longVersionCode else archive.versionCode.toLong()
        val currentCode = if (Build.VERSION.SDK_INT >= 28) current.longVersionCode else current.versionCode.toLong()
        check(nextCode > currentCode) { "This update is not newer" }
        val next = if (Build.VERSION.SDK_INT >= 28) archive.signingInfo?.apkContentsSigners else archive.signatures
        val installed = if (Build.VERSION.SDK_INT >= 28) current.signingInfo?.apkContentsSigners else current.signatures
        check(!next.isNullOrEmpty() && !installed.isNullOrEmpty() && next.map { hex(it.toByteArray()) }.toSet() == installed.map { hex(it.toByteArray()) }.toSet()) { "Signature mismatch. Update refused." }
    }

    fun cleanAfterUpdate() {
        if (!apk.isFile) return
        @Suppress("DEPRECATION")
        val archive = context.packageManager.getPackageArchiveInfo(apk.path, 0)
        val current = context.packageManager.getPackageInfo(context.packageName, 0)
        @Suppress("DEPRECATION")
        if (archive == null || archive.versionCode <= current.versionCode) { apk.delete(); partial.delete() }
    }

    private fun fetch(url: String): ByteArray {
        val connection = connect(url)
        try { return connection.inputStream.use { input ->
            val result = java.io.ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (true) { val n = input.read(buffer); if(n<0) break; check(result.size()+n <= 2_000_000); result.write(buffer,0,n) }
            result.toByteArray()
        } } finally { connection.disconnect() }
    }
    private fun connect(url: String): HttpURLConnection {
        var target = url
        repeat(6) {
            val uri = URI(target)
            check(uri.scheme == "https" && uri.host in setOf("api.github.com", "github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com")) { "Untrusted update host" }
            val c = uri.toURL().openConnection() as HttpURLConnection
            c.instanceFollowRedirects = false
            c.connectTimeout = 20000; c.readTimeout = 60000
            c.setRequestProperty("User-Agent", "Murmur-Android")
            if(c.responseCode in 300..399) {
                target = uri.resolve(c.getHeaderField("Location")).toString(); c.disconnect()
            } else {
                if(c.responseCode !in 200..299) { val code=c.responseCode; c.disconnect(); error("GitHub HTTP $code. The repository and releases must be public.") }
                return c
            }
        }
        error("Too many redirects")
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
