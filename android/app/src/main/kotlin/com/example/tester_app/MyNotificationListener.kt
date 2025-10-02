package com.example.tester_app

import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import io.flutter.plugin.common.MethodChannel

class MyNotificationListener : NotificationListenerService() {
    
    companion object {
        private const val TAG = "MyNotificationListener"
        private var methodChannel: MethodChannel? = null
        
        fun setMethodChannel(channel: MethodChannel) {
            methodChannel = channel
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        try {
            val packageName = sbn.packageName
            val notification = sbn.notification
            val extras = notification.extras
            
            val title = extras.getString("android.title") ?: ""
            val text = extras.getCharSequence("android.text")?.toString() ?: ""
            val bigText = extras.getCharSequence("android.bigText")?.toString() ?: ""
            val subText = extras.getString("android.subText") ?: ""
            
            // Use bigText if available, otherwise use regular text
            val finalText = if (bigText.isNotEmpty()) bigText else text
            
            Log.d(TAG, "Notification from $packageName: $title - $finalText")
            
            // Filter for SMS and banking apps (you can customize this list)
            val relevantPackages = setOf(
                "com.google.android.apps.messaging", // Google Messages
                "com.samsung.android.messaging",      // Samsung Messages
                "com.android.mms",                    // Default SMS
                "com.android.mms.service",            // SMS Service
                // Add banking apps as needed
                "com.phonepe.app",                    // PhonePe
                "com.paytm",                          // Paytm
                "net.one97.paytm",                    // Paytm
                "com.google.android.apps.nbu.paisa.user", // Google Pay
                "in.org.npci.upiapp",                 // BHIM
                "com.csam.icici.bank.imobile",        // ICICI iMobile
                "com.axis.mobile",                    // Axis Mobile
                "com.sbi.lotza02",                    // SBI YONO
                // Add more as needed
            )
            
            if (relevantPackages.contains(packageName) || 
                title.contains("credited", ignoreCase = true) ||
                title.contains("debited", ignoreCase = true) ||
                finalText.contains("credited", ignoreCase = true) ||
                finalText.contains("debited", ignoreCase = true) ||
                finalText.contains("received", ignoreCase = true) ||
                finalText.contains("sent", ignoreCase = true) ||
                finalText.contains("₹", ignoreCase = true) ||
                finalText.contains("INR", ignoreCase = true) ||
                finalText.contains("Rs", ignoreCase = true)) {
                
                // Send to Flutter via MethodChannel
                Handler(Looper.getMainLooper()).post {
                    methodChannel?.invokeMethod("onNotification", mapOf(
                        "packageName" to packageName,
                        "title" to title,
                        "text" to finalText,
                        "subText" to subText,
                        "timestamp" to System.currentTimeMillis()
                    ))
                }
            }
            
        } catch (e: Exception) {
            Log.e(TAG, "Error processing notification", e)
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        // Handle notification removal if needed
        Log.d(TAG, "Notification removed from ${sbn.packageName}")
    }
}