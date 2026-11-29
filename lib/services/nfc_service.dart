import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Abstracted service managing passive physical NFC tag detection natively via
/// Android's `NfcAdapter` over the `"com.donezo/nfc"` [MethodChannel].
///
/// All hardware calls are strictly guarded so emulators, desktop platforms,
/// devices without NFC, and Flutter unit/widget tests never crash or hang.
class NfcService {
  NfcService._internal();

  static final NfcService instance = NfcService._internal();

  /// Protected constructor allowing test fakes/subclasses without touching hardware.
  NfcService.forTesting();

  static const String channelName = 'com.donezo/nfc';
  static const MethodChannel _channel = MethodChannel(channelName);

  final StreamController<String> _tagController =
      StreamController<String>.broadcast();

  bool _isListening = false;
  String? _lastEmittedTagId;
  DateTime? _lastEmittedAt;

  /// Broadcast stream of normalized uppercase hex NFC tag UIDs.
  Stream<String> get tagStream => _tagController.stream;

  bool get _isFlutterTestEnvironment =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  /// Normalizes a raw tag UID string into trimmed uppercase hex.
  static String normalizeTagId(String raw) => raw.trim().toUpperCase();

  /// Safely checks whether NFC hardware is present and enabled on this device
  /// via the `"com.donezo/nfc"` MethodChannel (`isAvailable`).
  Future<bool> isAvailable() async {
    if (_isFlutterTestEnvironment || !_isAndroid) {
      return false;
    }
    try {
      final available = await _channel.invokeMethod<bool>('isAvailable');
      return available ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Fetches and clears any NFC tag UID that cold-launched the Android activity.
  Future<String?> getInitialTagId() async {
    if (_isFlutterTestEnvironment || !_isAndroid) {
      return null;
    }
    try {
      final raw = await _channel.invokeMethod<String>('getInitialTagId');
      if (raw == null || raw.trim().isEmpty) return null;
      return normalizeTagId(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Starts passive foreground NFC listening over the `"com.donezo/nfc"`
  /// MethodChannel to receive live tag UIDs dispatched by `MainActivity.kt`.
  Future<void> startPassiveListening() async {
    if (_isListening || _isFlutterTestEnvironment || !_isAndroid) {
      return;
    }
    _isListening = true;

    try {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onTagScanned') {
          final arg = call.arguments;
          if (arg is String && arg.trim().isNotEmpty) {
            emitTagForTesting(arg);
          }
        }
      });
    } on MissingPluginException {
      // Safely ignore on platforms without the NFC channel.
    } on PlatformException {
      // Safely ignore platform channel errors.
    } catch (_) {
      // Safely ignore if MethodChannel binding is unavailable.
    }
  }

  /// Waits for a single scanned NFC tag UID (used during the "Link NFC Tag" flow).
  /// Returns `null` if [timeout] expires or NFC is unavailable.
  Future<String?> scanSingleTag({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    await startPassiveListening();
    try {
      return await tagStream.first.timeout(timeout);
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Emits a normalized tag UID into [tagStream], deduplicating rapid repeats
  /// within 1 second from holding a tag steady against the reader.
  void emitTagForTesting(String rawTagId) {
    final normalized = normalizeTagId(rawTagId);
    if (normalized.isEmpty || _tagController.isClosed) return;

    final now = DateTime.now();
    if (_lastEmittedTagId == normalized &&
        _lastEmittedAt != null &&
        now.difference(_lastEmittedAt!).inMilliseconds < 1000) {
      return;
    }
    _lastEmittedTagId = normalized;
    _lastEmittedAt = now;
    _tagController.add(normalized);
  }
}
