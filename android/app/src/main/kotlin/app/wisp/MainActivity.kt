package app.wisp

import android.graphics.Paint
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Which of these emoji can this phone actually draw?
        //
        // Every Android version ships its own emoji font, frozen when that
        // version came out. A phone on Android 10 has no glyph for anything
        // added since, and draws an empty box instead. The picker used to
        // offer those anyway. Asking the phone first lets it show only
        // what will appear.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.wisp/emoji")
            .setMethodCallHandler { call, result ->
                if (call.method == "canDraw") {
                    val emoji = call.arguments as? List<*>
                    val paint = Paint()
                    result.success(emoji?.map { paint.hasGlyph(it as String) })
                } else {
                    result.notImplemented()
                }
            }
    }
}
