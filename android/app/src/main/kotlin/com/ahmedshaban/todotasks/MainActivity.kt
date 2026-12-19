package com.ahmedshaban.todotasks

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The app's one activity, plus the two ways another surface can start it: a
 * text share from another app, and a tap on the "Add task" widget.
 *
 * Both arrive as intents. A cold start hands them to Flutter once the engine is
 * up, through a pull the Dart side makes on start; a warm start is pushed on
 * the same channel. The intent is cleared as soon as it is read, so an activity
 * that is recreated cannot deliver the same share twice.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingShare: String? = null
    private var pendingQuickAdd: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val created = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        created.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeShare" -> {
                    result.success(pendingShare)
                    pendingShare = null
                }
                "takeQuickAdd" -> {
                    result.success(pendingQuickAdd)
                    pendingQuickAdd = false
                }
                else -> result.notImplemented()
            }
        }
        channel = created
        // A cold start: the intent is held until Dart asks for it.
        capture(intent, push = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // A warm start: Flutter is already listening, so the request is pushed.
        capture(intent, push = true)
    }

    private fun capture(intent: Intent?, push: Boolean) {
        if (intent == null) return
        var changed = false
        if (intent.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            val text = intent.getStringExtra(Intent.EXTRA_TEXT)
            if (!text.isNullOrBlank()) {
                pendingShare = text
                changed = true
            }
        }
        if (intent.action == ACTION_QUICK_ADD) {
            pendingQuickAdd = true
            changed = true
        }
        if (!changed) return
        // Read once, whatever happens to the activity afterwards.
        intent.action = null
        intent.removeExtra(Intent.EXTRA_TEXT)
        if (!push) return
        val share = pendingShare
        if (share != null) {
            channel?.invokeMethod("shared", share)
            pendingShare = null
        }
        if (pendingQuickAdd) {
            channel?.invokeMethod("quickAdd", true)
            pendingQuickAdd = false
        }
    }

    companion object {
        const val CHANNEL = "todo_tasks/intents"
        const val ACTION_QUICK_ADD = "com.ahmedshaban.todotasks.QUICK_ADD"
    }
}
