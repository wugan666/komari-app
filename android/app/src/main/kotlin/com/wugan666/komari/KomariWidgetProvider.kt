package com.wugan666.komari

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

/**
 * 桌面小组件：当前面板的在线数、总上下行和几个节点的 CPU / 内存。
 * 数据由 Dart（NativeBridge.updateSummary）经 home_widget 写入 "summary"（JSON）。
 */
class KomariWidgetProvider : HomeWidgetProvider() {
    private val rowIds = intArrayOf(R.id.row0, R.id.row1, R.id.row2, R.id.row3, R.id.row4, R.id.row5)
    private val nameIds = intArrayOf(R.id.name0, R.id.name1, R.id.name2, R.id.name3, R.id.name4, R.id.name5)
    private val valueIds = intArrayOf(R.id.value0, R.id.value1, R.id.value2, R.id.value3, R.id.value4, R.id.value5)
    private val dotIds = intArrayOf(R.id.dot0, R.id.dot1, R.id.dot2, R.id.dot3, R.id.dot4, R.id.dot5)

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, build(context, appWidgetManager.getAppWidgetOptions(id), widgetData))
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val data = es.antonborri.home_widget.HomeWidgetPlugin.getData(context)
        appWidgetManager.updateAppWidget(appWidgetId, build(context, newOptions, data))
    }

    private fun build(context: Context, options: Bundle, widgetData: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.komari_widget)
        views.setOnClickPendingIntent(R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
        val raw = widgetData.getString("summary", null)
        if (raw == null) {
            views.setTextViewText(R.id.title, context.getString(R.string.widget_empty))
            views.setTextViewText(R.id.count, "")
            views.setTextViewText(R.id.speed, "")
            views.setTextViewText(R.id.updated, "")
            for (row in rowIds) views.setViewVisibility(row, View.GONE)
            return views
        }
        val json = try { JSONObject(raw) } catch (e: Exception) { JSONObject() }
        views.setTextViewText(R.id.title, json.optString("title", "Komari"))
        views.setTextViewText(R.id.count, "${json.optInt("online")}/${json.optInt("total")}")
        views.setTextViewText(R.id.speed, "↑ ${json.optString("up")}   ↓ ${json.optString("down")}")
        views.setTextViewText(R.id.updated, json.optString("updated"))

        // 高度够时才显示节点行：每行约 22dp
        val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110)
        val maxRows = ((minHeight - 76) / 22).coerceIn(0, rowIds.size)
        val nodes = json.optJSONArray("nodes")
        for (i in rowIds.indices) {
            val node = nodes?.optJSONObject(i)
            if (node == null || i >= maxRows) {
                views.setViewVisibility(rowIds[i], View.GONE)
                continue
            }
            views.setViewVisibility(rowIds[i], View.VISIBLE)
            views.setTextViewText(nameIds[i], node.optString("name"))
            val online = node.optBoolean("online")
            views.setTextViewText(
                valueIds[i],
                if (online) "CPU ${node.optString("cpu")} · RAM ${node.optString("ram")}" else context.getString(R.string.widget_offline),
            )
            views.setImageViewResource(dotIds[i], if (online) R.drawable.widget_dot_online else R.drawable.widget_dot_offline)
        }
        return views
    }
}
