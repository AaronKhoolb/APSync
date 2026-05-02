import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'background_worker.dart';
import 'providers/providers.dart';
import 'router.dart';
import 'services/deep_link_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();

  final storage = StorageService();
  await storage.init();

  final notification = NotificationService();
  if (!kIsWeb) {
    await notification.init();
  }

  final deepLink = DeepLinkService();
  final pendingDeepLink = kIsWeb ? null : await deepLink.init();

  final settings = storage.loadSettings();
  if (!kIsWeb &&
      settings.isOnboardingComplete &&
      settings.backgroundSyncEnabled) {
    await registerBackgroundSync();
  }

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
      ],
      child: APSyncApp(
        storage: storage,
        deepLink: deepLink,
        initialDeepLink: pendingDeepLink,
      ),
    ),
  );
}

class APSyncApp extends ConsumerStatefulWidget {
  const APSyncApp({
    super.key,
    required this.storage,
    required this.deepLink,
    this.initialDeepLink,
  });

  final StorageService storage;
  final DeepLinkService deepLink;
  final String? initialDeepLink;

  @override
  ConsumerState<APSyncApp> createState() => _APSyncAppState();
}

class _APSyncAppState extends ConsumerState<APSyncApp> {
  late final GoRouter _router;
  StreamSubscription<String>? _deepLinkSub;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(
      widget.storage,
      initialDeepLinkPath: _resolveDeepLinkPath(widget.initialDeepLink),
    );

    // Go to home on notification tap.
    NotificationService.onNotificationTap = (payload) {
      _router.go('/home');
    };

    if (!kIsWeb) {
      // Handle deep links while app is running.
      _deepLinkSub = widget.deepLink.stream.listen((host) {
        final path = _resolveDeepLinkPath(host);
        if (path != null) _router.go(path);
        if (host == 'sync') {
          // Sync immediately if from tile or shortcut.
          ref.read(syncProvider.notifier).run();
        }
      });

      // Delay sync if from cold-start to let UI mount.
      if (widget.initialDeepLink == 'sync') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(syncProvider.notifier).run();
        });
      }
    }
  }

  /// Deep link router. Only active after onboarding.
  String? _resolveDeepLinkPath(String? host) {
    if (host == null) return null;
    if (!widget.storage.isOnboardingDone) return null;
    return switch (host) {
      'sync' || 'home' => '/home',
      'settings' => '/settings',
      _ => null,
    };
  }

  @override
  void dispose() {
    _deepLinkSub?.cancel();
    if (!kIsWeb) {
      widget.deepLink.dispose();
    }
    NotificationService.onNotificationTap = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget buildApp(ThemeData light, ThemeData dark) {
      return MaterialApp.router(
        title: 'APSync',
        theme: light,
        darkTheme: dark,
        themeMode: ThemeMode.system,
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final densityFactor = mq.devicePixelRatio >= 3.0 ? 0.9 : 1.0;
          final rawScale = mq.textScaler.scale(1.0) * densityFactor;
          final clampedScaler = TextScaler.linear(rawScale.clamp(0.75, 1.15));
          return MediaQuery(
            data: mq.copyWith(textScaler: clampedScaler),
            child: child!,
          );
        },
      );
    }

    if (kIsWeb) {
      return buildApp(AppTheme.light(), AppTheme.dark());
    }

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final light = lightDynamic != null
            ? AppTheme.fromScheme(lightDynamic.harmonized())
            : AppTheme.light();
        final dark = darkDynamic != null
            ? AppTheme.fromScheme(darkDynamic.harmonized())
            : AppTheme.dark();
        return buildApp(light, dark);
      },
    );
  }
}
