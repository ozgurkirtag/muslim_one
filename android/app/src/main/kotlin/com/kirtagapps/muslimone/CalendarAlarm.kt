package com.kirtagapps.muslimone

import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.os.Build
import org.json.JSONArray

class CalendarAlarm : BroadcastReceiver() {
    companion object {
        private const val channel = "calendar_reminders"
        fun allowed(c: Context): Boolean {
            val nm = c.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= 33 && c.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
            if (Build.VERSION.SDK_INT >= 26) {
                nm.createNotificationChannel(NotificationChannel(channel, "Muslim One · Calendar", NotificationManager.IMPORTANCE_DEFAULT))
                if (nm.getNotificationChannel(channel).importance == NotificationManager.IMPORTANCE_NONE) return false
            }
            return nm.areNotificationsEnabled()
        }

        private fun intent(c: Context, i: Int) = PendingIntent.getBroadcast(c, 4100+i,
            Intent(c, CalendarAlarm::class.java).setAction(channel).putExtra("index", i),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

        private fun next(hour: Int, minute: Int): Long {
            val time = java.util.Calendar.getInstance()
            time.set(java.util.Calendar.HOUR_OF_DAY,hour)
            time.set(java.util.Calendar.MINUTE,minute)
            time.set(java.util.Calendar.SECOND,0)
            time.set(java.util.Calendar.MILLISECOND,0)
            if (time.timeInMillis<=System.currentTimeMillis()) time.add(java.util.Calendar.DATE,1)
            return time.timeInMillis
        }

        fun schedule(c: Context, json: String): Boolean {
            val items = JSONArray(json)
            val prefs = c.getSharedPreferences(channel, Context.MODE_PRIVATE)
            val manager = c.getSystemService(AlarmManager::class.java)
            val old = JSONArray(prefs.getString("items","[]") ?: "[]")
            for (i in 0 until old.length()) manager.cancel(intent(c,i))
            val permitted = items.length() == 0 || allowed(c)
            for (i in 0 until items.length()) {
                val row=items.getJSONObject(i)
                if(row.has("dailyHour")) row.put("at",next(row.getInt("dailyHour"),row.optInt("dailyMinute",0)))
            }
            prefs.edit().putString("items", if (permitted) items.toString() else "[]").apply()
            if (!permitted || items.length() == 0) return permitted
            for (i in 0 until items.length()) {
                val at = items.getJSONObject(i).getLong("at")
                if (at > System.currentTimeMillis()) manager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, at, intent(c,i))
            }
            return true
        }
    }

    override fun onReceive(c: Context, event: Intent) {
        val json = c.getSharedPreferences(channel, Context.MODE_PRIVATE).getString("items","[]") ?: "[]"
        if (event.action != channel) {
            schedule(c,json)
            return
        }
        val index = event.getIntExtra("index",-1)
        val rows=JSONArray(json)
        val item = rows.optJSONObject(index) ?: return
        val now = System.currentTimeMillis()
        val due=item.getLong("at")
        if (now<due || !allowed(c)) return
        if(item.has("dailyHour")){
            val at=next(item.getInt("dailyHour"),item.optInt("dailyMinute",0))
            item.put("at",at)
            c.getSharedPreferences(channel,0).edit().putString("items",rows.toString()).apply()
            c.getSystemService(AlarmManager::class.java).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,at,intent(c,index))
        }
        if (now - due !in 0L..1800000L ||
            now >= item.optLong("until", Long.MAX_VALUE)) return
        val tap = PendingIntent.getActivity(c,0,Intent(c,MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c,channel) else Notification.Builder(c)
        val note = builder.setContentTitle(item.getString("title"))
            .setContentText(item.getString("body")).setSmallIcon(R.drawable.ic_crescent)
            .setVisibility(Notification.VISIBILITY_PRIVATE).setContentIntent(tap).setAutoCancel(true).build()
        c.getSystemService(NotificationManager::class.java).notify(index+4100,note)
    }
}
