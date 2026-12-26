package com.sanjaya.monivo

import org.junit.Assert.*
import org.junit.Test

class AlertParserTest {
    private val time = 1766380000000L

    @Test fun discardsSecrets() {
        val alerts = listOf(
            "Your OTP is 123456. NPR 500 debited from account",
            "PIN 1234 for Rs 50 payment",
            "Password reset code. NPR 100 credited",
            "Your login code is 998811. Rs 200 received",
        )
        for (alert in alerts) assertNull(AlertParser.parse("com.f1soft.esewa", "eSewa", alert, time))
    }

    @Test fun parsesDirectionAndAmount() {
        val debit = AlertParser.parse("sms", "NABIL", "Your account debited by NPR 1,250.50. Available balance NPR 5,000", time)
        assertNotNull(debit)
        assertEquals(1250.50, debit!!.amount, 0.001)
        assertTrue(debit.isExpense)
        assertEquals("NABIL", debit.account)
        assertEquals("Other", debit.category)
        assertEquals("Auto: Money paid via NABIL", debit.remark)
        val credit = AlertParser.parse("com.khalti", "Khalti", "Rs. 850 received in your wallet", time)
        assertNotNull(credit)
        assertFalse(credit!!.isExpense)
        assertEquals("Khalti", credit.account)
        assertEquals("Other Income", credit.category)
    }

    @Test fun classifiesWithoutPersistingMessageText() {
        val grocery = AlertParser.parse("sms", "NABIL", "NPR 400 paid at supermarket", time)!!
        assertEquals("Groceries", grocery.category)
        assertEquals("Auto: Grocery payment via NABIL", grocery.remark)
        assertFalse(grocery.remark.contains("supermarket"))
        val salary = AlertParser.parse("sms", "NABIL", "Salary NPR 50000 credited", time)!!
        assertEquals("Salary", salary.category)
        assertEquals("Auto: Salary received via NABIL", salary.remark)
    }

    @Test fun rejectsAmbiguousAndBalanceOnlyAlerts() {
        assertNull(AlertParser.parse("sms", "NABIL", "Available balance NPR 5000", time))
        assertNull(AlertParser.parse("sms", "NABIL", "NPR 20 sent and received", time))
        assertNull(AlertParser.parse("sms", "NABIL", "Payment succeeded", time))
    }

    @Test fun senderNamesAndIds() {
        assertTrue(AlertParser.isAllowedSender("NABIL", emptySet()))
        assertFalse(AlertParser.isAllowedSender("Person Name", emptySet()))
        assertFalse(AlertParser.isAllowedSender("9801234567", emptySet()))
        assertTrue(AlertParser.isAllowedSender("BANK-XY", setOf("BANK-XY")))
        assertTrue(AlertParser.isAllowedSender("nabil", emptySet()))
        assertTrue(AlertParser.isAllowedSender("MyBank", setOf("mybank")))
        assertTrue(AlertParser.isAllowedSender("ssf_alert", setOf("SSF_ALERT")))
        val first = AlertParser.parse("sms", "NABIL", "Rs 100 debited", time)!!
        val duplicate = AlertParser.parse("sms", "NABIL", "Rs 100 debited", time + 1000)!!
        assertEquals(first.id, duplicate.id)
        assertFalse(first.id.contains("debited"))
    }
}
