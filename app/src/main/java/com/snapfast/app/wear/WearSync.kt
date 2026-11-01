package com.snapfast.app.wear

import android.content.Context
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.FastingEngine

/** Pushes the fasting state to a paired Wear OS watch (Data Layer). No-op without Play services or a watch. */
object WearSync {
    const val PATH = "/snapfast/fast"
    fun push(ctx: Context, s: Settings) {
        runCatching {
            val st = FastingEngine.status(s)
            val req = PutDataMapRequest.create(PATH).apply {
                dataMap.putLong("activeStart", s.activeFastStart)
                dataMap.putInt("targetH", FastingEngine.manualTargetHours(s))
                dataMap.putInt("fastH", FastingEngine.fastHours(s))
                dataMap.putInt("eatStartMin", s.eatingStartMinute)
                dataMap.putString("protocol", s.protocolId)
                dataMap.putBoolean("inWindow", st.inEatingWindow)
                dataMap.putLong("at", System.currentTimeMillis())
            }.asPutDataRequest().setUrgent()
            Wearable.getDataClient(ctx).putDataItem(req)
        }
    }
}
