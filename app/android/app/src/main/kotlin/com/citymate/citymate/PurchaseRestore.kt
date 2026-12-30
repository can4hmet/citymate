package com.citymate.citymate

import android.app.Activity
import android.os.Handler
import android.os.Looper
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.QueryPurchasesParams
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Read owned subscriptions only. This bridge never launches a billing flow. */
internal class PurchaseRestore(private val activity: Activity) {
    private val main = Handler(Looper.getMainLooper())
    private var client: BillingClient? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "citymate/purchases").setMethodCallHandler { call, reply ->
            if (call.method != "restore") return@setMethodCallHandler reply.notImplemented()
            val products = call.argument<List<String>>("products")?.toSet()
            if (client != null || activity.isFinishing || activity.isDestroyed ||
                products.isNullOrEmpty()) {
                return@setMethodCallHandler reply.error("unavailable", null, null)
            }
            try {
                query(products, reply)
            } catch (_: Exception) {
                client?.let { runCatching { it.endConnection() } }
                client = null
                reply.error("unavailable", null, null)
            }
        }
    }

    private fun query(products: Set<String>, reply: MethodChannel.Result) {
        val billing = BillingClient.newBuilder(activity.applicationContext)
            .setListener { _, _ -> }
            .enablePendingPurchases(
                PendingPurchasesParams.newBuilder().enableOneTimeProducts().build()
            )
            .build()
        client = billing
        lateinit var timeout: Runnable
        fun finish(proofs: List<String>? = null, error: String = "unavailable") {
            main.post {
                if (client !== billing) return@post
                client = null
                main.removeCallbacks(timeout)
                runCatching { billing.endConnection() }
                if (proofs == null) reply.error(error, null, null) else reply.success(proofs)
            }
        }
        timeout = Runnable { finish() }
        main.postDelayed(timeout, 20_000)
        billing.startConnection(object : BillingClientStateListener {
            override fun onBillingServiceDisconnected() = finish()
            override fun onBillingSetupFinished(result: BillingResult) {
                if (result.responseCode != BillingClient.BillingResponseCode.OK) return finish()
                val params = QueryPurchasesParams.newBuilder()
                    .setProductType(BillingClient.ProductType.SUBS).build()
                try {
                    billing.queryPurchasesAsync(params) { response, purchases ->
                        if (response.responseCode != BillingClient.BillingResponseCode.OK) {
                            finish()
                            return@queryPurchasesAsync
                        }
                        val matches = purchases.filter { p -> p.products.any { it in products } }
                        val proofs = matches.filter {
                            it.purchaseState == Purchase.PurchaseState.PURCHASED && it.isAcknowledged
                        }.map { it.purchaseToken }.distinct()
                        if (matches.isNotEmpty() && proofs.isEmpty()) finish(error = "pending")
                        else finish(proofs)
                    }
                } catch (_: Exception) {
                    finish()
                }
            }
        })
    }
}
