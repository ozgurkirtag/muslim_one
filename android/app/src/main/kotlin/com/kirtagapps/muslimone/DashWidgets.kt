package com.kirtagapps.muslimone

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import org.json.JSONObject

private const val ADD = "muslim_one.count_one"
private fun day(zone: TimeZone=TimeZone.getDefault()) =
    "day." + SimpleDateFormat("yyyy-MM-dd",Locale.US).apply { timeZone=zone }.format(Date())

class CounterWidget: AppWidgetProvider() {
    override fun onUpdate(c:Context, m:AppWidgetManager, ids:IntArray) = DashWidgets.refresh(c)
    override fun onReceive(c:Context, i:Intent) {
        if(i.action!=ADD) return super.onReceive(c,i)
        val p=c.getSharedPreferences("FlutterSharedPreferences",0)
        val k="flutter.digital_tasbih_count"
        val d="flutter."+day()
        p.edit().putLong(k,p.getLong(k,0L)+1).putLong(d,p.getLong(d,0L)+1).apply()
        DashWidgets.refresh(c)
    }
}
class PrayerWidget: AppWidgetProvider() {
    override fun onUpdate(c:Context, m:AppWidgetManager, ids:IntArray) = DashWidgets.refresh(c)
}
object DashWidgets {
    private fun ids(c:Context,cls:Class<*>)=AppWidgetManager.getInstance(c).getAppWidgetIds(ComponentName(c,cls))
    fun hasPrayer(c:Context)=ids(c,PrayerWidget::class.java).isNotEmpty()
    fun refresh(c:Context) {
        runCatching { draw(c) }
    }
    private fun draw(c:Context) {
        val manager=AppWidgetManager.getInstance(c)
        val p=c.getSharedPreferences("FlutterSharedPreferences",0)
        val flags=PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        fun open(key:String)=PendingIntent.getActivity(c,22,Intent(c,MainActivity::class.java)
            .setAction("muslim_one.$key").addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),flags)
        val lang=p.getString("flutter.panelLang",Locale.getDefault().language)
        fun label(tr:String,en:String,id:String)=when(lang){"tr"->tr;"id"->id;else->en}
        val counters=ids(c,CounterWidget::class.java)
        if(counters.isNotEmpty()){
            val v=RemoteViews(c.packageName,R.layout.counter_widget)
            val n=p.getLong("flutter.digital_tasbih_count",0L)
            val total=p.getLong("flutter."+day(),0L)
            val target=p.getLong("flutter.dayGoal",33L)
            v.setTextViewText(R.id.dash_title,p.getString("flutter.digital_tasbih_dhikr_name","SubhanAllah"))
            v.setTextViewText(R.id.dash_count,n.toString())
            v.setTextViewText(R.id.dash_goal,label("Bugün","Today","Hari ini")+"  $total / $target")
            v.setOnClickPendingIntent(R.id.open_app,open("counter"))
            v.setOnClickPendingIntent(R.id.dash_add,PendingIntent.getBroadcast(c,23,Intent(c,CounterWidget::class.java).setAction(ADD),flags))
            manager.updateAppWidget(counters,v)
        }
        val prayers=ids(c,PrayerWidget::class.java)
        if(prayers.isEmpty())return
        val v=RemoteViews(c.packageName,R.layout.prayers_widget)
        val data=JSONObject(c.getSharedPreferences("dashboard",0).getString("rows","{}")?:"{}")
        val zone=TimeZone.getTimeZone(data.optString("zone","UTC"))
        val key=day(zone)
        val row=data.optJSONArray(key)
        val names=label("İmsak Güneş Öğle İkindi Akşam Yatsı","Fajr Sunrise Dhuhr Asr Maghrib Isha","Subuh Terbit Zuhur Asar Magrib Isya").split(" ")
        v.setTextViewText(R.id.dash_title,data.optString("name","Muslim One")+"  ·  "+key.takeLast(5))
        if(row!=null && row.length()==6){
            v.setTextViewText(R.id.dash_times,(0..5).map { names[it]+" "+row.getString(it) }.chunked(2).joinToString("\n"){it.joinToString("     ")})
            v.setTextViewText(R.id.dash_goal,if(data.optString("verified")==key) "AlAdhan" else label("Yerel hesaplama","Local calculation","Hitungan lokal"))
        } else {
            v.setTextViewText(R.id.dash_times,label("Vakitleri yüklemek için dokunun","Tap to load prayer times","Ketuk untuk memuat jadwal"))
        }
        v.setOnClickPendingIntent(R.id.open_app,open("prayers"))
        manager.updateAppWidget(prayers,v)
    }
}
