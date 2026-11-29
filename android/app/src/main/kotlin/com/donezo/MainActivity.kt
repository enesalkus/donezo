package com.donezo

import android.app.PendingIntent
import android.content.Intent
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val NFC_CHANNEL = "com.donezo/nfc"
    }

    private var nfcChannel: MethodChannel? = null
    private var initialTagId: String? = null
    private var nfcAdapter: NfcAdapter? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        nfcAdapter = NfcAdapter.getDefaultAdapter(this)
        initialTagId = extractTagId(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nfcChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NFC_CHANNEL)
        nfcChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> {
                    val adapter = nfcAdapter ?: NfcAdapter.getDefaultAdapter(this)
                    nfcAdapter = adapter
                    result.success(adapter != null && adapter.isEnabled)
                }
                "getInitialTagId" -> {
                    val tagId = initialTagId
                    initialTagId = null
                    result.success(tagId)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        enableForegroundNfcDispatch()
    }

    override fun onPause() {
        disableForegroundNfcDispatch()
        super.onPause()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val tagId = extractTagId(intent)
        if (tagId != null) {
            if (nfcChannel != null) {
                nfcChannel?.invokeMethod("onTagScanned", tagId)
            } else {
                initialTagId = tagId
            }
        }
    }

    private fun enableForegroundNfcDispatch() {
        val adapter = nfcAdapter ?: return
        if (!adapter.isEnabled) return

        val dispatchIntent = Intent(this, javaClass).apply {
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = PendingIntent.getActivity(this, 0, dispatchIntent, flags)
        try {
            adapter.enableForegroundDispatch(this, pendingIntent, null, null)
        } catch (_: Exception) {
            // Safely ignore if NFC hardware is unavailable or restricted.
        }
    }

    private fun disableForegroundNfcDispatch() {
        val adapter = nfcAdapter ?: return
        try {
            adapter.disableForegroundDispatch(this)
        } catch (_: Exception) {
            // Safely ignore on unsupported devices.
        }
    }

    private fun extractTagId(intent: Intent?): String? {
        if (intent == null) return null
        val action = intent.action
        val isNfcIntent = action == NfcAdapter.ACTION_NDEF_DISCOVERED ||
            action == NfcAdapter.ACTION_TECH_DISCOVERED ||
            action == NfcAdapter.ACTION_TAG_DISCOVERED
        if (!isNfcIntent) return null

        val extraId = intent.getByteArrayExtra(NfcAdapter.EXTRA_ID)
        if (extraId != null && extraId.isNotEmpty()) {
            return bytesToHex(extraId)
        }

        val tag: Tag? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(NfcAdapter.EXTRA_TAG, Tag::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(NfcAdapter.EXTRA_TAG)
        }
        val tagBytes = tag?.id
        return if (tagBytes != null && tagBytes.isNotEmpty()) {
            bytesToHex(tagBytes)
        } else {
            null
        }
    }

    private fun bytesToHex(bytes: ByteArray): String {
        val sb = StringBuilder(bytes.size * 2)
        for (byte in bytes) {
            sb.append(String.format("%02X", byte))
        }
        return sb.toString()
    }
}
