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

  String? _lastNativeTagId;
  DateTime? _lastNativeTagAt;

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

  /// Registers the `"com.donezo/nfc"` MethodCallHandler to receive live tag UIDs
  /// pushed by `MainActivity.kt` (`onTagScanned`).
  ///
  /// Always re-attaches the handler cleanly so foreground scans continue working
  /// regardless of cold-launch intents or widget rebuilds.
  Future<void> startPassiveListening() async {
    if (_isFlutterTestEnvironment || !_isAndroid) {
      return;
    }

    try {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onTagScanned') {
          final arg = call.arguments;
          if (arg is String && arg.trim().isNotEmpty) {
            _emitNativeTag(arg);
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

  /// Emits a native hardware tag scan with a brief 350ms anti-bounce guard so
  /// holding a tag against the reader does not double-fire, while lifting and
  /// re-tapping the same tag after unchecking always triggers immediately.
  void _emitNativeTag(String rawTagId) {
    final normalized = normalizeTagId(rawTagId);
    if (normalized.isEmpty || _tagController.isClosed) return;

    final now = DateTime.now();
    if (_lastNativeTagId == normalized &&
        _lastNativeTagAt != null &&
        now.difference(_lastNativeTagAt!).inMilliseconds < 350) {
      return;
    }
    _lastNativeTagId = normalized;
    _lastNativeTagAt = now;
    _tagController.add(normalized);
  }

  /// Directly emits a normalized tag UID into [tagStream] for deterministic tests.
  void emitTagForTesting(String rawTagId) {
    final normalized = normalizeTagId(rawTagId);
    if (normalized.isEmpty || _tagController.isClosed) return;
    _tagController.add(normalized);
  }
}
