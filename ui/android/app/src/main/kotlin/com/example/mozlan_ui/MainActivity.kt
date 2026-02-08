package com.example.mozlan_ui

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.mozlan_ui/vpn"
    private val VPN_REQUEST_CODE = 0x0F

    private var pendingResult: MethodChannel.Result? = null
    private var pendingIp: String? = null

    private val vpnReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == "com.example.mozlan_ui.VPN_READY") {
                val fd = intent.getIntExtra("fd", -1)
                if (fd != -1) {
                    pendingResult?.success(fd)
                } else {
                    pendingResult?.error("VPN_ERROR", "Failed to get FD", null)
                }
                pendingResult = null
                pendingIp = null
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val filter = IntentFilter("com.example.mozlan_ui.VPN_READY")
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(vpnReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(vpnReceiver, filter)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        unregisterReceiver(vpnReceiver)
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startVPN") {
                val ip = call.argument<String>("ip")
                if (ip != null) {
                    startVpn(ip, result)
                } else {
                    result.error("INVALID_ARGUMENT", "IP address is required", null)
                }
            } else if (call.method == "stopVPN") {
                val intent = Intent(this, MozlanVpnService::class.java)
                intent.action = "STOP_VPN"
                startService(intent)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun startVpn(ip: String, result: MethodChannel.Result) {
        val intent = VpnService.prepare(this)
        if (intent != null) {
            pendingResult = result
            pendingIp = ip
            startActivityForResult(intent, VPN_REQUEST_CODE)
        } else {
            startServiceWithIp(ip, result)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == VPN_REQUEST_CODE) {
            if (resultCode == RESULT_OK) {
                if (pendingIp != null && pendingResult != null) {
                    startServiceWithIp(pendingIp!!, pendingResult!!)
                }
            } else {
                pendingResult?.error("PERMISSION_DENIED", "VPN permission denied", null)
                pendingResult = null
                pendingIp = null
            }
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun startServiceWithIp(ip: String, result: MethodChannel.Result) {
        pendingResult = result
        val intent = Intent(this, MozlanVpnService::class.java)
        intent.action = "START_VPN"
        intent.putExtra("ip", ip)
        startService(intent)
    }
}
