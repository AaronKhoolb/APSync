import 'dart:async';

import 'package:flutter/services.dart';

/// Bridges Android Intent deep links (e.g. `apsync://sync`) into Dart.
///
/// MainActivity captures the intent's `data.host` and either:
///   - returns it on `consumePendingDeepLink` (cold-start case)
///   - pushes it via `deepLink` method call (warm-start case)
class DeepLinkService {
  static const _channel = MethodChannel('com.khoolb.apsync/intent');

  final _controller = StreamController<String>.broadcast();

  /// Emits each deep-link host received after [init] is called.
  Stream<String> get stream => _controller.stream;

  /// Returns the pending cold-start link (if any), then starts listening
  /// for warm-start links.
  Future<String?> init() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'deepLink') {
        final link = call.arguments;
        if (link is String) _controller.add(link);
      }
    });
    final pending = await _channel.invokeMethod<String?>(
      'consumePendingDeepLink',
    );
    return pending;
  }

  void dispose() => _controller.close();
}
