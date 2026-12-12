package com.v2core.client

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor

class V2CoreVpnService : VpnService() {
    private var tunInterface: ParcelFileDescriptor? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val disallowedApps = intent?.getStringArrayListExtra("disallowedApps") ?: arrayListOf()
        val builder = Builder()
            .setSession("V2Core VPN")
            .setMtu(9000)
            .addAddress("172.19.0.1", 30)
            .addRoute("0.0.0.0", 0)
            .addDnsServer("172.19.0.2")

        builder.addDisallowedApplication(packageName)
        for (pkg in disallowedApps) {
            try {
                builder.addDisallowedApplication(pkg)
            } catch (_: Exception) {}
        }

        tunInterface = builder.establish()
        // Pass tunInterface!!.fd to libbox (sing-box gomobile) here
        return START_STICKY
    }

    override fun onDestroy() {
        tunInterface?.close()
        tunInterface = null
        super.onDestroy()
    }
}
