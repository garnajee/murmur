package dev.murmur.ai.platform

import java.io.ByteArrayInputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.SocketTimeoutException
import java.net.URL
import java.net.UnknownHostException
import javax.net.ssl.SSLHandshakeException
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test

class GitHubReleaseClientTest {
    private data class Response(
        val status: Int = 200,
        val headers: Map<String, String> = emptyMap(),
        val body: String = "",
        val error: IOException? = null,
    )

    private class Connection(url: URL, private val response: Response) : HttpURLConnection(url) {
        var closed = false
        override fun connect() = Unit
        override fun disconnect() { closed = true }
        override fun usingProxy() = false
        override fun getResponseCode(): Int {
            response.error?.let { throw it }
            return response.status
        }
        override fun getHeaderField(name: String): String? =
            response.headers.entries.firstOrNull { it.key.equals(name, ignoreCase = true) }?.value
        override fun getInputStream() = ByteArrayInputStream(response.body.toByteArray())
    }

    private val hash = "a".repeat(64)
    private val tag = "v0.4.3"
    private val page = GitHubReleaseClient.TAGS + tag
    private val apk = GitHubReleaseClient.DOWNLOADS + "$tag/Murmur.apk"
    private val cdn = "https://release-assets.githubusercontent.com/test/Murmur.apk?download=1"
    private val responses = mutableMapOf<String, Response>()
    private val connections = mutableListOf<Connection>()
    private val client = GitHubReleaseClient { uri ->
        Connection(uri.toURL(), responses[uri.toString()]
            ?: throw AssertionError("Unexpected request: $uri")).also { connections.add(it) }
    }

    @Before fun release() {
        responses[GitHubReleaseClient.LATEST] = Response(302, mapOf("Location" to page))
        responses[page] = Response()
        responses[apk] = Response(302, mapOf("Location" to cdn))
        responses[cdn] = Response(headers = mapOf("Content-Length" to "123456"))
        responses["$apk.sha256"] = Response(body = "$hash  Murmur.apk\n")
    }

    @Test fun resolvesPublicReleaseAndPinsBothAssetsWithoutUsingTheRestApi() {
        val release = client.latest()
        assertEquals(tag, release.tag)
        assertEquals(apk, release.url)
        assertEquals(123456L, release.size)
        assertEquals(hash, release.sha256)
        assertEquals(listOf("HEAD", "HEAD", "HEAD", "HEAD", "GET"), connections.map { it.requestMethod })
        assertTrue(connections.all { it.url.host != "api.github.com" && it.closed })
        assertTrue(connections.all { !it.instanceFollowRedirects })
    }

    @Test fun relativeRedirectStaysOnTheOfficialRepository() {
        responses[GitHubReleaseClient.LATEST] = Response(302,
            mapOf("Location" to "/garnajee/murmur/releases/tag/$tag"))
        assertEquals(tag, client.latest().tag)
    }

    @Test fun untrustedRedirectIsRefusedBeforeOpeningTheForeignHost() {
        responses[apk] = Response(302, mapOf("Location" to "https://example.com/Murmur.apk"))
        assertEquals("update_release", assertThrows(UpdateFailure::class.java) { client.latest() }.code)
        assertFalse(connections.any { it.url.host == "example.com" })
        assertTrue(connections.all { it.closed })
    }

    @Test fun redirectCannotDowngradeToPlainHttp() {
        responses[apk] = Response(302, mapOf("Location" to cdn.replace("https:", "http:")))
        assertThrows(UpdateFailure::class.java) { client.latest() }
        assertTrue(connections.all { it.url.protocol == "https" && it.closed })
    }

    @Test fun anOfficialHostCannotRedirectLatestToAnotherRepository() {
        val foreign = "https://github.com/someone/other/releases/tag/v1.0.0"
        responses[GitHubReleaseClient.LATEST] = Response(302, mapOf("Location" to foreign))
        responses[foreign] = Response()
        assertEquals("update_release", assertThrows(UpdateFailure::class.java) { client.latest() }.code)
    }

    @Test fun redirectWithoutLocationIsReportedAsAnInvalidRelease() {
        responses[GitHubReleaseClient.LATEST] = Response(302)
        assertEquals("update_release", assertThrows(UpdateFailure::class.java) { client.latest() }.code)
        assertTrue(connections.single().closed)
    }

    @Test fun redirectLoopIsBoundedAndEveryConnectionIsClosed() {
        responses[GitHubReleaseClient.LATEST] = Response(302,
            mapOf("Location" to GitHubReleaseClient.LATEST))
        assertThrows(UpdateFailure::class.java) { client.latest() }
        assertEquals(6, connections.size)
        assertTrue(connections.all { it.closed })
    }

    @Test fun httpRefusalsKeepTheirStatusInsteadOfPretendingTheRepositoryIsPrivate() {
        responses[GitHubReleaseClient.LATEST] = Response(403)
        val error = assertThrows(UpdateFailure::class.java) { client.latest() }
        assertEquals("update_http", error.code)
        assertEquals(403, error.httpStatus)
        assertTrue(connections.single().closed)
    }

    @Test fun missingAssetsAreReportedAsReleasePublicationErrors() {
        responses["$apk.sha256"] = Response(404)
        val error = assertThrows(UpdateFailure::class.java) { client.latest() }
        assertEquals("update_release", error.code)
        assertEquals(404, error.httpStatus)
    }

    @Test fun connectionErrorsKeepDistinctDnsTimeoutAndTlsReasons() {
        for ((exception, code) in listOf(
            UnknownHostException("host") to "update_dns",
            SocketTimeoutException("timeout") to "update_timeout",
            SSLHandshakeException("certificate") to "update_tls",
        )) {
            responses[GitHubReleaseClient.LATEST] = Response(error = exception)
            assertEquals(code, assertThrows(UpdateFailure::class.java) { client.latest() }.code)
        }
    }

    @Test fun malformedOrAmbiguousChecksumFilesAreRefused() {
        for (text in listOf("no hash", "$hash  Other.apk", "$hash  Murmur.apk\n$hash  Murmur.apk")) {
            responses["$apk.sha256"] = Response(body = text)
            assertEquals("update_release", assertThrows(UpdateFailure::class.java) { client.latest() }.code)
        }
    }

    @Test fun checksumReaderHasABoundedResponseSize() {
        responses["$apk.sha256"] = Response(body = "a".repeat(5000))
        assertThrows(UpdateFailure::class.java) { client.latest() }
        assertTrue(connections.all { it.closed })
    }

    @Test fun unknownOrImplausibleApkSizesAreRejected() {
        for (size in listOf("", "0", "500000001")) {
            responses[cdn] = Response(headers = mapOf("Content-Length" to size))
            assertThrows(UpdateFailure::class.java) { client.latest() }
        }
    }

    @Test fun cacheMetadataCannotMixVersionsSourcesOrDigests() {
        assertThrows(UpdateFailure::class.java) { UpdateRelease("v0.4.4", apk, 123456L, hash) }
        assertThrows(UpdateFailure::class.java) { UpdateRelease(tag, "https://example.com/Murmur.apk", 123456L, hash) }
        assertThrows(UpdateFailure::class.java) { UpdateRelease(tag, apk, 123456L, "no hash") }
    }

    @Test fun checksumAcceptsStandardSha256sumFormats() {
        assertEquals(hash, GitHubReleaseClient.parseChecksum("${hash.uppercase()} *Murmur.apk\r\n"))
    }
}
