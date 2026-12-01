package com.rprieto.andenlibre

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.concurrent.Executors

class StationDeparturesWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) updateAppWidget(context, appWidgetManager, appWidgetId)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        updateAppWidget(context, appWidgetManager, appWidgetId)
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_REFRESH) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, StationDeparturesWidgetProvider::class.java)
            )
            onUpdate(context, manager, ids)
            refreshFromBackend(context)
            return
        }
        if (intent.action == AppWidgetManager.ACTION_APPWIDGET_UPDATE &&
            intent.getIntArrayExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS)?.isEmpty() != false
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, StationDeparturesWidgetProvider::class.java)
            )
            onUpdate(context, manager, ids)
            return
        }
        super.onReceive(context, intent)
    }

    private fun refreshFromBackend(context: Context) {
        val result = goAsync()
        refreshExecutor.execute {
            var connection: HttpURLConnection? = null
            try {
                val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                val (stationCode, _) = selectedStation(prefs)
                val baseUrl = prefs.getString(KEY_SUPABASE_URL, null)
                    ?.trimEnd('/') ?: return@execute
                val anonKey = prefs.getString(KEY_SUPABASE_ANON_KEY, null)
                    ?.takeIf { it.isNotBlank() } ?: return@execute
                if (!baseUrl.startsWith("https://")) return@execute

                val encodedStation = URLEncoder.encode(stationCode, "UTF-8")
                connection = URL(
                    "$baseUrl/functions/v1/adif-board?station=$encodedStation&type=departures"
                ).openConnection() as HttpURLConnection
                connection!!.connectTimeout = 6000
                connection!!.readTimeout = 8000
                connection!!.requestMethod = "GET"
                connection!!.setRequestProperty("apikey", anonKey)
                connection!!.setRequestProperty("Authorization", "Bearer $anonKey")
                connection!!.setRequestProperty("Accept", "application/json")
                if (connection!!.responseCode != HttpURLConnection.HTTP_OK) return@execute

                val body = connection!!.inputStream.bufferedReader().use { it.readText() }
                val items = JSONObject(body).optJSONArray("items") ?: JSONArray()
                if (items.length() > 0) {
                    prefs.edit()
                        .putString("flutter.stationDeparturesJSON.$stationCode", items.toString())
                        .putString(
                            "flutter.stationDeparturesUpdatedAt.$stationCode",
                            Instant.now().toString()
                        )
                        .apply()
                }
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(
                    ComponentName(context, StationDeparturesWidgetProvider::class.java)
                )
                for (id in ids) updateAppWidget(context, manager, id)
            } catch (_: Exception) {
                // Keep showing the last cached board when the live request fails.
            } finally {
                connection?.disconnect()
                result.finish()
            }
        }
    }

    companion object {
        const val ACTION_REFRESH = "com.rprieto.andenlibre/widget-refresh"
        private const val PREFERENCES = "FlutterSharedPreferences"
        private const val KEY_SUPABASE_URL = "flutter.widgetSupabaseUrl"
        private const val KEY_SUPABASE_ANON_KEY = "flutter.widgetSupabaseAnonKey"
        private val refreshExecutor = Executors.newSingleThreadExecutor()

        private data class ServiceStyle(
            val label: String,
            val background: Int,
            val textColor: Int = Color.WHITE,
        )
        private data class RowIds(
            val row: Int,
            val time: Int,
            val service: Int,
            val number: Int,
            val delay: Int,
            val destination: Int,
            val platform: Int,
        )
        private data class Departure(
            val time: String,
            val service: String,
            val serviceBackground: Int,
            val serviceTextColor: Int,
            val number: String,
            val delay: Int,
            val destination: String,
            val platform: String,
            val minutesUntil: Int,
        )

        private val rowIds = listOf(
            RowIds(R.id.widget_row_1, R.id.widget_row_1_time, R.id.widget_row_1_service,
                R.id.widget_row_1_number, R.id.widget_row_1_delay,
                R.id.widget_row_1_destination, R.id.widget_row_1_platform),
            RowIds(R.id.widget_row_2, R.id.widget_row_2_time, R.id.widget_row_2_service,
                R.id.widget_row_2_number, R.id.widget_row_2_delay,
                R.id.widget_row_2_destination, R.id.widget_row_2_platform),
            RowIds(R.id.widget_row_3, R.id.widget_row_3_time, R.id.widget_row_3_service,
                R.id.widget_row_3_number, R.id.widget_row_3_delay,
                R.id.widget_row_3_destination, R.id.widget_row_3_platform),
            RowIds(R.id.widget_row_4, R.id.widget_row_4_time, R.id.widget_row_4_service,
                R.id.widget_row_4_number, R.id.widget_row_4_delay,
                R.id.widget_row_4_destination, R.id.widget_row_4_platform),
            RowIds(R.id.widget_row_5, R.id.widget_row_5_time, R.id.widget_row_5_service,
                R.id.widget_row_5_number, R.id.widget_row_5_delay,
                R.id.widget_row_5_destination, R.id.widget_row_5_platform),
        )

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            val (stationCode, stationName) = selectedStation(prefs)
            val departuresJson = prefs.getString(
                "flutter.stationDeparturesJSON.$stationCode", "[]"
            ) ?: "[]"
            val nowMinutes = java.time.LocalTime.now().let { it.hour * 60 + it.minute }
            val departures = parseDepartures(departuresJson, nowMinutes)

            val height = appWidgetManager.getAppWidgetOptions(appWidgetId).getInt(
                AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110
            )
            val rowLimit = when {
                height >= 300 -> 5
                height >= 255 -> 4
                height >= 205 -> 3
                height >= 155 -> 2
                else -> 1
            }
            val views = RemoteViews(context.packageName, R.layout.widget_station_departures)
            views.setTextViewText(R.id.widget_station_name, stationName)
            views.setTextViewText(
                R.id.widget_updated_at,
                updatedLabel(prefs.getString("flutter.stationDeparturesUpdatedAt.$stationCode", null))
            )

            val refreshIntent = Intent(context, StationDeparturesWidgetProvider::class.java)
                .setAction(ACTION_REFRESH)
            val refreshPendingIntent = PendingIntent.getBroadcast(
                context,
                appWidgetId,
                refreshIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_refresh, refreshPendingIntent)

            for ((index, ids) in rowIds.withIndex()) {
                val departure = departures.getOrNull(index)?.takeIf { index < rowLimit }
                views.setViewVisibility(ids.row, if (departure == null) View.GONE else View.VISIBLE)
                if (departure == null) continue
                views.setTextViewText(ids.time, departure.time)
                views.setTextViewText(ids.service, departure.service)
                views.setInt(ids.service, "setBackgroundResource", departure.serviceBackground)
                views.setTextColor(ids.service, departure.serviceTextColor)
                views.setTextViewText(ids.number, departure.number)
                views.setTextViewText(
                    ids.delay,
                    if (departure.delay > 0) "+${departure.delay}′" else ""
                )
                views.setViewVisibility(
                    ids.delay,
                    if (departure.delay > 0) View.VISIBLE else View.GONE
                )
                views.setTextViewText(ids.destination, departure.destination)
                views.setTextViewText(ids.platform, departure.platform)
            }
            val hasRows = departures.take(rowLimit).isNotEmpty()
            views.setViewVisibility(
                R.id.widget_empty_state,
                if (hasRows) View.GONE else View.VISIBLE
            )
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun selectedStation(prefs: android.content.SharedPreferences): Pair<String, String> {
            return when (prefs.getString("flutter.widgetStationMode", "nearest")) {
                "custom" -> Pair(
                    prefs.getString("flutter.widgetCustomStationCode", "22100") ?: "22100",
                    prefs.getString("flutter.widgetCustomStationName", "Ourense") ?: "Ourense",
                )
                "default" -> Pair(
                    prefs.getString("flutter.defaultStationCode", "22100") ?: "22100",
                    prefs.getString("flutter.defaultStationName", "Ourense") ?: "Ourense",
                )
                else -> Pair(
                    prefs.getString("flutter.widgetNearestStationCode", null)
                        ?: prefs.getString("flutter.defaultStationCode", "22100") ?: "22100",
                    prefs.getString("flutter.widgetNearestStationName", null)
                        ?: prefs.getString("flutter.defaultStationName", "Ourense") ?: "Ourense",
                )
            }
        }

        private fun parseDepartures(json: String, nowMinutes: Int): List<Departure> {
            return try {
                val items = JSONArray(json)
                buildList {
                    for (index in 0 until items.length()) {
                        val item = items.optJSONObject(index) ?: continue
                        val match = TIME_PATTERN.find(item.optString("scheduledTime")) ?: continue
                        val hour = match.groupValues[1].toIntOrNull() ?: continue
                        val minute = match.groupValues[2].toIntOrNull() ?: continue
                        if (hour !in 0..23 || minute !in 0..59) continue
                        val minutes = hour * 60 + minute
                        val offset = (minutes - nowMinutes + 1440) % 1440
                        val style = serviceStyle(
                            item.optString("operator", "RENFE"),
                            item.optString("trainType", ""),
                        )
                        val rawPlatform = item.optString("platform", "").trim()
                        val platform = if (
                            rawPlatform.isEmpty() || rawPlatform.lowercase(Locale.ROOT) in
                            setOf("0", "00", "-", "--", "—", "null", "por asignar")
                        ) "Vía —" else "Vía $rawPlatform"
                        add(
                            Departure(
                                time = "%02d:%02d".format(Locale.ROOT, hour, minute),
                                service = style.label,
                                serviceBackground = style.background,
                                serviceTextColor = style.textColor,
                                number = item.optString("trainNumber", ""),
                                delay = item.optInt("delayMinutes", 0).coerceAtLeast(0),
                                destination = item.optString("destination", "—"),
                                platform = platform,
                                minutesUntil = offset,
                            )
                        )
                    }
                }.sortedBy { it.minutesUntil }
            } catch (_: Exception) {
                emptyList()
            }
        }

        private fun serviceStyle(operator: String, trainType: String): ServiceStyle {
            val label = (trainType.ifBlank { operator }).uppercase(Locale.ROOT)
            return when {
                "CERCAN" in label -> ServiceStyle(
                    "CERCANÍAS", R.drawable.widget_badge_cercanias, Color.rgb(35, 10, 10)
                )
                "OUIGO" in label || "OUIGO" in operator.uppercase(Locale.ROOT) ->
                    ServiceStyle("OUIGO", R.drawable.widget_badge_ouigo, Color.rgb(39, 0, 26))
                "IRYO" in label || "IRYO" in operator.uppercase(Locale.ROOT) ->
                    ServiceStyle("IRYO", R.drawable.widget_badge_iryo)
                "AVLO" in label -> ServiceStyle(
                    "AVLO", R.drawable.widget_badge_avlo, Color.rgb(11, 19, 43)
                )
                "AVE" in label -> ServiceStyle("AVE", R.drawable.widget_badge_ave)
                "AVANT" in label -> ServiceStyle("AVANT", R.drawable.widget_badge_regional)
                "INTERCITY" in label || label == "IC" -> ServiceStyle("IC", R.drawable.widget_badge_regional)
                else -> ServiceStyle("REG", R.drawable.widget_badge_regional)
            }
        }

        private fun updatedLabel(value: String?): String {
            if (value.isNullOrBlank()) return "Actualización —"
            return try {
                val time = Instant.parse(value).atZone(ZoneId.systemDefault())
                    .format(DateTimeFormatter.ofPattern("HH:mm", Locale.ROOT))
                "Actualización $time"
            } catch (_: Exception) {
                "Actualización —"
            }
        }

        private val TIME_PATTERN = Regex("(\\d{1,2}):(\\d{2})")
    }
}
