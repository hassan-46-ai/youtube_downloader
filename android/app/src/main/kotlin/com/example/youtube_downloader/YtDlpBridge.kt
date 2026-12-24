package com.example.youtube_downloader

import android.app.Activity
import android.app.Dialog
import android.graphics.Color
import android.net.Uri
import android.util.Log
import android.view.Gravity
import android.view.KeyEvent
import android.view.ViewGroup
import android.view.WindowManager
import android.webkit.CookieManager
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import com.yausername.ffmpeg.FFmpeg
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

/**
 * Exposes yt-dlp (youtubedl-android) to Flutter.
 *
 * yt-dlp reads YouTube, Shorts, Facebook, Instagram, TikTok, X and ~1000 other sites.
 */
class YtDlpBridge(private val activity: Activity, messenger: BinaryMessenger) {

    private val channel = MethodChannel(messenger, CHANNEL)
    private val executor = Executors.newCachedThreadPool()
    private val noProgress: (Float, Long, String) -> Unit = { _, _, _ -> }
    private var initialized = false

    /** Tasks whose yt-dlp process is running right now. */
    private val activeTasks: MutableSet<String> = ConcurrentHashMap.newKeySet()

    init {
        channel.setMethodCallHandler { call, result -> onCall(call, result) }
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "init" -> runAsync(result) { initEngine(); null }

            "getInfo" -> {
                val url = call.argument<String>("url")
                if (url == null) {
                    result.error("bad_args", "Missing url", null)
                    return
                }
                runAsync(result) { getInfo(url) }
            }

            "download" -> {
                val taskId = call.argument<String>("taskId")
                val url = call.argument<String>("url")
                val format = call.argument<String>("format")
                val audioOnly = call.argument<Boolean>("audioOnly") ?: false
                if (taskId == null || url == null || format == null) {
                    result.error("bad_args", "Missing arguments", null)
                    return
                }
                runAsync(result) { download(taskId, url, format, audioOnly) }
            }

            "cancel" -> {
                val taskId = call.argument<String>("taskId")
                runAsync(result) { taskId != null && YoutubeDL.getInstance().destroyProcessById(taskId) }
            }

            // Sites change often; this pulls the newest yt-dlp.
            // If this line fails to compile after a library upgrade, delete this branch.
            "update" -> runAsync(result) {
                initEngine()
                YoutubeDL.getInstance()
                    .updateYoutubeDL(activity.application, YoutubeDL.UpdateChannel.STABLE)
                    ?.toString() ?: "UNKNOWN"
            }

            // Keep the process alive while the queue works (foreground service).
            "keepAlive" -> {
                DownloadService.start(activity, call.argument<String>("text") ?: "Downloading…")
                result.success(null)
            }

            "keepAliveStop" -> {
                DownloadService.stop(activity)
                result.success(null)
            }

            // Delete the partial files of a task that will not be resumed.
            "discard" -> {
                val taskId = call.argument<String>("taskId")
                runAsync(result) { if (taskId != null) discard(taskId); null }
            }

            // Delete partial files of tasks that no longer exist.
            "prune" -> {
                val keep = call.argument<List<String>>("keep") ?: emptyList()
                runAsync(result) { prune(keep); null }
            }

            // Log in to a site inside the app so yt-dlp can read sensitive / private posts.
            "loginSite" -> {
                val site = sites[call.argument<String>("site")]
                if (site == null) {
                    result.error("bad_args", "Unknown site", null)
                    return
                }
                showLoginDialog(site, result)
            }

            "loggedInSites" -> result.success(
                cookieDir().listFiles { f -> f.extension == "txt" }?.map { it.nameWithoutExtension }
                    ?: emptyList<String>(),
            )

            "logout" -> {
                val key = call.argument<String>("site")
                if (key != null) File(cookieDir(), "$key.txt").delete()
                CookieManager.getInstance().removeAllCookies(null)
                CookieManager.getInstance().flush()
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    @Synchronized
    private fun initEngine() {
        if (initialized) return
        YoutubeDL.getInstance().init(activity.application)
        FFmpeg.getInstance().init(activity.application)
        initialized = true
    }

    private fun getInfo(url: String): String {
        initEngine()
        val cookieFile = cookiesFile()
        val request = YoutubeDLRequest(url).apply {
            addOption("--dump-single-json")
            addOption("--no-playlist")
            addOption("--no-warnings")
            addOption("--socket-timeout", "20")
            cookieFile?.let { addOption("--cookies", it.absolutePath) }
        }
        try {
            val response = YoutubeDL.getInstance()
                .execute(request, "info-${System.nanoTime()}", noProgress)
            return response.out.lineSequence().lastOrNull { it.trimStart().startsWith("{") }
                ?: throw IllegalStateException("No information was returned for this link")
        } finally {
            cookieFile?.delete()
        }
    }

    /**
     * Partial files live in noBackupFilesDir (not cacheDir, which Android may clear)
     * and are named "<taskId>.*", so running the same task again lets yt-dlp
     * continue from its ".part" files.
     */
    private fun tempDir(): File = File(activity.noBackupFilesDir, "ytdl").apply { mkdirs() }

    private fun download(
        taskId: String,
        url: String,
        format: String,
        audioOnly: Boolean,
    ): Map<String, String> {
        initEngine()
        val dir = tempDir()
        if (dir.usableSpace < MIN_FREE_BYTES) {
            throw IllegalStateException("No space left on device")
        }
        val cookieFile = cookiesFile()

        val request = YoutubeDLRequest(url).apply {
            addOption("--no-playlist")
            addOption("--no-mtime")
            addOption("--no-warnings")
            addOption("--continue") // resume ".part" files (HTTP Range / fragment list)
            addOption("--retries", "10")
            addOption("--fragment-retries", "10")
            addOption("--socket-timeout", "30")
            addOption("--concurrent-fragments", "4")
            addOption("-f", format)
            addOption("-o", File(dir, "$taskId.%(ext)s").absolutePath)
            cookieFile?.let { addOption("--cookies", it.absolutePath) }
            if (audioOnly) {
                addOption("-x")
                addOption("--audio-format", "m4a")
            } else {
                addOption("--merge-output-format", "mp4")
            }
        }

        val onProgress: (Float, Long, String) -> Unit = { percent, eta, _ ->
            activity.runOnUiThread {
                channel.invokeMethod(
                    "progress",
                    mapOf("taskId" to taskId, "percent" to percent.toDouble(), "eta" to eta),
                )
            }
        }

        activeTasks.add(taskId)
        Log.i(TAG, "download start id=$taskId host=${Uri.parse(url).host}")
        try {
            YoutubeDL.getInstance().execute(request, taskId, onProgress)

            // Only a finished file is named "<taskId>.<ext>". Unfinished data is
            // "<taskId>.<ext>.part" / ".ytdl" and per-stream "<taskId>.f137.mp4".
            val finished = Regex("^" + Regex.escape(taskId) + "\\.[A-Za-z0-9]+$")
            val output = dir.listFiles()
                ?.filter { finished.matches(it.name) }
                ?.maxByOrNull { it.length() }
                ?: throw IllegalStateException("The download finished but no file was created")
            Log.i(TAG, "download done id=$taskId bytes=${output.length()}")
            return mapOf("path" to output.absolutePath, "extension" to output.extension)
        } catch (e: Exception) {
            // Deliberately NOT deleting partial files here: they are what makes
            // resuming possible. Dart calls "discard" when they are not needed.
            Log.w(TAG, "download stopped id=$taskId reason=${e.javaClass.simpleName}")
            throw e
        } finally {
            activeTasks.remove(taskId)
            cookieFile?.delete()
        }
    }

    private fun discard(taskId: String) {
        YoutubeDL.getInstance().destroyProcessById(taskId)
        tempDir().listFiles()?.filter { it.name.startsWith("$taskId.") }?.forEach { it.delete() }
    }

    private fun prune(keep: List<String>) {
        tempDir().listFiles()?.forEach { file ->
            if (keep.none { file.name.startsWith("$it.") }) file.delete()
        }
    }

    /** Called when the activity is destroyed: stop yt-dlp, keep partial files. */
    fun shutdown() {
        activeTasks.forEach { runCatching { YoutubeDL.getInstance().destroyProcessById(it) } }
        activeTasks.clear()
        DownloadService.stop(activity)
        executor.shutdown()
    }

    // ---------------------------------------------------------------- login / cookies

    private fun cookieDir(): File = File(activity.filesDir, "cookies").apply { mkdirs() }

    /** Merges the saved logins into one temporary Netscape cookies file for yt-dlp. */
    private fun cookiesFile(): File? {
        val files = cookieDir().listFiles { f -> f.extension == "txt" }
        if (files.isNullOrEmpty()) return null
        val out = File(activity.cacheDir, "cookies-${System.nanoTime()}.txt")
        out.writeText("# Netscape HTTP Cookie File\n" + files.joinToString("") { it.readText() })
        return out
    }

    private fun saveCookies(site: LoginSite, cookieHeader: String) {
        val expiry = System.currentTimeMillis() / 1000 + 365L * 24 * 3600
        val lines = StringBuilder()
        cookieHeader.split(";").map { it.trim() }.filter { it.contains("=") }.forEach { pair ->
            val name = pair.substringBefore("=")
            val value = pair.substringAfter("=")
            site.domains.forEach { domain ->
                lines.append("$domain\tTRUE\t/\tTRUE\t$expiry\t$name\t$value\n")
            }
        }
        File(cookieDir(), "${site.key}.txt").writeText(lines.toString())
    }

    private fun dp(value: Int): Int = (value * activity.resources.displayMetrics.density).toInt()

    /** Full-screen browser. The user logs in, then taps Done. */
    private fun showLoginDialog(site: LoginSite, result: MethodChannel.Result) {
        val dialog = Dialog(activity, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
        var finished = false

        val root = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.WHITE)
        }
        val bar = LinearLayout(activity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(12), dp(28), dp(12), dp(8))
            setBackgroundColor(Color.parseColor("#EEEEEE"))
        }
        val cancel = Button(activity).apply { text = "Cancel" }
        val title = TextView(activity).apply {
            text = "Log in, then tap Done"
            setTextColor(Color.BLACK)
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        val done = Button(activity).apply { text = "Done" }
        bar.addView(cancel)
        bar.addView(title)
        bar.addView(done)

        val webView = WebView(activity).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.userAgentString = settings.userAgentString.replace("; wv", "")
            CookieManager.getInstance().setAcceptThirdPartyCookies(this, true)
            webViewClient = WebViewClient()
            loadUrl(site.loginUrl)
        }

        root.addView(bar)
        root.addView(webView, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))

        fun finish(ok: Boolean) {
            if (finished) return
            finished = true
            webView.destroy()
            dialog.dismiss()
            result.success(ok)
        }

        cancel.setOnClickListener { finish(false) }
        done.setOnClickListener {
            val header = CookieManager.getInstance().getCookie(site.cookieUrl)
            if (header != null && header.contains("${site.requiredCookie}=")) {
                CookieManager.getInstance().flush()
                saveCookies(site, header)
                finish(true)
            } else {
                Toast.makeText(activity, "You are not logged in yet", Toast.LENGTH_SHORT).show()
            }
        }
        dialog.setOnCancelListener { finish(false) }
        dialog.setOnKeyListener { _, keyCode, event ->
            if (keyCode == KeyEvent.KEYCODE_BACK && event.action == KeyEvent.ACTION_UP) {
                if (webView.canGoBack()) webView.goBack() else finish(false)
                true
            } else {
                false
            }
        }

        dialog.setContentView(root)
        dialog.window?.setLayout(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        dialog.window?.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE)
        dialog.show()
    }

    private class LoginSite(
        val key: String,
        val loginUrl: String,
        val cookieUrl: String,
        val domains: List<String>,
        val requiredCookie: String,
    )

    private val sites = mapOf(
        "x" to LoginSite(
            "x", "https://x.com/i/flow/login", "https://x.com",
            listOf(".x.com", ".twitter.com"), "auth_token",
        ),
        "instagram" to LoginSite(
            "instagram", "https://www.instagram.com/accounts/login/",
            "https://www.instagram.com", listOf(".instagram.com"), "sessionid",
        ),
        "facebook" to LoginSite(
            "facebook", "https://www.facebook.com/login/",
            "https://www.facebook.com", listOf(".facebook.com"), "c_user",
        ),
    )

    private fun runAsync(result: MethodChannel.Result, work: () -> Any?) {
        executor.execute {
            try {
                val value = work()
                activity.runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                activity.runOnUiThread { result.error("ytdlp_error", cleanMessage(e), null) }
            }
        }
    }

    /** yt-dlp prints long logs; keep only the useful "ERROR: ..." line. */
    private fun cleanMessage(e: Exception): String {
        val text = e.message ?: return "Unknown error"
        return text.lines().lastOrNull { it.contains("ERROR:") }
            ?.substringAfter("ERROR:")?.trim()
            ?: text.take(300)
    }

    companion object {
        private const val TAG = "YtDlpBridge"
        private const val CHANNEL = "com.example.youtube_downloader/ytdlp"
        private const val MIN_FREE_BYTES = 50L * 1024 * 1024
    }
}
