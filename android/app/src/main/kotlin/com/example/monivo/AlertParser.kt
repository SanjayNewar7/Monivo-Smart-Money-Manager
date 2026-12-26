package com.sanjaya.monivo

import java.security.MessageDigest
import java.util.Locale

// This parser never persists or logs the incoming notification text.
internal object AlertParser {
    private val secrets = Regex("(?i)\\b(otp|one[- ]time|verification|verify|password|passcode|pin|security code|login code|auth(?:entication)? code|cvv|m?pin)\\b")
    private val money = Regex("(?i)(?:\\b(?:NPR|NRs|Rs)\\.?\\s*|रू\\.?\\s*)([0-9][0-9,]*(?:\\.[0-9]{1,2})?)")
    private val debit = Regex("(?i)\\b(debit(?:ed)?|withdrawn?|spent|paid|payment|sent|purchase(?:d)?|transferred to)\\b")
    private val credit = Regex("(?i)\\b(credit(?:ed)?|received|deposited|refund(?:ed)?|cashback|transferred from)\\b")
    private val balance = Regex("(?i)\\b(available|remaining|current|closing|opening)\\s+balance\\b")
    private val builtIn = setOf("NABIL", "NBL", "NICA", "PRABHU", "GLOBALIME", "KUMARI", "SANIMA", "EVEREST", "SIDDHARTHA", "NMB", "RBB", "LAXMISUNRISE", "HIMALAYAN", "CITIZENS")
    private val senderPattern = Regex("[A-Z][A-Z0-9_-]{2,15}")

    private fun has(text: String, words: String) = Regex("(?i)\\b(?:$words)\\b").containsMatchIn(text)

    private fun category(text: String, isExpense: Boolean): Pair<String, String> {
        if (!isExpense) return when {
            has(text, "refund|reversal|reversed") -> "Refund" to "Refund received"
            has(text, "salary|payroll|wages") -> "Salary" to "Salary received"
            has(text, "bonus") -> "Bonus" to "Bonus received"
            has(text, "interest|dividend|investment") -> "Investment" to "Investment income received"
            has(text, "rent|rental") -> "Rental Income" to "Rent received"
            has(text, "cashback") -> "Other Income" to "Cashback received"
            else -> "Other Income" to "Money received"
        }
        return when {
            has(text, "grocery|groceries|supermarket|mart") -> "Groceries" to "Grocery payment"
            has(text, "restaurant|cafe|coffee|food|dining") -> "Food & Dining" to "Food payment"
            has(text, "fuel|petrol|diesel|taxi|ride|bus|transport") -> "Transportation" to "Transport payment"
            has(text, "electricity|internet|water bill|utility|utilities|recharge|top.?up") -> "Bills & Utilities" to "Bill payment"
            has(text, "hospital|clinic|pharmacy|medical|medicine") -> "Healthcare" to "Healthcare payment"
            has(text, "school|college|tuition|course|education") -> "Education" to "Education payment"
            has(text, "insurance|premium") -> "Insurance" to "Insurance payment"
            has(text, "subscription|membership") -> "Subscriptions" to "Subscription payment"
            has(text, "flight|hotel|travel") -> "Travel" to "Travel payment"
            has(text, "shopping|store|retail") -> "Shopping" to "Shopping payment"
            has(text, "donation|charity") -> "Gifts & Donations" to "Donation payment"
            else -> "Other" to "Money paid"
        }
    }

    fun normalizedSender(title: String): String? {
        val sender = title.trim().uppercase(Locale.ROOT)
        return sender.takeIf { senderPattern.matches(it) && it.any(Char::isLetter) }
    }

    fun isAllowedSender(title: String, custom: Set<String>): Boolean {
        val sender = normalizedSender(title) ?: return false
        return sender in builtIn || custom.any { normalizedSender(it) == sender }
    }

    fun parse(packageName: String, sender: String, text: String, timestamp: Long): ParsedAlert? {
        if (secrets.containsMatchIn(text) || secrets.containsMatchIn(sender)) return null
        val direction = when {
            debit.containsMatchIn(text) && !credit.containsMatchIn(text) -> true
            credit.containsMatchIn(text) && !debit.containsMatchIn(text) -> false
            else -> return null
        }
        // A balance-only alert is never a transaction. Prefer amounts before balance text.
        val transactionPart = balance.find(text)?.let { text.substring(0, it.range.first) } ?: text
        val amount = money.find(transactionPart)?.groupValues?.get(1)?.replace(",", "")?.toDoubleOrNull()
            ?: return null
        if (!amount.isFinite() || amount <= 0 || amount > 1000000000000.0) return null
        val account = when (packageName) {
            "com.f1soft.esewa" -> "eSewa"
            "com.khalti" -> "Khalti"
            else -> normalizedSender(sender) ?: return null
        }
        val (category, remark) = category(transactionPart, direction)
        val bucket = timestamp / 300000L
        val digest = MessageDigest.getInstance("SHA-256")
            .digest("$packageName|$account|$direction|$amount|${text.trim().lowercase(Locale.ROOT)}|$bucket".toByteArray())
            .joinToString("") { "%02x".format(it) }
        return ParsedAlert("auto_$digest", amount, direction, account, timestamp, category, "Auto: $remark via $account", packageName)
    }
}

internal data class ParsedAlert(
    val id: String, val amount: Double, val isExpense: Boolean,
    val account: String, val date: Long, val category: String, val remark: String,
    val sourcePackage: String,
)
