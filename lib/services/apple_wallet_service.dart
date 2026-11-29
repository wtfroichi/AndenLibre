import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppleWalletService {
  static const MethodChannel _channel =
      MethodChannel('com.rprieto.andenlibre/wallet');

  static Future<void> presentPass(Uint8List bytes) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError('Apple Wallet is available on iOS only.');
    }
    await _channel.invokeMethod<void>('presentPkpass', bytes);
  }
}
