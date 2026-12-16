package com.kirtagapps.muslimone

import android.hardware.GeomagneticField
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
