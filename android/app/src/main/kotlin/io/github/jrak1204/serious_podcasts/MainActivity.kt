package io.github.jrak1204.serious_podcasts

import android.content.Context
import android.net.ConnectivityManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity is a FlutterActivity that also connects to the
// background audio service (needed by audio_service).
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The application, not this screen: playback keeps the app running
        // after the screen is gone, and it can still ask then.
        val app = applicationContext
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "serious_podcasts/network")
            .setMethodCallHandler { call, result ->
                if (call.method == "isUnmetered") {
                    val network = app.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                    result.success(network.activeNetwork != null && !network.isActiveNetworkMetered)
                } else {
                    result.notImplemented()
                }
            }
    }
}
