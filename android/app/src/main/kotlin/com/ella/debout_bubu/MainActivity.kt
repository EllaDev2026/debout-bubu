package com.ella.debout_bubu

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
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
                        val volume = appel.argument<Double>("volume")!!.toFloat(); val deja = Sonnerie.actuelle
                        // Si le téléphone sonne déjà, on règle seulement le volume : relancer le service est interdit en arrière-plan.
                        if (deja != null) deja.volume(volume) else {
                            val s = Intent(this, Sonnerie::class.java).putExtra("son", appel.argument<String>("son")).putExtra("volume", volume)
                            if (Build.VERSION.SDK_INT >= 26) startForegroundService(s) else startService(s)
                            Agenda.faite(this, System.currentTimeMillis())
                        }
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

    private val demandes = mutableSetOf<Int>()
    /** Demandé quand la personne enregistre un réveil, une chose après l'autre : les notifications,
     *  ne pas être endormi par l'économie de batterie, puis s'afficher par-dessus le verrouillage. */
    private fun autorisations() {
        val paquet = Uri.parse("package:$packageName")
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED && demandes.add(1)) return requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        if (!getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName) && demandes.add(2) && montre(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, paquet))) return
        if (Build.VERSION.SDK_INT >= 34 && !getSystemService(NotificationManager::class.java).canUseFullScreenIntent() && demandes.add(3)) montre(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, paquet))
    }
    @Suppress("DEPRECATION")
    private fun montre(i: Intent): Boolean = try { startActivityForResult(i, 2); true } catch (e: Exception) { false }
    override fun onRequestPermissionsResult(numero: Int, noms: Array<String>, reponses: IntArray) { super.onRequestPermissionsResult(numero, noms, reponses); if (numero == 1) autorisations() }
    @Deprecated("Remplacé dans AndroidX")
    override fun onActivityResult(numero: Int, resultat: Int, donnees: Intent?) { super.onActivityResult(numero, resultat, donnees); if (numero == 2) autorisations() }
}
