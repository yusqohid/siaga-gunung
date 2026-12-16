import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_shell.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/map/screens/volcano_map_screen.dart';
import '../../features/volcano/screens/volcano_list_screen.dart';
import '../../features/volcano/screens/volcano_detail_screen.dart';
import '../../features/education/screens/education_screen.dart';
import '../../features/education/screens/lesson_screen.dart';
import '../../features/checklist/screens/checklist_screen.dart';
import '../../features/about/screens/about_screen.dart';
import '../../features/terrain3d/screens/volcano_3d_screen.dart';
import '../../features/expo/data/exhibit_config.dart';
import '../../features/expo/screens/expo_attract_screen.dart';
import '../../features/expo/screens/expo_leaderboard_screen.dart';
import '../../features/expo/screens/expo_result_screen.dart';
import '../../features/expo/screens/expo_shake_screen.dart';
import '../../features/expo/screens/expo_volcano_pick_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: ExhibitConfig.expoBuild ? '/expo/attract' : '/',
  routes: [
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HomeScreen(),
          ),
        ),
        GoRoute(
          path: '/map',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: VolcanoMapScreen(),
          ),
        ),
        GoRoute(
          path: '/volcanoes',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: VolcanoListScreen(),
          ),
        ),
        GoRoute(
          path: '/education',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: EducationScreen(),
          ),
        ),
        GoRoute(
          path: '/checklist',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ChecklistScreen(),
          ),
        ),
      ],
    ),
    // Sub-screens outside bottom navigation shell
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/education/:topicId',
      builder: (context, state) {
        return LessonScreen(topicId: state.pathParameters['topicId']!);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/volcanoes/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return VolcanoDetailScreen(volcanoId: id);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/map/3d/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return Volcano3DScreen(volcanoId: id);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/about',
      builder: (context, state) => const AboutScreen(),
    ),
    // --- Mode pameran "GUNCANG GUNUNG!" (di luar shell) -------------------
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/expo/attract',
      builder: (context, state) => const ExpoAttractScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/expo/pilih',
      builder: (context, state) => const ExpoVolcanoPickScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/expo/goncang/:id',
      builder: (context, state) => ExpoShakeScreen(
        volcanoId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/expo/hasil',
      builder: (context, state) => const ExpoResultScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/expo/papan',
      builder: (context, state) => const ExpoLeaderboardScreen(),
    ),
  ],
);
