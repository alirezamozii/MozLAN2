package com.example.mozlan_ui

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Log

class MozlanVpnService : VpnService() {

    private var vpnInterface: ParcelFileDescriptor? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null) return START_NOT_STICKY

        val action = intent.action
        if (action == "START_VPN") {
            val ip = intent.getStringExtra("ip") ?: "10.88.0.2"
            startVpn(ip)
        } else if (action == "STOP_VPN") {
            stopVpn()
        }
        return START_STICKY
    }

    private fun startVpn(ip: String) {
        if (vpnInterface != null) {
            // VPN already running
            Log.i("MozLAN", "VPN already running")
            notifyVpnReady(vpnInterface!!.fd)
            return
        }

        try {
            Log.i("MozLAN", "Starting VPN with IP: $ip")
            val builder = Builder()
            builder.addAddress(ip, 24)
            // Route all 10.88.0.0/24 traffic through VPN
            builder.addRoute("10.88.0.0", 24)
            builder.setMtu(1280) // WireGuard default MTU
            builder.setSession("MozLAN")

            vpnInterface = builder.establish()

            if (vpnInterface != null) {
                val fd = vpnInterface!!.fd
                Log.i("MozLAN", "VPN Established. FD: $fd")
                notifyVpnReady(fd)
            } else {
                Log.e("MozLAN", "Failed to establish VPN (null interface)")
            }
        } catch (e: Exception) {
            Log.e("MozLAN", "Error starting VPN", e)
        }
    }

    private fun notifyVpnReady(fd: Int) {
        val intent = Intent("com.example.mozlan_ui.VPN_READY")
        intent.setPackage(packageName)
        intent.putExtra("fd", fd)
        sendBroadcast(intent)
    }

    private fun stopVpn() {
        try {
            vpnInterface?.close()
            vpnInterface = null
            stopSelf()
            Log.i("MozLAN", "VPN Stopped")
        } catch (e: Exception) {
            Log.e("MozLAN", "Error stopping VPN", e)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        stopVpn()
    }
}
