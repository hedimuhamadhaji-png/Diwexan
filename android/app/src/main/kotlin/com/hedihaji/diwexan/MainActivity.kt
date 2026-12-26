package com.hedihaji.diwexan

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingLink: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "diwexan/links")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "initialLink" -> { result.success(pendingLink ?: intent?.dataString); pendingLink = null }
                "openExternal" -> {
                    // Defence in depth: same exact allowlist as Dart, checked
                    // natively so web content can never fire an arbitrary
                    // intent (file:, intent:, tel:, other apps) via the app.
                    val uri = call.argument<String>("url")?.let { Uri.parse(it) }
                    // GitHub path boundary (same as Dart): exactly
                    // .../releases or .../releases/<...> — never
                    // .../releasesXYZ — and no encoded dot/slash/
                    // backslash traversal tricks in the raw path.
                    val rawPath = (uri?.encodedPath ?: "").lowercase()
                    val encodedTrick = listOf("%2e", "%252e", "%2f", "%5c", "\\")
                        .any { rawPath.contains(it) } ||
                        rawPath.split("/").any { it == "." || it == ".." }
                    val releases = "/hedimuhamadhaji-png/Diwexan/releases"
                    val path = uri?.path ?: ""
                    // Share targets only at their exact share paths (same
                    // as Dart) — not any page on those hosts.
                    val sharePaths = mapOf(
                        "wa.me" to setOf("", "/"),
                        "api.whatsapp.com" to setOf("/send"),
                        "t.me" to setOf("/share/url"),
                        "telegram.me" to setOf("/share/url")
                    )
                    val allowed = uri != null && uri.scheme == "https" &&
                        uri.userInfo.isNullOrEmpty() &&
                        (uri.port == -1 || uri.port == 443) && !encodedTrick &&
                        (sharePaths[uri.host]?.contains(path) == true ||
                            (uri.host == "github.com" &&
                                (path == releases || path.startsWith("$releases/"))))
                    if (!allowed) { result.success(false) } else try {
                        startActivity(Intent(Intent.ACTION_VIEW, uri))
                        result.success(true)
                    } catch (e: Exception) { result.success(false) }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val link = intent.dataString
        if (link != null) {
            if (channel != null) channel?.invokeMethod("onLink", link) else pendingLink = link
        }
    }
}
