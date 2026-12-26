package com.sanjaya.monivo

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

// Private app storage contains structured transactions and IDs, never notification text.
internal class AlertStore(context: Context) {
    companion object { private val lock = Any() }
    private val preferences = context.getSharedPreferences("money_alerts", Context.MODE_PRIVATE)

    fun isEnabled(): Boolean = preferences.getBoolean("enabled", false)
    fun setEnabled(enabled: Boolean) = synchronized(lock) {
        val editor = preferences.edit().putBoolean("enabled", enabled)
        if (!enabled) editor.remove("pending")
        editor.commit()
    }

    fun channels(): Set<String> = preferences.getStringSet("channels", emptySet())
        ?.mapNotNull(AlertParser::normalizedSender)?.toSet() ?: emptySet()
    fun addChannel(value: String): Boolean = synchronized(lock) {
        val sender = AlertParser.normalizedSender(value) ?: return@synchronized false
        preferences.edit().putStringSet("channels", channels() + sender).commit()
    }
    fun removeChannel(value: String) = synchronized(lock) {
        val sender = AlertParser.normalizedSender(value) ?: return@synchronized
        preferences.edit().putStringSet("channels", channels() - sender).commit()
    }

    fun enqueue(alert: ParsedAlert): Boolean = synchronized(lock) {
        if (!isEnabled()) return@synchronized false
        val queue = JSONArray(preferences.getString("pending", "[]"))
        val seen = preferences.getStringSet("seen", emptySet()) ?: emptySet()
        if (alert.id in seen || (0 until queue.length()).any { queue.getJSONObject(it).getString("id") == alert.id }) return@synchronized false
        if (queue.length() >= 500) return@synchronized false
        queue.put(JSONObject().put("id", alert.id).put("amount", alert.amount)
            .put("isExpense", alert.isExpense).put("account", alert.account).put("date", alert.date)
            .put("category", alert.category).put("remark", alert.remark)
            .put("sourcePackage", alert.sourcePackage))
        preferences.edit().putString("pending", queue.toString()).commit()
    }

    fun pending(): List<Map<String, Any>> = synchronized(lock) {
        val queue = JSONArray(preferences.getString("pending", "[]"))
        (0 until queue.length()).map { index ->
            val item = queue.getJSONObject(index)
            mapOf("id" to item.getString("id"), "amount" to item.getDouble("amount"),
                "isExpense" to item.getBoolean("isExpense"), "account" to item.getString("account"),
                "date" to item.getLong("date"),
                "category" to item.optString("category", if (item.getBoolean("isExpense")) "Other" else "Other Income"),
                "remark" to item.optString("remark", "Auto: Transaction via ${item.getString("account")}"),
                "sourcePackage" to item.optString("sourcePackage", ""))
        }
    }

    fun acknowledge(id: String) = synchronized(lock) {
        val queue = JSONArray(preferences.getString("pending", "[]"))
        val remaining = JSONArray()
        for (index in 0 until queue.length()) {
            val item = queue.getJSONObject(index)
            if (item.getString("id") != id) remaining.put(item)
        }
        val seen = (preferences.getStringSet("seen", emptySet()) ?: emptySet()).toMutableSet()
        seen.add(id)
        // Stored transaction IDs are the durable duplicate guard; this native cache is bounded.
        if (seen.size > 1000) seen.clear()
        seen.add(id)
        preferences.edit().putString("pending", remaining.toString()).putStringSet("seen", seen).commit()
    }
}
