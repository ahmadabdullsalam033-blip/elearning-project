import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../../features/landing/screens/landing_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/home/screens/instructor_courses_screen.dart';
import '../../features/courses/screens/course_detail_screen.dart';
import '../../features/lessons/screens/lesson_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/instructor/screens/instructor_dashboard.dart';
import '../../features/instructor/screens/manage_course_screen.dart';
import '../../features/instructor/screens/instructor_profile_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/mylearning/screens/my_learning_screen.dart';
import '../../features/certificate/screens/certificate_screen.dart';
import '../../features/payment/screens/payment_screen.dart';
import '../../features/payment/screens/payment_method_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/reviews/screens/reviews_screen.dart';
import '../../features/admin/screens/admin_dashboard.dart';
import '../../features/admin/screens/admin_news_screen.dart';
import '../../features/admin/screens/admin_stats_screen.dart';
import '../../features/admin/screens/admin_social_media_screen.dart';
import '../../features/admin/screens/admin_instructors_screen.dart';
import '../../features/admin/screens/admin_delete_requests_screen.dart';
import '../../features/admin/screens/admin_delete_requests_screen.dart';
import '../../features/admin/screens/admin_delete_requests_screen.dart';
import '../../features/chat/screens/chat_list_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/analytics/screens/analytics_screen.dart';
import '../../features/quiz/screens/quiz_screen.dart';
import '../../features/quiz/screens/manage_quiz_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/leaderboard/screens/leaderboard_screen.dart';
import '../../features/bookmarks/screens/bookmarks_screen.dart';

class AppRouter {
  static final _authStream = FirebaseAuth.instance.authStateChanges();

  static final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(_authStream),
    redirect: (context, state) {
      final user = FirebaseAuth.instance.currentUser;
      final loggedIn = user != null;
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/landing' ||
          state.matchedLocation == '/';

      // Protected routes that require login
      final protectedRoutes = [
        '/home', '/profile', '/instructor', '/admin', '/course',
        '/edit-profile', '/my-learning', '/bookmarks',
        '/chat', '/certificates', '/instructor-profile',
      ];

      final isProtected = protectedRoutes.any(
          (r) => state.matchedLocation.startsWith(r));

      // Not logged in trying to access protected route
      if (state.matchedLocation == '/splash') return null;
      if (!loggedIn && isProtected) return '/landing';

      // Logged in trying to access login/register/landing - redirect to home
      if (loggedIn && (state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/landing' ||
          state.matchedLocation == '/')) return '/home';

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: '/landing',
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/instructor-profile',
        builder: (context, state) => const InstructorProfileScreen(),
      ),
      GoRoute(
        path: '/instructor-courses/:instructorId',
        builder: (context, state) => InstructorCoursesScreen(
          instructorId: state.pathParameters['instructorId']!,
        ),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/my-learning',
        builder: (context, state) => MyLearningScreen(from: state.uri.queryParameters['from'] ?? 'home'),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/bookmarks',
        builder: (context, state) => const BookmarksScreen(),
      ),
      GoRoute(
        path: '/leaderboard',
        builder: (context, state) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/course/:id',
        builder: (context, state) => CourseDetailScreen(
          courseId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/reviews/:id',
        builder: (context, state) => ReviewsScreen(
          courseId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/lesson/:id',
        builder: (context, state) => LessonScreen(
          lessonId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/certificate/:id',
        builder: (context, state) => CertificateScreen(
          courseId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/payment/:id',
        builder: (context, state) {
          final extra =
              state.extra as Map<String, dynamic>? ?? {};
          return PaymentScreen(
            courseId: state.pathParameters['id']!,
            price: (extra['price'] ?? 0).toDouble(),
            courseTitle: extra['title'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/payment-method/:id',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return PaymentMethodScreen(
            courseId: state.pathParameters['id']!,
            price: (extra['price'] ?? 0).toDouble(),
            courseTitle: extra['title'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/instructor',
        builder: (context, state) => const InstructorDashboard(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        path: '/chat/:courseId',
        builder: (context, state) => ChatScreen(
          courseId: state.pathParameters['courseId']!,
          courseName: state.uri.queryParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/quiz/:courseId/:lessonId',
        builder: (context, state) => QuizScreen(
          courseId: state.pathParameters['courseId']!,
          lessonId: state.pathParameters['lessonId']!,
        ),
      ),
      GoRoute(
        path: '/manage-course/:courseId',
        builder: (context, state) => ManageCourseScreen(
          courseId: state.pathParameters['courseId']!,
        ),
      ),
      GoRoute(
        path: '/manage-quiz/:courseId/:lessonId',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return ManageQuizScreen(
            courseId: state.pathParameters['courseId']!,
            lessonId: state.pathParameters['lessonId']!,
            lessonTitle: extra['lessonTitle'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboard(),
      ),
      GoRoute(
        path: '/admin/instructors',
        builder: (context, state) => const AdminInstructorsScreen(),
      ),
      GoRoute(
        path: '/admin/social-media',
        builder: (context, state) => const AdminSocialMediaScreen(),
      ),
      GoRoute(
        path: '/admin/stats',
        builder: (context, state) => const AdminStatsScreen(),
      ),
      GoRoute(
        path: '/admin/news',
        builder: (context, state) => const AdminNewsScreen(),
      ),
      GoRoute(
        path: '/admin/delete-requests',
        builder: (context, state) => const AdminDeleteRequestsScreen(),
      ),
      GoRoute(
        path: '/admin/delete-requests',
        builder: (context, state) => const AdminDeleteRequestsScreen(),
      ),
    ],
  );
}
// Already added in router - just need to add the import and route

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _subscription;
  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
