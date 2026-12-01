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
        private const val READER_FLAGS = NfcAdapter.FLAG_READER_NFC_A or
            NfcAdapter.FLAG_READER_NFC_B or
            NfcAdapter.FLAG_READER_NFC_F or
            NfcAdapter.FLAG_READER_NFC_V or
            NfcAdapter.FLAG_READER_NFC_BARCODE
    }

    private var nfcChannel: MethodChannel? = null
    private var initialTagId: String? = null
    private var nfcAdapter: NfcAdapter? = null
    private var isReaderModeEnabled: Boolean = false
    private var isForegroundDispatchEnabled: Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        nfcAdapter = NfcAdapter.getDefaultAdapter(this)
        val coldTagId = extractTagId(intent)
        if (coldTagId != null) {
            initialTagId = coldTagId
            clearNfcIntent()
        }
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
        enableForegroundNfc()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        // Re-ensure foreground NFC is active once window focus settles
        // (guards against NFC cold-launch system dispatch transitions).
        if (hasFocus && !isReaderModeEnabled && !isForegroundDispatchEnabled) {
            enableForegroundNfc()
        }
    }

    override fun onPause() {
        disableForegroundNfc()
        super.onPause()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val tagId = extractTagId(intent)
        if (tagId != null) {
            clearNfcIntent()
            deliverTagToFlutter(tagId)
        }
    }

    private fun deliverTagToFlutter(tagId: String) {
        runOnUiThread {
            val channel = nfcChannel
            if (channel != null) {
                channel.invokeMethod("onTagScanned", tagId)
            } else {
                initialTagId = tagId
            }
        }
    }

    /**
     * Enables passive foreground NFC tag scanning.
     *
     * Prefers [NfcAdapter.enableReaderMode], which delivers tags directly to the
     * activity callback without PendingIntent / taskAffinity routing issues after
     * an NFC cold launch. Falls back to [NfcAdapter.enableForegroundDispatch] if
     * reader mode is unavailable on a given device.
     */
    private fun enableForegroundNfc() {
        val adapter = nfcAdapter ?: NfcAdapter.getDefaultAdapter(this)
        nfcAdapter = adapter
        if (adapter == null || !adapter.isEnabled) return

        val readerExtras = Bundle().apply {
            putInt(NfcAdapter.EXTRA_READER_PRESENCE_CHECK_DELAY, 250)
        }
        try {
            adapter.enableReaderMode(
                this,
                { tag: Tag? ->
                    val tagBytes = tag?.id
                    if (tagBytes != null && tagBytes.isNotEmpty()) {
                        deliverTagToFlutter(bytesToHex(tagBytes))
                    }
                },
                READER_FLAGS,
                readerExtras
            )
            isReaderModeEnabled = true
            return
        } catch (_: Exception) {
            isReaderModeEnabled = false
        }

        // Fallback to PendingIntent foreground dispatch.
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
            isForegroundDispatchEnabled = true
        } catch (_: Exception) {
            isForegroundDispatchEnabled = false
        }
    }

    private fun disableForegroundNfc() {
        val adapter = nfcAdapter ?: return
        if (isReaderModeEnabled) {
            try {
                adapter.disableReaderMode(this)
            } catch (_: Exception) {
                // Safely ignore on unsupported devices.
            }
            isReaderModeEnabled = false
        }
        if (isForegroundDispatchEnabled) {
            try {
                adapter.disableForegroundDispatch(this)
            } catch (_: Exception) {
                // Safely ignore on unsupported devices.
            }
            isForegroundDispatchEnabled = false
        }
    }

    /** Clears the consumed NFC action from the Activity's current Intent. */
    private fun clearNfcIntent() {
        setIntent(Intent(Intent.ACTION_MAIN))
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
