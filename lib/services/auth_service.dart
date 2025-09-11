import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../config/constants.dart';
import '../models/user.dart';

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
        print('Failed to load user from backend: $e');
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
    // First try local authentication (for development/demo and admin access)
    final userInfo = AppConstants.users[email.toLowerCase()];
    if (userInfo != null && userInfo['password'] == password) {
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
      
      // Store local auth token
      final localToken = 'local_${email}_${DateTime.now().millisecondsSinceEpoch}';
      await _prefs?.setString(AppConstants.userTokenKey, localToken);
      await _prefs?.setString(AppConstants.userEmailKey, email);
      await _prefs?.setString(AppConstants.userRoleKey, userInfo['role']!);
      await _prefs?.setString(AppConstants.userNameKey, userInfo['name']!);
      
      print('✅ Local authentication successful for ${userInfo['role']}');
      
      // Try to authenticate with backend in background for API calls
      _authenticateWithBackend(email, password);
      
      return true;
    }
    
    // If local auth fails, try backend authentication with existing users
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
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
        
        print('✅ Backend authentication successful');
        return true;
      }
    } catch (e) {
      print('⚠️ Backend login failed: $e');
    }
    
    return false;
  }
  
  Future<void> _authenticateWithBackend(String email, String password) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });
      
      if (response.statusCode == 200) {
        final data = response.data;
        final token = data['access_token'];
        _dio.options.headers['Authorization'] = 'Bearer $token';
        print('✅ Background backend authentication successful');
      }
    } catch (e) {
      print('⚠️ Background backend authentication failed: $e');
      // Continue with local auth only
    }
  }
  
  String _mapBackendRole(String backendRole) {
    switch (backendRole.toLowerCase()) {
      case 'teacher':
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