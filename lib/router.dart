import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'models/timetable_entry.dart';
import 'screens/home/home_screen.dart';
import 'screens/home/class_detail_screen.dart';
import 'screens/onboarding/calendar_selection_screen.dart';
import 'screens/onboarding/grouping_selection_screen.dart';
import 'screens/onboarding/intake_selection_screen.dart';
import 'screens/onboarding/permissions_screen.dart';
import 'screens/onboarding/reminder_selection_screen.dart';
import 'screens/onboarding/welcome_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'services/storage_service.dart';

GoRouter buildRouter(StorageService storage, {String? initialDeepLinkPath}) {
  final firstRunPath = kIsWeb ? '/onboarding/intake' : '/onboarding/welcome';
  final start = initialDeepLinkPath ??
      (storage.isOnboardingDone ? '/home' : firstRunPath);
  return GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(
        path: '/onboarding/welcome',
        builder: (context, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/onboarding/permissions',
        builder: (context, _) => const PermissionsScreen(),
      ),
      GoRoute(
        path: '/onboarding/intake',
        builder: (context, _) => const IntakeSelectionScreen(),
      ),
      GoRoute(
        path: '/onboarding/grouping',
        builder: (context, _) => const GroupingSelectionScreen(),
      ),
      GoRoute(
        path: '/onboarding/calendar',
        builder: (context, _) => const CalendarSelectionScreen(),
      ),
      GoRoute(
        path: '/onboarding/reminder',
        builder: (context, _) => const ReminderSelectionScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, _) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'detail',
            builder: (context, state) =>
                ClassDetailScreen(entry: state.extra as TimetableEntry),
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, _) => const SettingsScreen(),
      ),
    ],
  );
}
