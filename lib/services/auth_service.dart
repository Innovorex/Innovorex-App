import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'dart:convert';
import '../config/constants.dart';
import '../models/user.dart';
import '../utils/logger.dart';

class AuthService {
  static AuthService? _instance;
  SharedPreferences? _prefs;
  User? _currentUser;
  final Dio _dio = Dio();

  AuthService._() {
    _dio.options.baseUrl = AppConstants.backendBaseUrl;
    _dio.options.headers = {
      'Content-Type': 'application/json',
    };
  }

  static AuthService get instance {
    _instance ??= AuthService._();
    return _instance!;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final token = _prefs?.getString(AppConstants.userTokenKey);
    final email = _prefs?.getString(AppConstants.userEmailKey);
    
    if (token != null && !token.startsWith('local_')) {
      try {
        // Try to load from backend
        _dio.options.headers['Authorization'] = 'Bearer $token';
        final response = await _dio.get('/api/auth/me');
        
        if (response.statusCode == 200) {
          final userData = response.data;
          _currentUser = User(
            id: userData['id'] ?? email?.replaceAll('@', '_').replaceAll('.', '_') ?? '',
            email: userData['email'] ?? email ?? '',
            name: userData['name'] ?? userData['username'] ?? 'User',
            role: userData['role'] ?? 'student',
            assignedClass: userData['assigned_class'],
            assignedClassSubjects: userData['assigned_class_subjects'] != null
                ? (userData['assigned_class_subjects'] as List)
                    .map((cs) => ClassSubject.fromJson(cs))
                    .toList()
                : null,
            assignedSubjects: userData['assigned_subjects'] != null
                ? List<String>.from(userData['assigned_subjects'])
                : null,
          );
          return;
        }
      } catch (e) {
        AppLogger.error('Failed to load user from backend', e);
      }
    }
    
    // Fallback to local storage
    if (email != null) {
      final userInfo = AppConstants.users[email];
      if (userInfo != null) {
        _currentUser = User(
          id: email.replaceAll('@', '_').replaceAll('.', '_'),
          email: email,
          name: userInfo['name']!,
          role: userInfo['role']!,
          assignedClass: userInfo['role'] == 'student' ? 'Class 10' : null,
          assignedClassSubjects: userInfo['role'] == 'instructor' ? [
            ClassSubject(className: 'Class 10', subjects: ['Mathematics']),
            ClassSubject(className: 'Class 12', subjects: ['Physics']),
          ] : null,
          assignedSubjects: userInfo['role'] == 'student' ? ['Mathematics', 'Science', 'English'] : null,
        );
      }
    }
  }

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isInstructor => _currentUser?.isInstructor ?? false;
  bool get isStudent => _currentUser?.isStudent ?? false;

  Future<bool> login(String email, String password) async {
    // First try backend authentication to get real user data
    try {
      final response = await _dio.post('/auth/login', data: {
        'username': email,  // Backend expects 'username' not 'email'
        'password': password,
      });
      
      if (response.statusCode == 200) {
        final data = response.data;
        final token = data['access_token'];
        final userData = data['user'];
        
        // Store token and update dio headers
        await _prefs?.setString(AppConstants.userTokenKey, token);
        _dio.options.headers['Authorization'] = 'Bearer $token';
        
        _currentUser = User(
          id: userData['id']?.toString() ?? email.replaceAll('@', '_').replaceAll('.', '_'),
          email: userData['email'] ?? email,
          name: userData['full_name'] ?? userData['name'] ?? userData['username'] ?? 'User',
          role: _mapBackendRole(userData['role'] ?? 'student'),
          assignedClass: userData['assigned_class'],
          assignedClassSubjects: userData['assigned_class_subjects'] != null
              ? (userData['assigned_class_subjects'] as List)
                  .map((cs) => ClassSubject.fromJson(cs))
                  .toList()
              : null,
          assignedSubjects: userData['assigned_subjects'] != null
              ? List<String>.from(userData['assigned_subjects'])
              : null,
        );
        
        await _prefs?.setString(AppConstants.userEmailKey, _currentUser!.email);
        await _prefs?.setString(AppConstants.userRoleKey, _currentUser!.role);
        await _prefs?.setString(AppConstants.userNameKey, _currentUser!.name);
        
        AppLogger.success('✅ Backend authentication successful for ${_currentUser!.role}: ${_currentUser!.name}');
        return true;
      }
    } catch (e) {
      AppLogger.warning('⚠️ Backend login failed: $e');
      AppLogger.info('Falling back to local authentication...');
    }
    
    // Fallback to local authentication for demo accounts
    final userInfo = AppConstants.users[email.toLowerCase()];
    if (userInfo != null && userInfo['password'] == password) {
      AppLogger.info('🔐 LOCAL AUTH: Attempting login for $email');
      
      // First check for persisted user updates from admin
      User? persistedUser = await _getPersistedUserData(email);
      
      if (persistedUser != null) {
        _currentUser = persistedUser;
        AppLogger.success('✅ LOGIN SUCCESS: Using persisted user data for ${email}');
        AppLogger.info('  Assigned Classes: ${persistedUser.assignedClasses.join(", ")}');
        AppLogger.info('  All Subjects: ${persistedUser.getAllSubjects().join(", ")}');
        if (persistedUser.assignedClassSubjects != null) {
          for (var cs in persistedUser.assignedClassSubjects!) {
            AppLogger.info('  ${cs.className}: ${cs.subjects.join(", ")}');
          }
        }
      } else {
        AppLogger.info('ℹ️ No persisted data found, checking backend or using default...');
        // Try to fetch real user data from backend
        User? backendUser = await _fetchUserFromBackend(email);
        
        if (backendUser != null) {
          _currentUser = backendUser;
        } else {
          // Use hardcoded data as last resort
          _currentUser = User(
            id: email.replaceAll('@', '_').replaceAll('.', '_'),
            email: email,
            name: userInfo['name']!,
            role: userInfo['role']!,
            assignedClass: userInfo['role'] == 'student' ? 'Class 10' : null,
            assignedClassSubjects: userInfo['role'] == 'instructor' ? [
              ClassSubject(className: 'Class 10', subjects: ['Mathematics']),
              ClassSubject(className: 'Class 12', subjects: ['Physics']),
            ] : null,
            assignedSubjects: userInfo['role'] == 'student' ? ['Mathematics', 'Science', 'English'] : null,
          );
        }
      }
      
      // Store local auth token
      final localToken = 'local_${email}_${DateTime.now().millisecondsSinceEpoch}';
      await _prefs?.setString(AppConstants.userTokenKey, localToken);
      await _prefs?.setString(AppConstants.userEmailKey, email);
      await _prefs?.setString(AppConstants.userRoleKey, _currentUser!.role);
      await _prefs?.setString(AppConstants.userNameKey, _currentUser!.name);
      
      AppLogger.success('✅ Local authentication successful for ${_currentUser!.role}');
      
      // Try to authenticate with backend in background for API calls
      _authenticateWithBackend(email, password);
      
      return true;
    }
    
    return false;
  }
  
  Future<void> _authenticateWithBackend(String email, String password) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'username': email,  // Backend expects 'username' not 'email'
        'password': password,
      });
      
      if (response.statusCode == 200) {
        final data = response.data;
        final token = data['access_token'];
        _dio.options.headers['Authorization'] = 'Bearer $token';
        AppLogger.success('✅ Background backend authentication successful');
      }
    } catch (e) {
      AppLogger.warning('⚠️ Background backend authentication failed: $e');
      // Continue with local auth only
    }
  }
  
  Future<User?> _fetchUserFromBackend(String email) async {
    try {
      // Try to get user data from the backend API
      final response = await _dio.get('/api/users');
      
      if (response.statusCode == 200) {
        final users = response.data['users'] ?? response.data;
        if (users is List) {
          // Find the user by email
          final userData = users.firstWhere(
            (user) => user['email'] == email,
            orElse: () => null,
          );
          
          if (userData != null) {
            return User(
              id: userData['id']?.toString() ?? email.replaceAll('@', '_').replaceAll('.', '_'),
              email: userData['email'] ?? email,
              name: userData['full_name'] ?? userData['name'] ?? userData['username'] ?? 'User',
              role: _mapBackendRole(userData['role'] ?? 'student'),
              assignedClass: userData['assigned_class'],
              assignedClassSubjects: userData['assigned_class_subjects'] != null
                  ? (userData['assigned_class_subjects'] as List)
                      .map((cs) {
                        if (cs is Map<String, dynamic>) {
                          return ClassSubject.fromJson(cs);
                        } else if (cs is String) {
                          // Handle string format from backend
                          return ClassSubject(
                            className: cs,
                            subjects: [],
                          );
                        }
                        return ClassSubject(
                          className: 'Unknown',
                          subjects: [],
                        );
                      })
                      .toList()
                  : null,
              assignedSubjects: userData['assigned_subjects'] != null
                  ? List<String>.from(userData['assigned_subjects'])
                  : null,
            );
          }
        }
      }
    } catch (e) {
      AppLogger.error('Failed to fetch user from backend', e);
    }
    return null;
  }
  
  String _mapBackendRole(String backendRole) {
    switch (backendRole.toLowerCase()) {
      case 'instructor':
        return 'instructor';
      case 'admin':
        return 'admin';
      case 'student':
        return 'student';
      default:
        return 'student';
    }
  }

  Future<void> logout() async {
    _currentUser = null;
    await _prefs?.clear();
  }

  String? getUserRole() {
    return _prefs?.getString(AppConstants.userRoleKey);
  }
  
  /// Update the current user's data (used when admin updates a user who is currently logged in)
  void updateCurrentUser(User updatedUser) {
    if (_currentUser != null && _currentUser!.id == updatedUser.id) {
      _currentUser = updatedUser;
      // Update stored user info
      _prefs?.setString(AppConstants.userNameKey, updatedUser.name);
      _prefs?.setString(AppConstants.userRoleKey, updatedUser.role);
      AppLogger.info('✅ Current user data updated: ${updatedUser.email}');
    }
  }
  
  /// Get persisted user data from shared preferences
  Future<User?> _getPersistedUserData(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_update_$email');
      
      if (userDataString != null) {
        final userData = jsonDecode(userDataString);
        return User(
          id: userData['id'],
          email: userData['email'],
          name: userData['name'],
          role: userData['role'],
          assignedClass: userData['assigned_class'],
          assignedSubjects: userData['assigned_subjects'] != null
              ? List<String>.from(userData['assigned_subjects'])
              : null,
          assignedClassSubjects: userData['assigned_class_subjects'] != null
              ? (userData['assigned_class_subjects'] as List)
                  .map((cs) => ClassSubject(
                    className: cs['className'],
                    subjects: List<String>.from(cs['subjects']),
                  ))
                  .toList()
              : null,
        );
      }
    } catch (e) {
      AppLogger.warning('⚠️ Failed to get persisted user data: $e');
    }
    return null;
  }
  
  /// Check if local admin credentials match the standard format
  bool hasStandardAdminCredentials() {
    final userInfo = AppConstants.users['admin@innovorex.ai'];
    return userInfo != null && 
           userInfo['password'] == 'Innovorex@123' && 
           userInfo['role'] == 'admin';
  }
  
  /// Get standard admin login info for documentation
  Map<String, String> getStandardCredentials() {
    return {
      'admin_email': 'admin@innovorex.ai',
      'admin_password': 'Innovorex@123',
      'instructor_email': 'instructor@innovorex.ai', 
      'instructor_password': 'Innovorex@123',
      'student_email': 'student@innovorex.ai',
      'student_password': 'Innovorex@123',
    };
  }
}