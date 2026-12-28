package com.ideiaslab.setereinos;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.PendingIntent;
import android.app.ProgressDialog;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageInstaller;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.util.Log;
import android.view.View;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.widget.Toast;

import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.OutputStream;

public class MainActivity extends Activity {
  private static final String TAG = "SeteReinos";
  private static final String PREFS = "sete_reinos";
  private static final String KEY_SKIP = "nao_mostrar_aviso_booster";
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
    web.clearCache(true);
    web.loadUrl("file:///android_asset/index.html");

    setContentView(web);
    hideSystemUi();

    fixGameCategory();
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

  // O Samsung só liga o Game Booster quando a categoria gravada no sistema é "jogo".
  // Essa categoria vem do instalador, não do manifesto. Se o instalador for o próprio
  // jogo, dá para gravar a categoria. Se não, o jogo se reinstala uma vez para virar
  // o próprio instalador.
  private void fixGameCategory() {
    int category;
    try {
      category = getPackageManager().getApplicationInfo(getPackageName(), 0).category;
    } catch (Exception e) {
      Log.w(TAG, "categoria desconhecida", e);
      return;
    }
    if (category == ApplicationInfo.CATEGORY_GAME) {
      Log.i(TAG, "já está marcado como jogo");
      return;
    }

    if (getPackageName().equals(installerOfRecord())) {
      if (markAsGame()) return;
    }
    offerReinstall();
  }

  private String installerOfRecord() {
    try {
      if (Build.VERSION.SDK_INT >= 30) {
        return getPackageManager().getInstallSourceInfo(getPackageName()).getInstallingPackageName();
      }
      return getPackageManager().getInstallerPackageName(getPackageName());
    } catch (Exception e) {
      Log.w(TAG, "instalador desconhecido", e);
      return null;
    }
  }

  private boolean markAsGame() {
    try {
      getPackageManager().setApplicationCategoryHint(getPackageName(), ApplicationInfo.CATEGORY_GAME);
      Log.i(TAG, "categoria de jogo gravada");
      Toast.makeText(this, "Game Booster ativado", Toast.LENGTH_LONG).show();
      return true;
    } catch (Throwable t) {
      Log.w(TAG, "não consegui gravar a categoria de jogo", t);
      return false;
    }
  }

  private void offerReinstall() {
    SharedPreferences prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
    if (prefs.getBoolean(KEY_SKIP, false)) return;

    new AlertDialog.Builder(this)
        .setTitle("Ativar o Game Booster")
        .setMessage(
            "O Samsung não reconhece o jogo quando o APK é instalado por fora da loja."
                + " Uma reinstalação rápida corrige isso: o jogo passa a instalar a si mesmo"
                + " e grava a categoria de jogo no sistema."
                + "\n\nToque em Reinstalar. O Android vai pedir uma confirmação"
                + " (e, na primeira vez, a permissão para instalar apps).")
        .setPositiveButton("Reinstalar", new DialogInterface.OnClickListener() {
          @Override
          public void onClick(DialogInterface d, int which) {
            startSelfReinstall();
          }
        })
        .setNegativeButton("Agora não", null)
        .setNeutralButton(
            "Não mostrar mais",
            new DialogInterface.OnClickListener() {
              @Override
              public void onClick(DialogInterface d, int which) {
                prefs.edit().putBoolean(KEY_SKIP, true).apply();
              }
            })
        .show();
  }

  // Android 8+ exige que o app tenha permissão para instalar apps desconhecidos.
  // Sem essa permissão a sessão fica aberta e nada aparece. Aqui a permissão
  // é pedida antes, com o caminho certo nas configurações.
  private boolean hasInstallPermission() {
    if (Build.VERSION.SDK_INT < 26) return true;
    return getPackageManager().canRequestPackageInstalls();
  }

  private void askInstallPermission() {
    new AlertDialog.Builder(this)
        .setTitle("Permitir a instalação")
        .setMessage(
            "O Android precisa da permissão \"Instalar apps desconhecidos\" para este jogo."
                + " Na tela que vai abrir, ligue a chave e volte ao jogo.")
        .setPositiveButton("Abrir ajustes", new DialogInterface.OnClickListener() {
          @Override
          public void onClick(DialogInterface d, int which) {
            try {
              Intent i = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES);
              i.setData(Uri.parse("package:" + getPackageName()));
              startActivity(i);
            } catch (Throwable t) {
              startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES));
            }
          }
        })
        .setNegativeButton("Cancelar", null)
        .show();
  }

  private void startSelfReinstall() {
    if (!hasInstallPermission()) {
      askInstallPermission();
      return;
    }

    final ProgressDialog progress =
        ProgressDialog.show(this, "Preparando", "Copiando o jogo para reinstalar…", true, false);

    // A cópia e a sessão rodam fora da tela principal: o jogo não congela
    // e o usuário vê o progresso em vez de uma tela parada.
    new Thread(
            new Runnable() {
              @Override
              public void run() {
                Throwable error = null;
                try {
                  installSelf();
                } catch (Throwable t) {
                  error = t;
                  Log.e(TAG, "falha ao reinstalar", t);
                }
                final Throwable finalError = error;
                runOnUiThread(
                    new Runnable() {
                      @Override
                      public void run() {
                        progress.dismiss();
                        if (finalError == null) {
                          Toast.makeText(
                                  MainActivity.this,
                                  "Confirme a instalação na tela do Android",
                                  Toast.LENGTH_LONG)
                              .show();
                        } else {
                          Toast.makeText(
                                  MainActivity.this,
                                  "Não consegui reinstalar. Instale o APK de novo pelo gerenciador de arquivos.",
                                  Toast.LENGTH_LONG)
                              .show();
                        }
                      }
                    });
              }
            })
        .start();
  }

  private void installSelf() throws Exception {
    File apk = new File(getCacheDir(), "game-booster.apk");
    copyFile(new File(getApplicationInfo().sourceDir), apk);

    PackageInstaller installer = getPackageManager().getPackageInstaller();
    PackageInstaller.SessionParams params =
        new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
    if (Build.VERSION.SDK_INT >= 24) params.setSize(apk.length());

    int id = installer.createSession(params);
    PackageInstaller.Session session = installer.openSession(id);
    OutputStream out = session.openWrite("base.apk", 0, apk.length());
    InputStream in = new FileInputStream(apk);
    byte[] buf = new byte[65536];
    int n;
    while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
    in.close();
    session.fsync(out);
    out.close();

    Intent result = new Intent(this, InstallReceiver.class);
    result.setAction(InstallReceiver.ACTION_INSTALL_RESULT);
    PendingIntent pending =
        PendingIntent.getBroadcast(
            this, id, result, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    session.commit(pending.getIntentSender());
    session.close();
    apk.delete();
  }

  private static void copyFile(File from, File to) throws Exception {
    InputStream in = new FileInputStream(from);
    OutputStream out = new java.io.FileOutputStream(to);
    byte[] buf = new byte[65536];
    int n;
    while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
    in.close();
    out.close();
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
