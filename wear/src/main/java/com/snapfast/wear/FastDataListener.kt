package com.snapfast.wear

import android.content.ComponentName
import androidx.wear.tiles.TileService
import androidx.wear.watchface.complications.datasource.ComplicationDataSourceUpdateRequester
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.WearableListenerService

/** Receives the phone's fasting state and refreshes the tile and complication. */
class FastDataListener : WearableListenerService() {
    override fun onDataChanged(events: DataEventBuffer) {
        events.forEach { e ->
            if (e.dataItem.uri.path != "/snapfast/fast") return@forEach
            val m = DataMapItem.fromDataItem(e.dataItem).dataMap
            FastState.save(this, FastState(m.getLong("activeStart"), m.getInt("targetH", 16), m.getInt("fastH", 16), m.getInt("eatStartMin", 720), m.getLong("at")))
        }
        TileService.getUpdater(this).requestUpdate(FastTileService::class.java)
        ComplicationDataSourceUpdateRequester.create(this, ComponentName(this, FastComplicationService::class.java)).requestUpdateAll()
    }
}
