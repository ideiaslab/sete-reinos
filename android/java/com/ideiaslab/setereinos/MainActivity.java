package com.ideiaslab.setereinos;

import android.app.Activity;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;

public class MainActivity extends Activity {
  private static final String TAG = "SeteReinos";
  private WebView web;

  @Override
  protected void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);
    getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

    web = new WebView(this);
    web.setBackgroundColor(0xFF0A1024);

    WebSettings s = web.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setCacheMode(WebSettings.LOAD_NO_CACHE);
    s.setAllowFileAccess(true);
    s.setAllowContentAccess(false);
    s.setMediaPlaybackRequiresUserGesture(false);
    s.setLoadWithOverviewMode(true);
    s.setUseWideViewPort(true);
    s.setBuiltInZoomControls(false);
    s.setTextZoom(100);

    web.setWebChromeClient(new WebChromeClient());
    web.addJavascriptInterface(new JogoBridge(), "SeteReinosApp");
    web.addJavascriptInterface(new NativeBridgeJS(), "NativeBridge");
    web.clearCache(true);
    web.loadUrl("file:///android_asset/index.html");

    setContentView(web);
    hideSystemUi();

    Log.i(TAG, "Sete Reinos iniciado");
  }

  public class NativeBridgeJS {
    @JavascriptInterface
    public boolean available() {
      return NativeBridge.available();
    }

    @JavascriptInterface
    public double terrainHeight(double x, double z) {
      try {
        return NativeBridge.nativeTerrainHeight(x, z);
      } catch (Throwable t) {
        return Double.NaN;
      }
    }

    @JavascriptInterface
    public int ping() {
      try {
        return NativeBridge.nativePing();
      } catch (Throwable t) {
        return 0;
      }
    }
  }

  // Menu do jogo: o botão "Sair do Jogo" fecha o aplicativo.
  public class JogoBridge {
    @JavascriptInterface
    public void sair() {
      runOnUiThread(
          new Runnable() {
            @Override
            public void run() {
              finishAffinity();
            }
          });
    }
  }

  private void hideSystemUi() {
    View decor = getWindow().getDecorView();
    decor.setSystemUiVisibility(
        View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            | View.SYSTEM_UI_FLAG_FULLSCREEN
            | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
            | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
  }

  @Override
  public void onWindowFocusChanged(boolean hasFocus) {
    super.onWindowFocusChanged(hasFocus);
    if (hasFocus) hideSystemUi();
  }

  @Override
  public void onBackPressed() {
    if (web != null && web.canGoBack()) web.goBack();
    else super.onBackPressed();
  }

  @Override
  protected void onDestroy() {
    if (web != null) web.destroy();
    super.onDestroy();
  }
}
