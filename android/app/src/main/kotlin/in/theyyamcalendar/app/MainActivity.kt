package `in`.theyyamcalendar.app

import android.app.AlertDialog
import android.os.Build
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var updates: AppUpdateManager? = null
    private var resumed = false
    private var offerChecked = false
    private var readyPromptShown = false
    private var restartLabel = ""
    private var restartMessage = ""
    private var laterLabel = ""

    private val installListener = InstallStateUpdatedListener { state ->
        if (state.installStatus() == InstallStatus.DOWNLOADED) {
            runOnUiThread { offerRestart() }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "theyyam_calendar/play_updates")
            .setMethodCallHandler { call, result ->
                if (call.method != "check") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                restartLabel = call.argument<String>("restart") ?: "Restart"
                restartMessage = call.argument<String>("ready") ?: "The update is ready to install."
                laterLabel = call.argument<String>("later") ?: "Later"
                if (updates == null && installedFromPlay()) {
                    updates = AppUpdateManagerFactory.create(this).also {
                        it.registerListener(installListener)
                    }
                    checkForUpdate()
                }
                result.success(null)
            }
    }

    @Suppress("DEPRECATION")
    private fun installedFromPlay(): Boolean = runCatching {
        val installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            packageManager.getInstallSourceInfo(packageName).installingPackageName
        } else {
            packageManager.getInstallerPackageName(packageName)
        }
        installer == "com.android.vending"
    }.getOrDefault(false)

    private fun checkForUpdate() {
        val manager = updates ?: return
        manager.appUpdateInfo.addOnSuccessListener(this) { info ->
            if (!resumed || isFinishing || isDestroyed) return@addOnSuccessListener
            if (info.installStatus() == InstallStatus.DOWNLOADED) {
                offerRestart()
                return@addOnSuccessListener
            }
            if (offerChecked) return@addOnSuccessListener
            offerChecked = true
            val flexible = AppUpdateOptions.newBuilder(AppUpdateType.FLEXIBLE).build()
            if (info.updateAvailability() != UpdateAvailability.UPDATE_AVAILABLE ||
                !info.isUpdateTypeAllowed(flexible)
            ) return@addOnSuccessListener

            val settings = getSharedPreferences("play_update_prompts", MODE_PRIVATE)
            val version = info.availableVersionCode().toString()
            val now = System.currentTimeMillis()
            val lastPrompt = settings.getLong(version, 0)
            if (now >= lastPrompt && now - lastPrompt < PROMPT_INTERVAL_MS) {
                return@addOnSuccessListener
            }
            @Suppress("DEPRECATION")
            val started = runCatching { manager.startUpdateFlowForResult(info, this, flexible, UPDATE_REQUEST) }
                .getOrDefault(false)
            if (started) settings.edit().putLong(version, now).apply()
        }
    }

    private fun offerRestart() {
        if (!resumed || readyPromptShown || isFinishing || isDestroyed) return
        val manager = updates ?: return
        readyPromptShown = true
        AlertDialog.Builder(this)
            .setMessage(restartMessage)
            .setPositiveButton(restartLabel) { _, _ -> manager.completeUpdate() }
            .setNegativeButton(laterLabel, null)
            .show()
    }

    override fun onPostResume() {
        super.onPostResume()
        resumed = true
        checkForUpdate()
    }

    override fun onPause() {
        resumed = false
        super.onPause()
    }

    override fun onDestroy() {
        updates?.unregisterListener(installListener)
        super.onDestroy()
    }

    private companion object {
        const val UPDATE_REQUEST = 204
        const val PROMPT_INTERVAL_MS = 3L * 24 * 60 * 60 * 1000
    }
}
