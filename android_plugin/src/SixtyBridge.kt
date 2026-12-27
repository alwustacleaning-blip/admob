package com.godot.game

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.SystemClock
import android.util.Log
import androidx.core.content.FileProvider
import com.google.android.gms.games.PlayGames
import com.google.android.gms.games.PlayGamesSdk
import com.google.android.libraries.ads.mobile.sdk.MobileAds
import com.google.android.libraries.ads.mobile.sdk.common.AdRequest
import com.google.android.libraries.ads.mobile.sdk.common.FullScreenContentError
import com.google.android.libraries.ads.mobile.sdk.common.PreloadConfiguration
import com.google.android.libraries.ads.mobile.sdk.initialization.InitializationConfig
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAdEventCallback
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAdPreloader
import com.google.android.ump.ConsentInformation
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.UserMessagingPlatform
import com.google.firebase.FirebaseApp
import com.google.firebase.analytics.FirebaseAnalytics
import com.google.firebase.crashlytics.FirebaseCrashlytics
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot
import org.json.JSONObject
import java.io.File
import java.util.concurrent.atomic.AtomicBoolean

/** Separate class so it cannot clash with the FileProvider declared by the engine. */
class ShareProvider : FileProvider()

/**
 * Google services for the game: consent, rewarded ads, analytics, crash reports,
 * Play Games and sharing. Everything degrades quietly when it is not configured.
 */
class SixtyBridge(godot: Godot) : GodotPlugin(godot) {
    private companion object {
        const val TAG = "SixtyBridge"
        const val TEST_REWARDED = "ca-app-pub-3940256099942544/5224354917"
    }

    private val adsStarted = AtomicBoolean(false)
    private val rewardedUnit = if (BuildConfig.DEBUG) TEST_REWARDED else BuildConfig.ADMOB_REWARDED
    private var consent: ConsentInformation? = null
    @Volatile private var retryConsentAt = Long.MAX_VALUE      // set when the first try had no network
    private var analytics: FirebaseAnalytics? = null
    private var signedIn = false
    private val gamesOn = BuildConfig.GAMES_APP_ID.isNotEmpty()
    private var clip: ClipEncoder? = null

    override fun getPluginName() = "SixtyBridge"

    override fun getPluginSignals() = setOf(
        SignalInfo("rewarded_result", Boolean::class.javaObjectType, String::class.java),
        SignalInfo("clip_encoded", String::class.java)
    )

    @UsedByGodot
    fun initialize(statistics: Boolean) {
        val act = activity ?: return
        startFirebase(act, statistics)
        if (gamesOn) {
            PlayGamesSdk.initialize(act)
            PlayGames.getGamesSignInClient(act).isAuthenticated.addOnCompleteListener {
                signedIn = it.isSuccessful && it.result.isAuthenticated
            }
        }
        act.runOnUiThread { askConsent(act) }
    }

    // ------------------------------------------------------------- consent, then ads
    private fun askConsent(act: Activity) {
        val info = UserMessagingPlatform.getConsentInformation(act)
        consent = info
        info.requestConsentInfoUpdate(act, ConsentRequestParameters.Builder().build(), {
            UserMessagingPlatform.loadAndShowConsentFormIfRequired(act) { err ->
                if (err != null) Log.w(TAG, "consent form: ${err.message}")
                if (info.canRequestAds()) startAds(act)
            }
        }, { err ->
            Log.w(TAG, "consent update: ${err.message}")
            retryConsentAt = SystemClock.elapsedRealtime() + 45_000
        })
        // Choices saved in an earlier session are enough to start.
        if (info.canRequestAds()) startAds(act)
    }

    private fun startAds(act: Activity) {
        if (!adsStarted.compareAndSet(false, true)) return
        Thread {
            MobileAds.initialize(act, InitializationConfig.Builder(BuildConfig.ADMOB_APP_ID).build()) {}
            RewardedAdPreloader.start(rewardedUnit, PreloadConfiguration(AdRequest.Builder(rewardedUnit).build()))
        }.start()
    }

    @UsedByGodot
    fun isRewardedReady(): Boolean = adsStarted.get() && RewardedAdPreloader.isAdAvailable(rewardedUnit)

    /** Called on menu screens only, so a consent form can never interrupt a round. */
    @UsedByGodot
    fun retryIfOffline() {
        val act = activity ?: return
        if (adsStarted.get() || SystemClock.elapsedRealtime() < retryConsentAt) return
        retryConsentAt = Long.MAX_VALUE
        act.runOnUiThread { askConsent(act) }
    }

    @UsedByGodot
    fun showRewarded(placement: String) {
        val act = activity
        if (act == null) {
            emitSignal("rewarded_result", false, placement)
            return
        }
        act.runOnUiThread {
            val ad = if (adsStarted.get()) RewardedAdPreloader.pollAd(rewardedUnit) else null
            if (ad == null) {
                emitSignal("rewarded_result", false, placement)
                return@runOnUiThread
            }
            val earned = AtomicBoolean(false)
            val told = AtomicBoolean(false)
            fun finish() {
                if (told.compareAndSet(false, true)) emitSignal("rewarded_result", earned.get(), placement)
            }
            ad.adEventCallback = object : RewardedAdEventCallback {
                // The reward callback comes first; the game continues only after the ad is closed.
                override fun onAdDismissedFullScreenContent() = finish()
                override fun onAdFailedToShowFullScreenContent(fullScreenContentError: FullScreenContentError) {
                    Log.w(TAG, "ad failed to show: ${fullScreenContentError.message}")
                    finish()
                }
            }
            ad.show(act) { earned.set(true) }
        }
    }

    @UsedByGodot
    fun privacyOptionsRequired(): Boolean =
        consent?.privacyOptionsRequirementStatus == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

    @UsedByGodot
    fun showPrivacyOptions() {
        val act = activity ?: return
        act.runOnUiThread { UserMessagingPlatform.showPrivacyOptionsForm(act) {} }
    }

    // ------------------------------------------------------------- analytics and crashes
    private fun startFirebase(ctx: Context, on: Boolean) {
        // Without google-services.json there is no default app, and nothing is collected.
        if (FirebaseApp.getApps(ctx).isEmpty()) {
            Log.i(TAG, "Firebase is not configured")
            return
        }
        analytics = FirebaseAnalytics.getInstance(ctx)
        setAnalyticsEnabled(on)
    }

    @UsedByGodot
    fun setAnalyticsEnabled(on: Boolean) {
        val a = analytics ?: return
        a.setAnalyticsCollectionEnabled(on)
        FirebaseCrashlytics.getInstance().isCrashlyticsCollectionEnabled = on
    }

    @UsedByGodot
    fun logEvent(name: String, json: String) {
        val a = analytics ?: return
        val b = Bundle()
        val o = JSONObject(json)
        for (k in o.keys()) {
            when (val v = o.get(k)) {
                is Number -> if (v.toDouble() % 1.0 == 0.0) b.putLong(k, v.toLong()) else b.putDouble(k, v.toDouble())
                else -> b.putString(k, v.toString().take(100))
            }
        }
        a.logEvent(name, b)
        FirebaseCrashlytics.getInstance().log("$name $json")
    }

    @UsedByGodot
    fun setUserProperty(key: String, value: String) {
        analytics?.setUserProperty(key, value)
    }

    // ------------------------------------------------------------- Play Games
    @UsedByGodot
    fun gamesSignedIn(): Boolean = signedIn

    @UsedByGodot
    fun gamesSignIn() {
        val act = activity ?: return
        if (!gamesOn) return
        PlayGames.getGamesSignInClient(act).signIn().addOnCompleteListener {
            signedIn = it.isSuccessful && it.result.isAuthenticated
            if (signedIn) showLeaderboards()
        }
    }

    private fun gameId(key: String): String =
        try { JSONObject(BuildConfig.GAMES_IDS).optString(key, "") } catch (_: Exception) { "" }

    @UsedByGodot
    fun submitScore(board: String, score: Int) {
        val act = activity ?: return
        val id = gameId("board_$board")
        if (signedIn && id.isNotEmpty()) PlayGames.getLeaderboardsClient(act).submitScore(id, score.toLong())
    }

    @UsedByGodot
    fun unlockAchievement(id: String) {
        val act = activity ?: return
        val g = gameId("ach_$id")
        if (signedIn && g.isNotEmpty()) PlayGames.getAchievementsClient(act).unlock(g)
    }

    @UsedByGodot
    fun showLeaderboards() {
        val act = activity ?: return
        if (!signedIn) return
        PlayGames.getLeaderboardsClient(act).allLeaderboardsIntent.addOnSuccessListener {
            @Suppress("DEPRECATION")
            act.startActivityForResult(it, 9001)
        }
    }

    // ------------------------------------------------------------- sharing
    @UsedByGodot
    fun share(text: String, path: String) {
        val act = activity ?: return
        act.runOnUiThread {
            val i = Intent(Intent.ACTION_SEND)
            i.putExtra(Intent.EXTRA_TEXT, text)
            val f = File(path)
            if (path.isNotEmpty() && f.exists()) {
                val uri: Uri = FileProvider.getUriForFile(act, act.packageName + ".share", f)
                i.type = if (path.endsWith(".mp4")) "video/mp4" else "image/png"
                i.putExtra(Intent.EXTRA_STREAM, uri)
                i.clipData = android.content.ClipData.newRawUri("", uri)
                i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } else {
                i.type = "text/plain"
            }
            act.startActivity(Intent.createChooser(i, null))
        }
    }

    @UsedByGodot
    fun clipBegin(path: String, w: Int, h: Int, fps: Int): Boolean = try {
        clip = ClipEncoder(path, w, h, fps)
        true
    } catch (e: Exception) {
        Log.w(TAG, "no encoder", e)
        clip = null
        false
    }

    @UsedByGodot
    fun clipFrame(rgba: ByteArray) {
        clip?.frame(rgba)
    }

    @UsedByGodot
    fun clipEnd() {
        val c = clip
        clip = null
        if (c == null) emitSignal("clip_encoded", "")
        else c.finish { ok -> emitSignal("clip_encoded", if (ok) c.path else "") }
    }
}
