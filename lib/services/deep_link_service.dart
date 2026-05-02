import 'dart:async';

import 'package:flutter/services.dart';

class DeepLinkService {
  static const _channel = MethodChannel('com.khoolb.apsync/intent');

  final _controller = StreamController<String>.broadcast();

  Stream<String> get stream => _controller.stream;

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
