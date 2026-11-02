package com.snapfast.app.billing

import com.snapfast.app.L10n
import com.snapfast.app.R

import android.app.Activity
import android.content.Context
import com.android.billingclient.api.*
import com.snapfast.app.data.SettingsStore
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/** Play Console setup: one subscription with two base plans; the yearly/monthly plans carry a 7-day free-trial offer. */
const val PREMIUM_SUB_ID = "snapfast_premium"
const val BASE_PLAN_MONTHLY = "monthly"
const val BASE_PLAN_YEARLY = "yearly"
const val OFFER_TRIAL_7D = "trial-7d"
const val FREE_SCANS_PER_DAY = 3

data class Plan(
    val basePlanId: String,
    val title: String,
    val price: String,          // formatted by Play (or mock label)
    val hasTrial: Boolean,
    val offerToken: String?,    // null in mock mode
)

/** Server-side verification hook. Return true only if the backend confirms an active entitlement. */
interface PurchaseVerifier {
    suspend fun verify(productId: String, purchaseToken: String, packageName: String): Boolean
}

/** Default when no backend is configured: trusts the Play client result (NOT fraud-proof). */
object ClientTrustVerifier : PurchaseVerifier {
    override suspend fun verify(productId: String, purchaseToken: String, packageName: String) = true
}

/** Calls the backend described in server/README.md: POST {url} → {"active": bool, "expiryTimeMillis": long}. */
class HttpPurchaseVerifier(private val url: String) : PurchaseVerifier {
    override suspend fun verify(productId: String, purchaseToken: String, packageName: String): Boolean = withContext(Dispatchers.IO) {
        runCatching {
            val c = (URL(url).openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"; doOutput = true; connectTimeout = 10_000; readTimeout = 15_000
                setRequestProperty("Content-Type", "application/json")
            }
            try {
                c.outputStream.use {
                    it.write(JSONObject().put("packageName", packageName).put("productId", productId)
                        .put("purchaseToken", purchaseToken).toString().toByteArray())
                }
                c.responseCode == 200 && JSONObject(c.inputStream.bufferedReader().readText()).optBoolean("active", false)
            } finally { c.disconnect() }
        }.getOrDefault(false)
    }
}

/**
 * Wrapper over Google Play Billing 7. In mock mode (debug default) plans are fake and "buying"
 * flips the local premium flag, so the paywall can be tested without Play Console.
 */
class BillingManager(
    private val ctx: Context,
    private val settings: SettingsStore,
    private val verifier: PurchaseVerifier,
) : PurchasesUpdatedListener {
    private var client: BillingClient? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val _plans = MutableStateFlow<List<Plan>>(emptyList())
    val plans: StateFlow<List<Plan>> = _plans
    private val _error = MutableStateFlow<String?>(null)
    val error: StateFlow<String?> = _error
    private var details: ProductDetails? = null
    private var pendingTrial = false

    /** Records the trial end (purchase time + 7 days) for the T-48h reminder, then schedules it. */
    private fun onActivated(purchaseTimeMs: Long) {
        val trial = pendingTrial; pendingTrial = false
        settings.update { it.copy(premium = true, trialEndMs = if (trial) com.snapfast.app.domain.Trust.trialEnd(purchaseTimeMs) else it.trialEndMs) }
        com.snapfast.app.reminders.TrialReminder.schedule(ctx)
    }

    private val mock get() = settings.state.value.mockBilling

    fun connect() {
        if (mock) {
            _plans.value = listOf(
                // Test prices only (debug). Yearly follows the regional tier in docs/PRICING.md; real prices come from Play.
                Plan(BASE_PLAN_MONTHLY, "Monthly", "US$4.99", true, null),
                Plan(BASE_PLAN_YEARLY, "Yearly", "US$" + com.snapfast.app.domain.Pricing.tierFor(java.util.Locale.getDefault().country).yearlyUsd, true, null))
            return
        }
        if (client != null) return
        val c = BillingClient.newBuilder(ctx).setListener(this)
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build()).build()
        client = c
        c.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(r: BillingResult) {
                if (r.responseCode == BillingClient.BillingResponseCode.OK) { loadPlans(); refresh() }
                else _error.value = L10n.f(R.string.err_billing, "Billing unavailable: %1\$s", r.debugMessage)
            }
            override fun onBillingServiceDisconnected() { client = null }
        })
    }

    private fun loadPlans() {
        val q = QueryProductDetailsParams.newBuilder().setProductList(listOf(
            QueryProductDetailsParams.Product.newBuilder().setProductId(PREMIUM_SUB_ID)
                .setProductType(BillingClient.ProductType.SUBS).build())).build()
        client?.queryProductDetailsAsync(q) { r, list ->
            val d = list.firstOrNull()
            if (r.responseCode != BillingClient.BillingResponseCode.OK || d == null) {
                _error.value = L10n.f(R.string.err_sub_missing, "Subscription not found (%1\$s)", r.debugMessage); return@queryProductDetailsAsync
            }
            details = d
            _plans.value = plansFrom(d.subscriptionOfferDetails.orEmpty())
        }
    }

    /** Prefer the trial offer for each base plan when the user is eligible (Play only returns eligible offers). */
    private fun plansFrom(offers: List<ProductDetails.SubscriptionOfferDetails>): List<Plan> =
        listOf(BASE_PLAN_MONTHLY to "Monthly", BASE_PLAN_YEARLY to "Yearly").mapNotNull { (id, title) ->
            val forPlan = offers.filter { it.basePlanId == id }
            val trial = forPlan.firstOrNull { it.offerId == OFFER_TRIAL_7D }
            val chosen = trial ?: forPlan.firstOrNull { it.offerId == null } ?: forPlan.firstOrNull() ?: return@mapNotNull null
            val price = chosen.pricingPhases.pricingPhaseList.lastOrNull()?.formattedPrice ?: "?"
            Plan(id, title, price, trial != null, chosen.offerToken)
        }

    private fun refresh() {
        client?.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.SUBS).build()) { _, list ->
            handle(list, fromRestore = true)
        }
    }

    fun purchase(activity: Activity, basePlanId: String) {
        val trial = _plans.value.firstOrNull { it.basePlanId == basePlanId }?.hasTrial == true
        pendingTrial = trial
        if (mock) { onActivated(System.currentTimeMillis()); return }
        val c = client; val d = details
        val plan = _plans.value.firstOrNull { it.basePlanId == basePlanId }
        if (c == null || d == null || plan?.offerToken == null) { _error.value = L10n.f(R.string.err_plans, "Plans not loaded yet"); connect(); return }
        val params = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(
            BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(d).setOfferToken(plan.offerToken).build())).build()
        c.launchBillingFlow(activity, params)
    }

    fun restore() { if (!mock) refresh() }

    override fun onPurchasesUpdated(r: BillingResult, purchases: MutableList<Purchase>?) {
        if (r.responseCode == BillingClient.BillingResponseCode.OK) handle(purchases.orEmpty(), fromRestore = false)
        else if (r.responseCode != BillingClient.BillingResponseCode.USER_CANCELED) _error.value = r.debugMessage
    }

    private fun handle(list: List<Purchase>, fromRestore: Boolean) {
        scope.launch {
            val owned = list.filter { it.products.contains(PREMIUM_SUB_ID) && it.purchaseState == Purchase.PurchaseState.PURCHASED }
            var active = false
            for (p in owned) {
                if (verifier.verify(PREMIUM_SUB_ID, p.purchaseToken, ctx.packageName)) {
                    active = true
                    if (!p.isAcknowledged) client?.acknowledgePurchase(
                        AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.purchaseToken).build()) {}
                }
            }
            if (active && !fromRestore) onActivated(owned.maxOf { it.purchaseTime })
            else if (fromRestore) settings.update { it.copy(premium = active, trialEndMs = if (active) it.trialEndMs else 0L) }
        }
    }
}
