package com.kirtagapps.muslimone

import android.hardware.GeomagneticField
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var updates: PlayUpdates? = null
    override fun onResume() {
        super.onResume()
        updates?.resume()
    }
    override fun onDestroy() {
        updates?.destroy()
        super.onDestroy()
    }

    private var channel: MethodChannel? = null
    private var destination: String? = null

    private fun routeFor(intent: android.content.Intent?) = when(intent?.action) {
        "muslim_one.counter" -> "/digital-tasbih"
        "muslim_one.prayers" -> "/prayer-times"
        else -> null
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        routeFor(intent)?.let { channel?.invokeMethod("open", it) }
    }

    override fun onPause() {
        updates?.pause()
        super.onPause()
        DashWidgets.refresh(this)
    }

    private var pending: Pair<String, MethodChannel.Result>? = null

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (requestCode != 4911) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
            return
        }
        pending?.let { (json, result) ->
            result.success(CalendarAlarm.allowed(this) && CalendarAlarm.schedule(this, json))
        }
        pending = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        updates = PlayUpdates(this, flutterEngine.dartExecutor.binaryMessenger)
        destination = routeFor(intent)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "muslim_one/calendar").also { channel = it }
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "initial" -> { result.success(destination); destination=null }
                    "counter" -> { DashWidgets.refresh(this); result.success(true) }
                    "pin" -> {
                        val accepted = runCatching {
                            if (android.os.Build.VERSION.SDK_INT < 26) return@runCatching false
                            val manager = android.appwidget.AppWidgetManager.getInstance(this)
                            val type = if (call.arguments == true) PrayerWidget::class.java else CounterWidget::class.java
                            manager.isRequestPinAppWidgetSupported &&
                                manager.requestPinAppWidget(android.content.ComponentName(this, type), null, null)
                        }.getOrDefault(false)
                        result.success(accepted)
                    }
                    "hasPrayer" -> result.success(DashWidgets.hasPrayer(this))
                    "prayers" -> {
                        getSharedPreferences("dashboard",0).edit().putString("rows",call.arguments as String).apply()
                        DashWidgets.refresh(this)
                        result.success(true)
                    }
                    "card" -> {
                        try {
                            val dir = java.io.File(cacheDir,"cards").apply { mkdirs() }
                            dir.listFiles()?.filter { it.lastModified() < System.currentTimeMillis()-86400000L }?.forEach { it.delete() }
                            val file=java.io.File.createTempFile("muslim-one-", ".png",dir)
                            file.writeBytes(call.argument<ByteArray>("png")!!)
                            val uri=androidx.core.content.FileProvider.getUriForFile(this,"$packageName.cards",file)
                            val send=android.content.Intent(android.content.Intent.ACTION_SEND).apply {
                                type="image/png"
                                putExtra(android.content.Intent.EXTRA_STREAM, uri)
                                putExtra(android.content.Intent.EXTRA_TEXT,call.argument<String>("text"))
                                clipData=android.content.ClipData.newUri(contentResolver,"Muslim One",uri)
                                addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(android.content.Intent.createChooser(send,null))
                            result.success(true)
                        } catch (_: Exception) { result.success(false) }
                    }
                    "share" -> {
                        val send = android.content.Intent(android.content.Intent.ACTION_SEND)
                            .setType("text/plain").putExtra(android.content.Intent.EXTRA_TEXT, call.arguments as String)
                        startActivity(android.content.Intent.createChooser(send, null))
                        result.success(true)
                    }
                    "schedule" -> {
                        val json = call.argument<String>("items") ?: "[]"
                        if (pending != null) result.success(false)
                        else if (android.os.Build.VERSION.SDK_INT >= 33 && call.argument<Boolean>("ask")==true &&
                            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                            pending = Pair(json,result)
                            requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),4911)
                        } else result.success(CalendarAlarm.schedule(this,json))
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "muslim_one/compass")
            .setMethodCallHandler { call, result ->
                if (call.method != "declination") {
                    result.notImplemented()
                } else {
                    val coords = call.arguments as List<*>
                    val field = GeomagneticField(
                        (coords[0] as Number).toFloat(),
                        (coords[1] as Number).toFloat(),
                        (coords[2] as Number).toFloat(),
                        System.currentTimeMillis()
                    )
                    result.success(field.declination.toDouble())
                }
            }
    }
}
