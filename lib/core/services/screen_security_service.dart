import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ScreenSecurityService {
  static const _channel = MethodChannel('com.sheekar/screen_security');
  static const _eventChannel = EventChannel('com.sheekar/screen_capture');

  static Stream<bool> get captureStream {
    if (kIsWeb) return const Stream.empty();
    return _eventChannel
        .receiveBroadcastStream()
        .map((event) => event as bool);
  }

  static Future<void> enableSecure() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('enableSecure'); } catch (e) {}
  }

  static Future<void> disableSecure() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('disableSecure'); } catch (e) {}
  }

  static Future<bool> isCapturing() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('isCapturing') ?? false;
    } catch (e) { return false; }
  }
}
