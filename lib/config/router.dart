import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/admin/admin_dashboard.dart';
import '../screens/admin/admin_layout.dart';
import '../screens/instructor/instructor_dashboard.dart';
import '../screens/instructor/instructor_layout.dart';
import '../screens/student/student_dashboard.dart';
import '../screens/student/student_layout.dart';
import '../screens/shared/knowledge_base_screen.dart';
import '../screens/shared/chat_screen.dart';
import '../screens/admin/erpnext_screen.dart';
import '../screens/admin/erpnext_management_screen.dart';
import '../screens/admin/analytics_screen.dart';
import '../screens/admin/settings_screen.dart';
import '../screens/admin/audit_logs_screen.dart';
import '../screens/admin/user_management_screen.dart';
import '../utils/logger.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    errorBuilder: (context, state) => const SplashScreen(),
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      // Admin routes - with persistent sidebar layout
      GoRoute(
        path: '/admin/dashboard',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/dashboard',
          child: const AdminDashboard(),
        ),
      ),
      GoRoute(
        path: '/admin/erpnext',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/erpnext',
          child: const ERPNextScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/erpnext-management',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/erpnext-management',
          child: const ERPNextManagementScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/analytics',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/analytics',
          child: const AnalyticsScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/settings',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/settings',
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/audit-logs',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/audit-logs',
          child: const AuditLogsScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/knowledge-base',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/knowledge-base',
          child: const KnowledgeBaseScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/chat',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/chat',
          child: const ChatScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => AdminLayout(
          currentRoute: '/admin/users',
          child: const UserManagementScreen(),
        ),
      ),
      // Instructor routes - with layout wrapper
      GoRoute(
        path: '/instructor/dashboard',
        builder: (context, state) => InstructorLayout(
          currentRoute: '/instructor/dashboard',
          child: const InstructorDashboard(),
        ),
      ),
      GoRoute(
        path: '/instructor/knowledge-base',
        builder: (context, state) => InstructorLayout(
          currentRoute: '/instructor/knowledge-base',
          child: const KnowledgeBaseScreen(),
        ),
      ),
      GoRoute(
        path: '/instructor/chat',
        builder: (context, state) => InstructorLayout(
          currentRoute: '/instructor/chat',
          child: const ChatScreen(),
        ),
      ),
      GoRoute(
        path: '/instructor/analytics',
        builder: (context, state) => InstructorLayout(
          currentRoute: '/instructor/analytics',
          child: const AnalyticsScreen(),
        ),
      ),
      GoRoute(
        path: '/instructor/assignments',
        builder: (context, state) => InstructorLayout(
          currentRoute: '/instructor/assignments',
          child: const Center(child: Text('Assignments')),
        ),
      ),
      // Student routes - with layout wrapper
      GoRoute(
        path: '/student/dashboard',
        builder: (context, state) => StudentLayout(
          currentRoute: '/student/dashboard',
          child: const StudentDashboard(),
        ),
      ),
      GoRoute(
        path: '/student/knowledge-base',
        builder: (context, state) => StudentLayout(
          currentRoute: '/student/knowledge-base',
          child: const KnowledgeBaseScreen(),
        ),
      ),
      GoRoute(
        path: '/student/chat',
        builder: (context, state) => StudentLayout(
          currentRoute: '/student/chat',
          child: const ChatScreen(),
        ),
      ),
      GoRoute(
        path: '/student/assignments',
        builder: (context, state) => StudentLayout(
          currentRoute: '/student/assignments',
          child: const Center(child: Text('Assignments')),
        ),
      ),
      GoRoute(
        path: '/student/grades',
        builder: (context, state) => StudentLayout(
          currentRoute: '/student/grades',
          child: const Center(child: Text('Grades')),
        ),
      ),
      // Redirect routes for base paths
      GoRoute(
        path: '/admin',
        redirect: (context, state) => '/admin/dashboard',
      ),
      GoRoute(
        path: '/instructor',
        redirect: (context, state) => '/instructor/dashboard',
      ),
      GoRoute(
        path: '/student',
        redirect: (context, state) => '/student/dashboard',
      ),
    ],
    redirect: (context, state) {
      final provider = context.read<AppProvider>();
      final isLoggedIn = provider.isLoggedIn;
      final isLoggingIn = state.matchedLocation == '/login';
      final isSplash = state.matchedLocation == '/';
      
      AppLogger.debug('🔍 Router redirect - Location: ${state.matchedLocation}, LoggedIn: $isLoggedIn, IsAdmin: ${provider.isAdmin}');
      
      if (isSplash) {
        return null;
      }
      
      if (!isLoggedIn && !isLoggingIn) {
        AppLogger.warning('❌ Not logged in, redirecting to /login');
        return '/login';
      }
      
      if (isLoggedIn && isLoggingIn) {
        if (provider.isAdmin) return '/admin/dashboard';
        if (provider.isInstructor) return '/instructor/dashboard';
        if (provider.isStudent) return '/student/dashboard';
      }
      
      // Allow navigation to admin routes if user is admin
      if (state.matchedLocation.startsWith('/admin') && !provider.isAdmin) {
        AppLogger.warning('⚠️ Non-admin trying to access admin route');
        return '/login';
      }
      
      // Allow navigation to instructor routes if user is instructor
      if (state.matchedLocation.startsWith('/instructor') && !provider.isInstructor) {
        AppLogger.warning('⚠️ Non-instructor trying to access instructor route');
        return '/login';
      }
      
      // Allow navigation to student routes if user is student
      if (state.matchedLocation.startsWith('/student') && !provider.isStudent) {
        AppLogger.warning('⚠️ Non-student trying to access student route');
        return '/login';
      }
      
      return null;
    },
  );
}