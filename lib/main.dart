import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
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
  await notification.init();

  final deepLink = DeepLinkService();
  // Cold-start: capture the link the system fired the activity with so we can
  // route to /home or /settings on first frame instead of /onboarding.
  final pendingDeepLink = await deepLink.init();

  final settings = storage.loadSettings();
  if (settings.isOnboardingComplete && settings.backgroundSyncEnabled) {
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

    // Notification tap → re-route to /home
    NotificationService.onNotificationTap = (payload) {
      _router.go('/home');
    };

    // Warm-start deep links from MainActivity
    _deepLinkSub = widget.deepLink.stream.listen((host) {
      final path = _resolveDeepLinkPath(host);
      if (path != null) _router.go(path);
      if (host == 'sync') {
        // Trigger immediate sync when invoked via tile/shortcut
        ref.read(syncProvider.notifier).run();
      }
    });

    // If the cold-start link was 'sync', kick off after first frame so
    // the home screen has time to mount and the sync status bar shows it.
    if (widget.initialDeepLink == 'sync') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(syncProvider.notifier).run();
      });
    }
  }

  /// Map a deep-link host to a router path. Only honour deep links once
  /// onboarding is complete — otherwise the user lands in a half-set-up state.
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
    widget.deepLink.dispose();
    NotificationService.onNotificationTap = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final light = lightDynamic != null
            ? AppTheme.fromScheme(lightDynamic.harmonized())
            : AppTheme.light();
        final dark = darkDynamic != null
            ? AppTheme.fromScheme(darkDynamic.harmonized())
            : AppTheme.dark();

        return MaterialApp.router(
          title: 'APSync',
          theme: light,
          darkTheme: dark,
          themeMode: ThemeMode.system,
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
