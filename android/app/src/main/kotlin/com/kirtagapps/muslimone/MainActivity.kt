package com.kirtagapps.muslimone

import android.hardware.GeomagneticField
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "muslim_one/calendar")
            .setMethodCallHandler { call, result ->
                when (call.method) {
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
