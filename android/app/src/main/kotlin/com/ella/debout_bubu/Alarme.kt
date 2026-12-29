// L'alarme native. Le téléphone garde la liste des sonneries et nous réveille à l'heure, même app fermée,
// sans Internet et après un redémarrage. Rien ici ne dépend du serveur.
package com.ella.debout_bubu

import android.app.*
import android.content.*
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.*
import org.json.JSONArray
import org.json.JSONObject

/** La liste de ce qui est prévu, rangée dans une mémoire lisible même avant le premier déverrouillage. */
object Agenda {
    private const val LISTE = "liste"
    private const val SONNE = "sonne"
    private fun boite(c: Context) = c.createDeviceProtectedStorageContext().getSharedPreferences("alarme", Context.MODE_PRIVATE)

    private const val FAIT = "fait"
    /** Retient l'heure de la dernière sonnerie partie. */
    fun faite(c: Context, quand: Long) { boite(c).edit().putLong(FAIT, quand).commit() }
    /** Une sonnerie en retard de moins de 2 minutes et pas encore partie. */
    private fun enRetard(c: Context, p: JSONObject, m: Long) = !p.getBoolean("rappel") && p.getLong("quand").let { it <= m && it > m - 120_000 && it > boite(c).getLong(FAIT, 0) }

    /** La nouvelle liste remplace l'ancienne, mais n'efface jamais une sonnerie qui allait partir. */
    fun ranger(c: Context, liste: JSONArray) { val m = System.currentTimeMillis(); for (p in liste(c)) if (enRetard(c, p, m)) liste.put(p); boite(c).edit().putString(LISTE, liste.toString()).commit(); armer(c) }
    private fun liste(c: Context): List<JSONObject> = try { JSONArray(boite(c).getString(LISTE, "[]")).let { l -> (0 until l.length()).map { l.getJSONObject(it) } } } catch (e: Exception) { emptyList() }

    /** Confie au téléphone la prochaine sonnerie et le prochain rappel. Les suivants seront armés à leur tour. */
    fun armer(c: Context) {
        val m = System.currentTimeMillis()
        for (rappel in listOf(false, true)) {
            val gestion = c.getSystemService(AlarmManager::class.java)
            val vide = PendingIntent.getBroadcast(c, if (rappel) 2 else 1, Intent(c, Declencheur::class.java), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
            if (vide != null) gestion.cancel(vide)
            val p = liste(c).filter { it.getBoolean("rappel") == rappel && (it.getLong("quand") > m || enRetard(c, it, m)) }.minByOrNull { it.getLong("quand") } ?: continue
            val action = PendingIntent.getBroadcast(c, if (rappel) 2 else 1, Intent(c, Declencheur::class.java).putExtra("prevu", p.toString()), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val quand = p.getLong("quand")
            try {
                // setAlarmClock : la seule alarme que la veille du téléphone ne décale jamais.
                if (rappel) gestion.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quand, action)
                else gestion.setAlarmClock(AlarmManager.AlarmClockInfo(quand, ouvrir(c)), action)
            } catch (e: SecurityException) { gestion.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quand, action) }
        }
    }
    fun ouvrir(c: Context): PendingIntent = PendingIntent.getActivity(c, 3, Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    fun sonne(c: Context, id: Long?) { boite(c).edit().apply { if (id == null) remove(SONNE) else putLong(SONNE, id) }.commit() }
    fun enCours(c: Context): Long? = boite(c).let { if (it.contains(SONNE)) it.getLong(SONNE, 0) else null }

    fun canaux(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val g = c.getSystemService(NotificationManager::class.java)
        g.createNotificationChannel(NotificationChannel("reveil", "Réveil", NotificationManager.IMPORTANCE_HIGH).apply { setSound(null, null); lockscreenVisibility = Notification.VISIBILITY_PUBLIC; setBypassDnd(true) })
        g.createNotificationChannel(NotificationChannel("rappel", "Rappels", NotificationManager.IMPORTANCE_HIGH))
    }
    fun notification(c: Context, canal: String): Notification.Builder {
        canaux(c)
        @Suppress("DEPRECATION")
        return (if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, canal) else Notification.Builder(c).setPriority(Notification.PRIORITY_MAX)).setSmallIcon(android.R.drawable.ic_lock_idle_alarm).setContentIntent(ouvrir(c))
    }
}

/** Appelé par le téléphone : à l'heure d'une sonnerie ou d'un rappel, et après un redémarrage. */
class Declencheur : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val prevu = i.getStringExtra("prevu")?.let { try { JSONObject(it) } catch (e: Exception) { null } }
        if (prevu != null) {
            if (prevu.getBoolean("rappel")) {
                c.getSystemService(NotificationManager::class.java).notify(prevu.getLong("quand").hashCode(), Agenda.notification(c, "rappel").setContentTitle(prevu.getString("titre")).setContentText(prevu.getString("texte")).setAutoCancel(true).build())
            } else {
                Agenda.faite(c, prevu.getLong("quand"))
                val s = Intent(c, Sonnerie::class.java).putExtra("id", prevu.getLong("id")).putExtra("son", prevu.getString("son")).putExtra("texte", prevu.getString("texte"))
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(s) else c.startService(s)
            }
        }
        Agenda.armer(c)
    }
}

/** Joue la sonnerie. C'est un service à part : fermer l'app ne le coupe pas, seule une partie gagnée l'arrête. */
class Sonnerie : Service() {
    companion object { var actuelle: Sonnerie? = null; const val NUMERO = 7 }
    private var lecteur: MediaPlayer? = null
    private var fichier = ""
    private var eveil: PowerManager.WakeLock? = null

    override fun onBind(i: Intent?): IBinder? = null
    override fun onStartCommand(i: Intent?, drapeaux: Int, numero: Int): Int {
        actuelle = this
        val n = Agenda.notification(this, "reveil").setContentTitle("Debout Bubu").setContentText(i?.getStringExtra("texte") ?: "C'est l'heure ! Joue pour l'arrêter.")
            .setCategory(Notification.CATEGORY_ALARM).setOngoing(true).setVisibility(Notification.VISIBILITY_PUBLIC).setFullScreenIntent(Agenda.ouvrir(this), true).build()
        if (Build.VERSION.SDK_INT >= 29) startForeground(NUMERO, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK) else startForeground(NUMERO, n)
        if (i?.hasExtra("id") == true) Agenda.sonne(this, i.getLongExtra("id", 0))
        if (eveil == null) eveil = getSystemService(PowerManager::class.java).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "debout_bubu:sonnerie").apply { acquire(60 * 60 * 1000L) }
        jouer(i?.getStringExtra("son") ?: "flutter_assets/assets/sons/carillon.wav", i?.getFloatExtra("volume", 1f) ?: 1f)
        return START_REDELIVER_INTENT
    }
    private fun jouer(son: String, volume: Float) {
        if (lecteur != null && son == fichier) return volume(volume)
        lecteur?.release(); fichier = son
        // Si le volume des alarmes est presque à zéro, on le remonte : un réveil muet ne sert à rien.
        val audio = getSystemService(AudioManager::class.java); val maxi = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM)
        try { if (audio.getStreamVolume(AudioManager.STREAM_ALARM) < maxi * .6) audio.setStreamVolume(AudioManager.STREAM_ALARM, (maxi * .7).toInt(), 0) } catch (e: SecurityException) { }
        lecteur = MediaPlayer().apply {
            setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            assets.openFd(son).use { setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            isLooping = true; setVolume(volume, volume); prepare(); start()
        }
    }
    fun volume(v: Float) { lecteur?.setVolume(v, v) }
    override fun onDestroy() { lecteur?.release(); lecteur = null; eveil?.let { if (it.isHeld) it.release() }; if (actuelle === this) actuelle = null; super.onDestroy() }
}
