package com.ideiaslab.setereinos;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.os.Build;
import android.util.Log;
import android.widget.Toast;

// Recebe o resultado da instalação do próprio jogo.
public class InstallReceiver extends BroadcastReceiver {
  public static final String ACTION_INSTALL_RESULT = "com.ideiaslab.setereinos.INSTALL_RESULT";
  private static final String TAG = "SeteReinos";

  @Override
  public void onReceive(Context context, Intent intent) {
    if (intent == null) return;
    int status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);

    if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
      Intent confirm = null;
      if (Build.VERSION.SDK_INT >= 33) {
        confirm = intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent.class);
      } else {
        confirm = (Intent) intent.getParcelableExtra(Intent.EXTRA_INTENT);
      }
      if (confirm != null) {
        confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        context.startActivity(confirm);
      }
      return;
    }

    if (status == PackageInstaller.STATUS_SUCCESS) {
      Log.i(TAG, "reinstalação concluída");
      try {
        Intent open = new Intent(context, MainActivity.class);
        open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        context.startActivity(open);
      } catch (Throwable t) {
        Log.w(TAG, "não consegui reabrir o jogo", t);
      }
      return;
    }

    String msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE);
    Log.w(TAG, "instalação falhou: " + status + " " + msg);
    Toast.makeText(context, "Instalação cancelada", Toast.LENGTH_LONG).show();
  }
}
