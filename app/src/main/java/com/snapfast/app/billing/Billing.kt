package com.snapfast.app.billing

import android.app.Activity
import android.content.Context
import com.android.billingclient.api.*
import com.snapfast.app.data.SettingsStore

const val PREMIUM_SUB_ID = "snapfast_premium" // create this subscription in Play Console
const val FREE_SCANS_PER_DAY = 3

/**
 * Thin wrapper over Google Play Billing. When mock mode is on (debug default), purchases just
 * flip the local premium flag so the paywall can be tested without a Play Console setup.
 */
class BillingManager(private val ctx: Context, private val settings: SettingsStore) : PurchasesUpdatedListener {
    private var client: BillingClient? = null
    var lastError: String? = null; private set

    private val mock get() = settings.state.value.mockBilling

    fun connect() {
        if (mock || client != null) return
        val c = BillingClient.newBuilder(ctx).setListener(this)
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build()).build()
        client = c
        c.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(r: BillingResult) { if (r.responseCode == BillingClient.BillingResponseCode.OK) refresh() }
            override fun onBillingServiceDisconnected() { client = null }
        })
    }

    private fun refresh() {
        client?.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.SUBS).build()) { _, list ->
            val active = list.any { it.products.contains(PREMIUM_SUB_ID) && it.purchaseState == Purchase.PurchaseState.PURCHASED }
            settings.update { it.copy(premium = active) }
            list.forEach(::acknowledge)
        }
    }

    fun purchase(activity: Activity) {
        if (mock) { settings.update { it.copy(premium = true) }; return }
        val c = client ?: run { lastError = "Billing not connected"; connect(); return }
        val q = QueryProductDetailsParams.newBuilder().setProductList(listOf(
            QueryProductDetailsParams.Product.newBuilder().setProductId(PREMIUM_SUB_ID)
                .setProductType(BillingClient.ProductType.SUBS).build())).build()
        c.queryProductDetailsAsync(q) { r, details ->
            val d = details.firstOrNull()
            val offer = d?.subscriptionOfferDetails?.firstOrNull()
            if (r.responseCode != BillingClient.BillingResponseCode.OK || d == null || offer == null) {
                lastError = "Subscription not available (${r.debugMessage})"; return@queryProductDetailsAsync
            }
            val params = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(
                BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(d)
                    .setOfferToken(offer.offerToken).build())).build()
            activity.runOnUiThread { c.launchBillingFlow(activity, params) }
        }
    }

    fun mockCancel() { if (mock) settings.update { it.copy(premium = false) } }

    override fun onPurchasesUpdated(r: BillingResult, purchases: MutableList<Purchase>?) {
        if (r.responseCode == BillingClient.BillingResponseCode.OK) {
            purchases?.forEach(::acknowledge)
            if (purchases?.any { it.purchaseState == Purchase.PurchaseState.PURCHASED } == true)
                settings.update { it.copy(premium = true) }
        }
    }

    private fun acknowledge(p: Purchase) {
        if (p.purchaseState == Purchase.PurchaseState.PURCHASED && !p.isAcknowledged)
            client?.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.purchaseToken).build()) {}
    }
}
