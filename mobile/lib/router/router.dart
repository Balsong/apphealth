import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../screens/welcome/welcome_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/onboard_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/exercises/exercises_screen.dart';
import '../screens/live_workout/live_workout_screen.dart';
import '../screens/summary/summary_screen.dart';
import '../screens/nutrition/nutrition_screen.dart';
import '../screens/history/history_screen.dart';
import '../screens/progress/progress_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/goals_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/manual_workout/manual_workout_screen.dart';
import '../screens/manual_workout/custom_workout_screen.dart';
import '../screens/health/health_screen.dart';
import '../widgets/main_scaffold.dart';

// Updated by authProvider listener in FormaApp
final authListenable = ValueNotifier<bool>(false);

final GoRouter appRouter = GoRouter(
  initialLocation: '/welcome',
  refreshListenable: authListenable,
  redirect: (context, state) {
    final auth = authListenable.value;
    final path = state.uri.path;
    const publicPaths = {'/welcome', '/login', '/onboard'};
    if (!auth && !publicPaths.contains(path)) return '/welcome';
    if (auth && publicPaths.contains(path)) return '/home';
    return null;
  },
  routes: [
    GoRoute(
      path: '/welcome',
      builder: (_, __) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (_, __) => const LoginScreen(),
    ),
    GoRoute(
      path: '/onboard',
      builder: (_, __) => const OnboardScreen(),
    ),
    GoRoute(
      path: '/exercises',
      builder: (_, __) => const ExercisesScreen(),
    ),
    GoRoute(
      path: '/history',
      builder: (_, __) => const HistoryScreen(),
    ),
    GoRoute(
      path: '/goals',
      builder: (_, __) => const GoalsScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (_, __) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/health',
      builder: (_, __) => const HealthScreen(),
    ),
    GoRoute(
      path: '/build-workout',
      builder: (_, __) => const CustomWorkoutScreen(),
    ),
    GoRoute(
      path: '/manual',
      builder: (_, state) {
        final exerciseName = state.uri.queryParameters['exercise'] ?? 'squats';
        return ManualWorkoutScreen(exerciseName: exerciseName);
      },
    ),
    GoRoute(
      path: '/live',
      builder: (_, state) {
        final exerciseName = state.uri.queryParameters['exercise'] ?? 'squats';
        return LiveWorkoutScreen(exerciseName: exerciseName);
      },
    ),
    GoRoute(
      path: '/summary',
      builder: (_, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return SummaryScreen(
          reps: extra['reps'] as int? ?? 0,
          kcal: extra['kcal'] as double? ?? 0,
          durationSec: extra['duration'] as int? ?? 0,
          exerciseName: extra['exercise'] as String? ?? 'squats',
          formScore: (extra['form_score'] as num?)?.toDouble() ?? 92,
        );
      },
    ),
    ShellRoute(
      builder: (_, __, child) => MainScaffold(child: child),
      routes: [
        GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/nutrition', builder: (_, __) => const NutritionScreen()),
        GoRoute(path: '/progress', builder: (_, __) => const ProgressScreen()),
        GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      ],
    ),
  ],
);
