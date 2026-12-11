package ai.l0ng.openidea.mobile

import android.content.Intent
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
