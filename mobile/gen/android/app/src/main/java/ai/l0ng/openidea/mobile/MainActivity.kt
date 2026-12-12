package ai.l0ng.openidea.mobile

import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.view.View
import android.webkit.JavascriptInterface
import android.webkit.WebView
import androidx.activity.OnBackPressedCallback
import androidx.activity.enableEdgeToEdge
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat

class MainActivity : TauriActivity() {
  // A server address this activity was started with, until the page takes it: openidea-dex in
  // Termux runs `am start -n ai.l0ng.openidea.mobile/.MainActivity -d <url with token>`.
  @Volatile private var launchUrl: String? = null
  private var webView: WebView? = null

  private fun takeLaunch(intent: Intent?) {
    val url = intent?.dataString ?: return
    // Any app can send this intent: only a server on this device is taken.
    if (Regex("^http://(127\\.0\\.0\\.1|localhost)(:\\d+)?(/.*)?$").matches(url)) launchUrl = url
  }

  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    takeLaunch(intent)
    if (launchUrl != null) webView?.evaluateJavascript("window.dispatchEvent(new Event('openidea:android-launch'))", null)
  }

  override fun onWebViewCreate(webView: WebView) {
    super.onWebViewCreate(webView)
    this.webView = webView
    // `src/phone/server.ts`: an OpenIDEA server's workbench opens in its own activity.
    webView.addJavascriptInterface(object {
      @JavascriptInterface
      fun openServer(url: String) {
        if (!url.startsWith("http://") && !url.startsWith("https://")) return
        startActivity(Intent(this@MainActivity, ServerActivity::class.java).putExtra(ServerActivity.EXTRA_URL, url))
      }

      @JavascriptInterface
      fun takeLaunchUrl(): String = (launchUrl ?: "").also { launchUrl = null }

      @JavascriptInterface
      fun startTermuxServer(): String = startTermux()
    }, "OpenIdeaAndroid")
    onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
      override fun handleOnBackPressed() {
        webView.evaluateJavascript(
          "window.dispatchEvent(new Event('openidea:android-back', { cancelable: true }))"
        ) { unhandled ->
          if (unhandled == "true") moveTaskToBack(true)
        }
      }
    })
  }

  /**
   * Starts `openidea-dex --no-app` in Termux: "started", "no-termux", or "permission"
   * when Android is asking for Termux's permission first (the start follows once it's granted).
   * Termux runs it only with `allow-external-apps = true`, which `openidea-update` sets.
   */
  private fun startTermux(): String {
    try {
      packageManager.getPackageInfo(TERMUX, 0)
    } catch (_: PackageManager.NameNotFoundException) {
      return "no-termux"
    }
    if (checkSelfPermission(RUN_COMMAND) != PackageManager.PERMISSION_GRANTED) {
      runOnUiThread { requestPermissions(arrayOf(RUN_COMMAND), RUN_COMMAND_REQUEST) }
      return "permission"
    }
    val intent = Intent("$TERMUX.RUN_COMMAND")
      .setClassName(TERMUX, "$TERMUX.app.RunCommandService")
      .putExtra("$TERMUX.RUN_COMMAND_PATH", "/data/data/$TERMUX/files/usr/bin/openidea-dex")
      .putExtra("$TERMUX.RUN_COMMAND_ARGUMENTS", arrayOf("--no-app"))
      .putExtra("$TERMUX.RUN_COMMAND_WORKDIR", "/data/data/$TERMUX/files/home")
      // In the background: a terminal session would need Termux to be allowed to draw over other
      // apps. Termux's notification lists it, and its Exit stops it.
      .putExtra("$TERMUX.RUN_COMMAND_BACKGROUND", true)
    return try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(intent) else startService(intent)
      "started"
    } catch (_: RuntimeException) {
      "no-termux"
    }
  }

  @Deprecated("Deprecated in Java")
  override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (requestCode == RUN_COMMAND_REQUEST && grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) startTermux()
  }

  private companion object {
    const val TERMUX = "com.termux"
    const val RUN_COMMAND = "com.termux.permission.RUN_COMMAND"
    const val RUN_COMMAND_REQUEST = 7301
  }

  override fun onCreate(savedInstanceState: Bundle?) {
    enableEdgeToEdge()
    super.onCreate(savedInstanceState)
    if (savedInstanceState == null) takeLaunch(intent)

    // Older Android WebViews report zero CSS safe-area insets even in edge-to-edge windows.
    // Keep the entire webview inside the system bars, cutout and on-screen keyboard.
    val content = findViewById<View>(android.R.id.content)
    ViewCompat.setOnApplyWindowInsetsListener(content) { view, insets ->
      val safe = insets.getInsets(
        WindowInsetsCompat.Type.systemBars() or
          WindowInsetsCompat.Type.displayCutout() or
          WindowInsetsCompat.Type.ime()
      )
      view.setPadding(safe.left, safe.top, safe.right, safe.bottom)
      WindowInsetsCompat.CONSUMED
    }
    ViewCompat.requestApplyInsets(content)
  }
}
