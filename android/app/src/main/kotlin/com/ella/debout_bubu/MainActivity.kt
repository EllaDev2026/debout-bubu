package com.ella.debout_bubu

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

/** Le pont entre Flutter et l'alarme du téléphone. */
class MainActivity : FlutterActivity() {
    override fun onCreate(etat: Bundle?) { super.onCreate(etat); surVerrouillage() }
    override fun onNewIntent(i: Intent) { super.onNewIntent(i); surVerrouillage() }

    /** L'écran s'allume et l'app passe devant le verrouillage seulement pendant que ça sonne. */
    @Suppress("DEPRECATION")
    private fun surVerrouillage() {
        val sonne = Agenda.enCours(this) != null
        if (Build.VERSION.SDK_INT >= 27) { setShowWhenLocked(sonne); setTurnScreenOn(sonne) }
        val d = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (sonne) window.addFlags(d) else window.clearFlags(d)
    }

    override fun configureFlutterEngine(moteur: FlutterEngine) {
        super.configureFlutterEngine(moteur)
        MethodChannel(moteur.dartExecutor.binaryMessenger, "debout_bubu/alarme").setMethodCallHandler { appel, reponse ->
            try {
                when (appel.method) {
                    "prevoir" -> { Agenda.ranger(this, JSONArray(appel.arguments as List<*>)); reponse.success(null) }
                    "enCours" -> reponse.success(Agenda.enCours(this))
                    "sonner" -> {
                        val s = Intent(this, Sonnerie::class.java).putExtra("son", appel.argument<String>("son")).putExtra("volume", appel.argument<Double>("volume")!!.toFloat())
                        if (Build.VERSION.SDK_INT >= 26) startForegroundService(s) else startService(s)
                        surVerrouillage(); reponse.success(null)
                    }
                    "volume" -> { Sonnerie.actuelle?.volume((appel.arguments as Double).toFloat()); reponse.success(null) }
                    "arreter" -> { Agenda.sonne(this, null); stopService(Intent(this, Sonnerie::class.java)); surVerrouillage(); reponse.success(null) }
                    "ouvrir" -> { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(appel.arguments as String))); reponse.success(null) }
                    "autorisations" -> { autorisations(); reponse.success(null) }
                    else -> reponse.notImplemented()
                }
            } catch (e: Exception) { reponse.error("alarme", e.message, null) }
        }
    }

    /** Demandé quand la personne enregistre un réveil : montrer des notifications, puis s'afficher par-dessus le verrouillage. */
    private fun autorisations() {
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        else if (Build.VERSION.SDK_INT >= 34 && !getSystemService(NotificationManager::class.java).canUseFullScreenIntent()) startActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
    }
}
