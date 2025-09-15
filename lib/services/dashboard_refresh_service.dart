import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'database_service.dart';
import '../providers/app_provider.dart';
import '../models/user.dart';
import '../utils/logger.dart';

/// Service to handle automatic dashboard refreshing
/// Ensures all dashboards show latest data from database
class DashboardRefreshService {
  static Timer? _refreshTimer;
  static const Duration refreshInterval = Duration(seconds: 30); // Refresh every 30 seconds
  static bool _isRefreshing = false;
  
  /// Start automatic refresh for dashboard
  static void startAutoRefresh(BuildContext context) {
    stopAutoRefresh(); // Cancel any existing timer
    
    // Initial refresh
    refreshDashboard(context);
    
    // Set up periodic refresh
    _refreshTimer = Timer.periodic(refreshInterval, (timer) {
      refreshDashboard(context);
    });
    
    AppLogger.info('🔄 Auto-refresh started (every ${refreshInterval.inSeconds} seconds)');
  }
  
  /// Stop automatic refresh
  static void stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    AppLogger.info('⏹️ Auto-refresh stopped');
  }
  
  /// Manually refresh dashboard data
  static Future<void> refreshDashboard(BuildContext context) async {
    if (_isRefreshing) return; // Prevent multiple simultaneous refreshes
    
    _isRefreshing = true;
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    
    try {
      AppLogger.info('🔄 Refreshing dashboard data...');
      
      // Fetch latest data from database
      final results = await Future.wait([
        DatabaseService.getAllUsers(),
        DatabaseService.getAllClasses(),
        DatabaseService.getAllSubjects(),
      ]);
      
      final usersData = results[0];
      final classesData = results[1];
      final subjectsData = results[2];
      
      // Update local state with database data
      if (usersData['users'] != null) {
        final dbUsers = List<Map<String, dynamic>>.from(usersData['users']);
        
        // Clear and reload users
        appProvider.clearAllUsers();
        
        for (var dbUser in dbUsers) {
          final user = User(
            id: dbUser['id'].toString(),
            email: dbUser['email'] ?? '',
            name: dbUser['full_name'] ?? dbUser['name'] ?? dbUser['username'] ?? '',
            role: dbUser['role'] ?? 'student',
            password: 'Innovorex@123', // Default for display
          );
          
          // Add to provider if not exists
          if (!appProvider.allUsers.any((u) => u.email == user.email)) {
            appProvider.addUser(user);
          }
        }
        
        AppLogger.success('✅ Refreshed ${dbUsers.length} users');
      }
      
      // Update classes if available
      if (classesData['classes'] != null) {
        final dbClasses = List<Map<String, dynamic>>.from(classesData['classes']);
        appProvider.updateClasses(dbClasses);
        AppLogger.success('✅ Refreshed ${dbClasses.length} classes');
      }
      
      // Update subjects if available
      if (subjectsData['subjects'] != null) {
        final dbSubjects = List<Map<String, dynamic>>.from(subjectsData['subjects']);
        appProvider.updateSubjects(dbSubjects);
        AppLogger.success('✅ Refreshed ${dbSubjects.length} subjects');
      }
      
      // Notify UI of updates
      appProvider.notifyListeners();
      
      // Show subtle notification
      if (context.mounted) {
        _showRefreshNotification(context);
      }
      
    } catch (e) {
      AppLogger.error('❌ Error refreshing dashboard', e);
    } finally {
      _isRefreshing = false;
    }
  }
  
  /// Show a subtle notification that data was refreshed
  static void _showRefreshNotification(BuildContext context) {
    // Don't show notification every time, only occasionally
    if (DateTime.now().second % 3 == 0) { // Show every 3rd refresh
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Text('Dashboard updated', style: TextStyle(fontSize: 14)),
            ],
          ),
          duration: Duration(seconds: 1),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }
  }
  
  /// Check if refresh is active
  static bool get isAutoRefreshActive => _refreshTimer != null && _refreshTimer!.isActive;
  
  /// Get next refresh time
  static int getSecondsUntilNextRefresh() {
    if (!isAutoRefreshActive) return 0;
    return refreshInterval.inSeconds;
  }
}

/// Widget to show refresh status
class RefreshStatusWidget extends StatefulWidget {
  const RefreshStatusWidget({Key? key}) : super(key: key);
  
  @override
  State<RefreshStatusWidget> createState() => _RefreshStatusWidgetState();
}

class _RefreshStatusWidgetState extends State<RefreshStatusWidget> {
  Timer? _countdownTimer;
  int _secondsRemaining = 30;
  
  @override
  void initState() {
    super.initState();
    _startCountdown();
  }
  
  void _startCountdown() {
    _countdownTimer?.cancel();
    _secondsRemaining = DashboardRefreshService.refreshInterval.inSeconds;
    
    _countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        _secondsRemaining--;
        if (_secondsRemaining <= 0) {
          _secondsRemaining = DashboardRefreshService.refreshInterval.inSeconds;
        }
      });
    });
  }
  
  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.sync,
            size: 14,
            color: Colors.green,
          ),
          SizedBox(width: 6),
          Text(
            'Auto-refresh: ${_secondsRemaining}s',
            style: TextStyle(
              fontSize: 12,
              color: Colors.green[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}