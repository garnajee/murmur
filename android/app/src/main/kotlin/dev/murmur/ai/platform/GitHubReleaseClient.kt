package dev.murmur.ai.platform

import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.SocketTimeoutException
import java.net.URI
import java.net.UnknownHostException
import javax.net.ssl.SSLException

internal class UpdateFailure(
    val code: String,
    message: String,
    val httpStatus: Int? = null,
    cause: Throwable? = null,
) : IOException(message, cause)

internal data class UpdateRelease(
    val tag: String,
    val url: String,
    val size: Long,
    val sha256: String,
) {
    init {
        if (!Regex("v[0-9]+\\.[0-9]+\\.[0-9]+").matches(tag) ||
            url != "${GitHubReleaseClient.DOWNLOADS}$tag/Murmur.apk" ||
            size !in 1024..500_000_000L || !Regex("[a-f0-9]{64}").matches(sha256)
        ) throw UpdateFailure("update_release", "Invalid official release metadata")
    }
}

/** Uses public release URLs, independently of anonymous REST API quotas. */
internal class GitHubReleaseClient(
    private val open: (URI) -> HttpURLConnection = { it.toURL().openConnection() as HttpURLConnection },
) {
    fun latest(): UpdateRelease {
        val latest = connect(LATEST, "HEAD")
        val location = try { latest.url.toString() } finally { latest.disconnect() }
        if (!location.startsWith(TAGS)) {
            throw UpdateFailure("update_release", "GitHub did not resolve an official release")
        }
        val tag = location.removePrefix(TAGS)
        if (!Regex("v[0-9]+\\.[0-9]+\\.[0-9]+").matches(tag)) {
            throw UpdateFailure("update_release", "Invalid latest release version")
        }
        val url = "$DOWNLOADS$tag/Murmur.apk"
        val apk = connect(url, "HEAD")
        val size = try { apk.contentLengthLong } finally { apk.disconnect() }
        val checksum = connect("$url.sha256")
        val text = try {
            checksum.inputStream.use { input ->
                val output = ByteArrayOutputStream()
                val buffer = ByteArray(1024)
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    if (output.size() + count > 4096) {
                        throw UpdateFailure("update_release", "Release checksum file is too large")
                    }
                    output.write(buffer, 0, count)
                }
                output.toString(Charsets.US_ASCII.name())
            }
        } catch (error: IOException) {
            throw networkFailure(error)
        } finally { checksum.disconnect() }
        return UpdateRelease(tag, url, size, parseChecksum(text))
    }

    fun connect(url: String, method: String = "GET"): HttpURLConnection {
        var target = URI(url)
        repeat(6) {
            if (target.scheme != "https" || target.host !in HOSTS ||
                target.userInfo != null || target.port !in setOf(-1, 443)
            ) throw UpdateFailure("update_release", "Untrusted update host")
            val connection = try { open(target) } catch (error: IOException) {
                throw networkFailure(error)
            }
            try {
                connection.instanceFollowRedirects = false
                connection.requestMethod = method
                connection.connectTimeout = 20_000
                connection.readTimeout = 60_000
                connection.setRequestProperty("User-Agent", "Murmur-Android")
                val status = connection.responseCode
                if (status in REDIRECTS) {
                    val location = connection.getHeaderField("Location")
                        ?: throw UpdateFailure("update_release", "Missing GitHub redirect")
                    target = target.resolve(location)
                    connection.disconnect()
                } else {
                    if (status !in 200..299) {
                        throw UpdateFailure(
                            if (status == 404) "update_release" else "update_http",
                            "GitHub HTTP $status", status,
                        )
                    }
                    return connection
                }
            } catch (error: Exception) {
                connection.disconnect()
                if (error is IOException) throw networkFailure(error)
                throw UpdateFailure("update_release", "Invalid release response", cause = error)
            }
        }
        throw UpdateFailure("update_release", "Too many GitHub redirects")
    }

    companion object {
        const val LATEST = "https://github.com/garnajee/murmur/releases/latest"
        const val TAGS = "https://github.com/garnajee/murmur/releases/tag/"
        const val DOWNLOADS = "https://github.com/garnajee/murmur/releases/download/"
        private val HOSTS = setOf("github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com")
        private val REDIRECTS = setOf(301, 302, 303, 307, 308)

        fun parseChecksum(text: String): String {
            val lines = text.lineSequence().map { it.trim() }.filter { it.isNotEmpty() }.toList()
            val match = lines.singleOrNull()?.let {
                Regex("([a-fA-F0-9]{64})[ \\t]+\\*?Murmur\\.apk").matchEntire(it)
            } ?: throw UpdateFailure("update_release", "Invalid official checksum file")
            return match.groupValues[1].lowercase()
        }

        fun networkFailure(error: IOException): UpdateFailure = when (error) {
            is UpdateFailure -> error
            is UnknownHostException -> UpdateFailure("update_dns", "Cannot resolve GitHub", cause = error)
            is SocketTimeoutException -> UpdateFailure("update_timeout", "GitHub connection timed out", cause = error)
            is SSLException -> UpdateFailure("update_tls", "Secure GitHub connection failed", cause = error)
            else -> UpdateFailure("update_network", "Cannot connect to GitHub", cause = error)
        }
    }
}
