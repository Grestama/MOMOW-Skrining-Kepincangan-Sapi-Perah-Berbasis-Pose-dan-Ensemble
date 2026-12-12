import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/cattle/presentation/cattle_form_screen.dart';
import '../../features/cattle/presentation/cattle_list_screen.dart';
import '../../features/cattle/presentation/cattle_profile_screen.dart';
import '../../features/education/presentation/education_detail_screen.dart';
import '../../features/education/presentation/education_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/screening/presentation/camera_examination_screen.dart';
import '../../features/screening/presentation/examination_result_screen.dart';
import '../../features/screening/presentation/processing_screen.dart';
import '../../features/screening/presentation/recording_guide_screen.dart';
import '../../features/screening/presentation/select_cattle_screen.dart';
import '../widgets/momow_bottom_nav.dart';

GoRouter createMomowRouter({String initialLocation = '/splash'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: MomowBottomNav(
              currentIndex: navigationShell.currentIndex,
              onSelectTab: (index) => navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              ),
              onExaminePressed: () => context.push('/examine/select'),
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cattle',
                builder: (context, state) => const CattleListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/cattle/add',
        builder: (context, state) => CattleFormScreen(
          selectForScreening:
              state.uri.queryParameters['selectForScreening'] == 'true',
        ),
      ),
      GoRoute(
        path: '/cattle/:id',
        builder: (context, state) => CattleProfileScreen(
          cattleId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/cattle/:id/edit',
        builder: (context, state) => CattleFormScreen(
          cattleId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/examine/select',
        builder: (context, state) => const SelectCattleScreen(),
      ),
      GoRoute(
        path: '/examine/guide',
        builder: (context, state) => const RecordingGuideScreen(),
      ),
      GoRoute(
        path: '/examine/camera',
        builder: (context, state) => const CameraExaminationScreen(),
      ),
      GoRoute(
        path: '/examine/processing',
        builder: (context, state) => const ProcessingScreen(),
      ),
      GoRoute(
        path: '/examine/result',
        builder: (context, state) => const ExaminationResultScreen(),
      ),
      GoRoute(
        path: '/history/:id',
        builder: (context, state) => ExaminationResultScreen(
          savedRecordId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/education',
        builder: (context, state) => const EducationScreen(),
      ),
      GoRoute(
        path: '/education/:articleId',
        builder: (context, state) => EducationDetailScreen(
          articleId: state.pathParameters['articleId']!,
        ),
      ),
    ],
  );
}
