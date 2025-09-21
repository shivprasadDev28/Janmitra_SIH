import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_choice_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/admin_login_screen.dart';
import '../screens/auth/otp_verification_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/map_screen.dart';
import '../screens/issue/report_issue_screen.dart';
import '../screens/issue/issue_details_screen.dart';
import '../screens/issue/my_issues_screen.dart';
import '../screens/issue/all_issues_screen.dart';
import '../screens/issue/issues_list_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/admin/admin_navigation_screen.dart';
import '../screens/admin/admin_issue_details_screen.dart';
import '../screens/admin/admin_all_issues_screen.dart';
import '../screens/admin/admin_edit_profile_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/login-choice',
    redirect: (context, state) {
      final authProvider = context.read<AuthProvider>();
      final isLoggedIn = authProvider.isLoggedIn;
      final isLoading = authProvider.isLoading;
      final isAdmin = authProvider.isAdmin;
      
      // Don't redirect if still loading
      if (isLoading) return null;
      
      // Redirect to login choice if not authenticated
      if (!isLoggedIn && state.uri.path != '/login-choice' && state.uri.path != '/login' && state.uri.path != '/admin/login' && state.uri.path != '/otp' && state.uri.path != '/signup') {
        return '/login-choice';
      }
      
      // Redirect admin users to admin dashboard
      if (isLoggedIn && isAdmin && state.uri.path.startsWith('/home')) {
        return '/admin/home';
      }
      
      // Redirect regular users away from admin routes
      if (isLoggedIn && !isAdmin && state.uri.path.startsWith('/admin/')) {
        return '/home';
      }
      
      return null;
    },
    routes: [
      // Splash Screen
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      
      // Authentication Routes
      GoRoute(
        path: '/login-choice',
        builder: (context, state) => const LoginChoiceScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/admin/login',
        builder: (context, state) => const AdminLoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final email = state.extra as String?;
          return OTPVerificationScreen(email: email ?? '');
        },
      ),
      
      // Main App Routes
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
        routes: [
          // Map Screen
          GoRoute(
            path: 'map',
            builder: (context, state) => const MapScreen(),
          ),
          
          // Issue Routes
          GoRoute(
            path: 'report',
            builder: (context, state) => const ReportIssueScreen(),
          ),
          GoRoute(
            path: 'my-issues',
            builder: (context, state) => const MyIssuesScreen(),
          ),
          GoRoute(
            path: 'all-issues',
            builder: (context, state) => const AllIssuesScreen(),
          ),
          GoRoute(
            path: 'issues',
            builder: (context, state) {
              final filter = state.uri.queryParameters['filter'] ?? 'all';
              return IssuesListScreen(filter: filter);
            },
          ),
          GoRoute(
            path: 'issue/:id',
            builder: (context, state) {
              final issueId = state.pathParameters['id']!;
              return IssueDetailsScreen(issueId: issueId);
            },
          ),
          
          // Profile Screen
          GoRoute(
            path: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: 'profile/edit',
            builder: (context, state) => const EditProfileScreen(),
          ),
        ],
      ),
      
      // Admin Routes
      GoRoute(
        path: '/admin/home',
        builder: (context, state) => const AdminNavigationScreen(),
        routes: [
          GoRoute(
            path: 'issue/:id',
            builder: (context, state) {
              final issueId = state.pathParameters['id']!;
              return AdminIssueDetailsScreen(issueId: issueId);
            },
          ),
          GoRoute(
            path: 'all-issues',
            builder: (context, state) {
              final status = state.uri.queryParameters['status'];
              return AdminAllIssuesScreen(filterStatus: status);
            },
          ),
          GoRoute(
            path: 'edit-profile',
            builder: (context, state) => const AdminEditProfileScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Page not found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'The page you are looking for does not exist.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  );
}
