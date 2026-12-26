package com.sanjaya.monivo

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.provider.Telephony

class TransactionListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val store = AlertStore(applicationContext)
        if (!store.isEnabled()) return
        val source = sbn.packageName
        val sms = Telephony.Sms.getDefaultSmsPackage(this)
        if (source != sms && source != "com.f1soft.esewa" && source != "com.khalti") return
        val extras = sbn.notification.extras
        val sender = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: return
        if (source == sms && !AlertParser.isAllowedSender(sender, store.channels())) return
        val text = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: return
        val parsed = AlertParser.parse(source, sender, text, sbn.postTime) ?: return
        if (store.enqueue(parsed)) MainActivity.notifyPending()
    }
}
