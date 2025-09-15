import 'package:dio/dio.dart';
import '../config/constants.dart';
import '../models/user.dart';
import '../models/erpnext_connection.dart';
import '../models/subject.dart';
import '../models/class.dart';
import '../utils/logger.dart';

class ERPNextService {
  final Dio _erpNextDio = Dio();
  final Dio _backendDio = Dio();
  
  ERPNextService() {
    // Configure ERPNext API
    _erpNextDio.options.baseUrl = AppConstants.erpNextBaseUrl;
    _erpNextDio.options.headers = {
      'Authorization': 'token ${AppConstants.erpNextApiKey}:${AppConstants.erpNextApiSecret}',
      'Content-Type': 'application/json',
    };
    
    // Configure Backend API
    _backendDio.options.baseUrl = AppConstants.backendBaseUrl;
    _backendDio.options.headers = {
      'Content-Type': 'application/json',
    };
    
    // Add error interceptors
    _setupErrorHandling();
  }
  
  void _setupErrorHandling() {
    final commonInterceptor = InterceptorsWrapper(
      onError: (DioException error, ErrorInterceptorHandler handler) {
        // Handle common HTTP errors silently to prevent console spam
        if (error.response?.statusCode == 404) {
          // API endpoint not found - fail silently and use fallback
          AppLogger.info('API endpoint not found (404) - using fallback data');
        } else if (error.response?.statusCode == 401) {
          // Unauthorized - fail silently and use fallback
          AppLogger.info('API access unauthorized (401) - using fallback data');
        } else if (error.response?.statusCode == 500) {
          // Server error - fail silently and use fallback
          AppLogger.info('Server error (500) - using fallback data');
        } else if (error.type == DioExceptionType.connectionTimeout ||
                   error.type == DioExceptionType.receiveTimeout ||
                   error.type == DioExceptionType.sendTimeout) {
          // Timeout errors - fail silently
          AppLogger.info('API timeout - using fallback data');
        } else if (error.type == DioExceptionType.connectionError) {
          // Connection errors - fail silently
          AppLogger.info('API connection error - using fallback data');
        }
        
        // Pass the error to the handler to allow normal error handling
        handler.next(error);
      },
    );
    
    _erpNextDio.interceptors.add(commonInterceptor);
    _backendDio.interceptors.add(commonInterceptor);
  }
  
  bool _isExpectedError(dynamic error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      return statusCode == 404 || statusCode == 401 || statusCode == 500 ||
             error.type == DioExceptionType.connectionTimeout ||
             error.type == DioExceptionType.receiveTimeout ||
             error.type == DioExceptionType.sendTimeout ||
             error.type == DioExceptionType.connectionError;
    }
    return false;
  }
  
  Future<List<User>> fetchStudents() async {
    try {
      // First try to fetch ALL users from backend API and filter locally
      try {
        final backendResponse = await _backendDio.get('/api/users');
        if (backendResponse.statusCode == 200 && backendResponse.data != null) {
          final List<dynamic> allUsersData = backendResponse.data is List 
              ? backendResponse.data 
              : backendResponse.data['data'] ?? [];
          
          // Filter for students based on role field
          final studentsData = allUsersData.where((user) {
            final role = user['role']?.toString().toLowerCase() ?? '';
            return role == 'student';
          }).toList();
          
          AppLogger.info('📚 Filtered ${studentsData.length} students from ${allUsersData.length} total users');
          return studentsData.map((studentJson) => _parseUserFromBackend(studentJson, 'student')).toList();
        }
      } catch (backendError) {
        // Silently fail for expected errors
        if (!_isExpectedError(backendError)) {
          AppLogger.error('Unexpected backend API error', backendError);
        }
      }
      
      // Fallback to direct ERPNext API
      final response = await _erpNextDio.get('/api/resource/Student');
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> studentsData = response.data['data'] ?? [];
        return studentsData.map((studentJson) => _parseUserFromERPNext(studentJson, 'student')).toList();
      }
      
      // Fallback to mock data if APIs are not available
      return _getMockStudents();
    } catch (e) {
      AppLogger.error('Error fetching students', e);
      return _getMockStudents();
    }
  }
  
  Future<List<User>> fetchInstructors() async {
    try {
      // First try to fetch ALL users from backend API and filter locally
      try {
        final backendResponse = await _backendDio.get('/api/users');
        if (backendResponse.statusCode == 200 && backendResponse.data != null) {
          final List<dynamic> allUsersData = backendResponse.data is List 
              ? backendResponse.data 
              : backendResponse.data['data'] ?? [];
          
          // Filter for instructors based on role field
          final instructorsData = allUsersData.where((user) {
            final role = user['role']?.toString().toLowerCase() ?? '';
            return role == 'instructor';
          }).toList();
          
          AppLogger.info('👨‍🏫 Filtered ${instructorsData.length} instructors from ${allUsersData.length} total users');
          return instructorsData.map((instructorJson) => _parseUserFromBackend(instructorJson, 'instructor')).toList();
        }
      } catch (backendError) {
        // Silently fail for expected errors
        if (!_isExpectedError(backendError)) {
          AppLogger.error('Unexpected backend API error', backendError);
        }
      }
      
      // Fallback to direct ERPNext API
      final response = await _erpNextDio.get('/api/resource/Instructor');
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> instructorsData = response.data['data'] ?? [];
        return instructorsData.map((instructorJson) => _parseUserFromERPNext(instructorJson, 'instructor')).toList();
      }
      
      // Fallback to mock data if APIs are not available
      return _getMockInstructors();
    } catch (e) {
      AppLogger.error('Error fetching instructors', e);
      return _getMockInstructors();
    }
  }
  
  Future<List<User>> fetchAllUsers() async {
    try {
      // Fetch ALL users from backend API without filtering
      try {
        final backendResponse = await _backendDio.get('/api/users');
        if (backendResponse.statusCode == 200 && backendResponse.data != null) {
          final List<dynamic> allUsersData = backendResponse.data is List 
              ? backendResponse.data 
              : backendResponse.data['data'] ?? [];
          
          AppLogger.info('👥 Fetched ${allUsersData.length} total users from backend');
          
          // Parse all users with their correct roles
          return allUsersData.map((userJson) {
            final role = userJson['role']?.toString().toLowerCase() ?? 'student';
            // Use role as is - only instructor, student, admin allowed
            return _parseUserFromBackend(userJson, role);
          }).toList();
        }
      } catch (backendError) {
        // Silently fail for expected errors
        if (!_isExpectedError(backendError)) {
          AppLogger.error('Unexpected backend API error', backendError);
        }
      }
      
      // Fallback to combining mock data if APIs are not available
      final students = await fetchStudents();
      final instructors = await fetchInstructors();
      final mockAdmin = User(
        id: 'admin-1',
        email: 'admin@innovorex.ai',
        name: 'System Admin',
        role: 'admin',
        password: 'Innovorex@123',
      );
      
      return [...students, ...instructors, mockAdmin];
    } catch (e) {
      AppLogger.error('Error fetching all users', e);
      // Return empty list on error
      return [];
    }
  }
  
  Future<bool> syncWithERPNext() async {
    try {
      // Try to sync via backend API first
      try {
        final backendResponse = await _backendDio.post('${AppConstants.erpNextApiEndpoint}/sync');
        if (backendResponse.statusCode == 200) {
          return true;
        }
      } catch (backendError) {
        // Silently fail for expected errors
        if (!_isExpectedError(backendError)) {
          AppLogger.error('Unexpected backend sync error', backendError);
        }
      }
      
      // Fallback to direct ERPNext API sync
      final studentsResponse = await _erpNextDio.get('/api/resource/Student');
      final instructorsResponse = await _erpNextDio.get('/api/resource/Instructor');
      
      return studentsResponse.statusCode == 200 && instructorsResponse.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error syncing with ERPNext', e);
      return false;
    }
  }
  
  Future<Map<String, dynamic>> getERPNextStatus() async {
    try {
      // Check backend API status first
      try {
        final backendResponse = await _backendDio.get('${AppConstants.erpNextApiEndpoint}/status');
        if (backendResponse.statusCode == 200) {
          return backendResponse.data;
        }
      } catch (backendError) {
        // Silently fail for expected errors
        if (!_isExpectedError(backendError)) {
          AppLogger.error('Unexpected backend status error', backendError);
        }
      }
      
      // Fallback to direct ERPNext status check
      final response = await _erpNextDio.get('/api/method/frappe.utils.response.ping');
      if (response.statusCode == 200) {
        // Get additional info
        final studentsCount = await _getResourceCount('Student');
        final instructorsCount = await _getResourceCount('Instructor');
        
        return {
          'connected': true,
          'lastSync': DateTime.now(),
          'totalStudents': studentsCount,
          'totalInstructors': instructorsCount,
          'source': 'direct_erpnext',
        };
      }
      
      throw Exception('ERPNext not accessible');
    } catch (e) {
      return {
        'connected': false,
        'error': e.toString(),
      };
    }
  }
  
  Future<int> _getResourceCount(String resourceType) async {
    try {
      final response = await _erpNextDio.get('/api/resource/$resourceType?fields=["name"]&limit_page_length=1');
      return response.data['data']?.length ?? 0;
    } catch (e) {
      return 0;
    }
  }
  
  User _parseUserFromBackend(Map<String, dynamic> data, String role) {
    // Parse class subjects from either format
    List<ClassSubject>? classSubjects;
    if (role == 'instructor') {
      // Try multiple field names that backend might use
      final classSubjectsData = data['class_subjects'] ?? 
                                data['assigned_class_subjects'] ?? 
                                data['assignedClassSubjects'];
      classSubjects = _parseClassSubjects(classSubjectsData);
    }
    
    return User(
      id: data['id']?.toString() ?? data['username'] ?? '',
      email: data['email'] ?? '',
      name: data['full_name'] ?? data['name'] ?? data['username'] ?? 'Unknown',
      role: _mapBackendRole(data['role'] ?? role),
      assignedClass: role == 'student' ? (data['assigned_class'] ?? 'Grade 10-A') : null,
      assignedClassSubjects: classSubjects,
      assignedSubjects: role == 'student' ? _parseStringList(data['subjects'] ?? data['assigned_subjects']) : null,
    );
  }

  User _parseUserFromERPNext(Map<String, dynamic> data, String role) {
    return User(
      id: data['name'] ?? '',
      email: data['email'] ?? data['email_id'] ?? '',
      name: data['title'] ?? data['first_name'] ?? data['student_name'] ?? data['instructor_name'] ?? 'Unknown',
      role: role,
      assignedClass: role == 'student' ? (data['student_group'] ?? data['assigned_class'] ?? 'Class 10') : null,
      assignedClassSubjects: role == 'instructor' ? _parseClassSubjects(data['class_subjects']) : null,
      assignedSubjects: role == 'student' ? _parseStringList(data['subjects'] ?? data['assigned_subjects']) : null,
    );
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
  
  List<String> _parseStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value.cast<String>();
    if (value is String) return value.split(',').map((e) => e.trim()).toList();
    return [];
  }
  
  List<ClassSubject>? _parseClassSubjects(dynamic data) {
    if (data == null) return null;
    if (data is List) {
      return data.map((item) => ClassSubject.fromJson(item)).toList();
    }
    return null;
  }
  
  List<User> _getMockStudents() {
    return [
      User(
        id: 'student_001',
        email: 'john.doe@school.edu',
        name: 'John Doe',
        role: 'student',
        assignedClass: 'Class 10',
        assignedSubjects: ['Mathematics', 'Science', 'English'],
      ),
      User(
        id: 'student_002',
        email: 'jane.smith@school.edu',
        name: 'Jane Smith',
        role: 'student',
        assignedClass: 'Class 12',
        assignedSubjects: ['Mathematics', 'Physics', 'Chemistry'],
      ),
      User(
        id: 'student_003',
        email: 'bob.wilson@school.edu',
        name: 'Bob Wilson',
        role: 'student',
        assignedClass: 'Class 10',
        assignedSubjects: ['Mathematics', 'Science', 'English'],
      ),
    ];
  }
  
  List<User> _getMockInstructors() {
    return [
      User(
        id: 'instructor_001',
        email: 'prof.johnson@school.edu',
        name: 'Prof. Johnson',
        role: 'instructor',
        assignedClassSubjects: [
          ClassSubject(className: 'Class 10', subjects: ['Mathematics']),
          ClassSubject(className: 'Class 12', subjects: ['Mathematics']),
        ],
      ),
      User(
        id: 'instructor_002',
        email: 'dr.williams@school.edu',
        name: 'Dr. Williams',
        role: 'instructor',
        assignedClassSubjects: [
          ClassSubject(className: 'Class 10', subjects: ['Physics']),
          ClassSubject(className: 'Class 12', subjects: ['Physics']),
        ],
      ),
    ];
  }

  Future<bool> testConnection(ERPNextConnection connection) async {
    try {
      // Create a temporary Dio instance for testing
      final testDio = Dio();
      testDio.options.baseUrl = connection.url;
      testDio.options.headers = {
        'Authorization': 'token ${connection.apiKey}:${connection.apiSecret}',
        'Content-Type': 'application/json',
      };
      testDio.options.connectTimeout = const Duration(seconds: 10);
      testDio.options.receiveTimeout = const Duration(seconds: 10);
      testDio.options.validateStatus = (status) => status != null && status < 500;

      // Test with a simple ping endpoint
      final response = await testDio.get('/api/method/frappe.utils.response.ping');
      
      // If we get 401, it means the server is reachable but credentials are wrong
      if (response.statusCode == 401) {
        AppLogger.warning('ERPNext connection test: Server reachable but authentication failed (401)');
        return false;
      }
      
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('ERPNext connection test failed', e);
      return false;
    }
  }

  Future<void> updateActiveConnection(ERPNextConnection connection) async {
    // Update the dio instances with new connection details
    _erpNextDio.options.baseUrl = connection.url;
    _erpNextDio.options.headers = {
      'Authorization': 'token ${connection.apiKey}:${connection.apiSecret}',
      'Content-Type': 'application/json',
    };
  }

  Future<List<Subject>> fetchSubjects() async {
    try {
      final response = await _backendDio.get('/api/subjects');
      if (response.statusCode == 200) {
        final List<dynamic> subjectsData = response.data;
        return subjectsData.map((json) => Subject.fromJson(json)).toList();
      }
    } catch (e) {
      AppLogger.error('Error fetching subjects', e);
    }
    return [];
  }

  Future<List<SchoolClass>> fetchClasses() async {
    try {
      final response = await _backendDio.get('/api/classes');
      if (response.statusCode == 200) {
        final List<dynamic> classesData = response.data;
        return classesData.map((json) => SchoolClass.fromJson(json)).toList();
      }
    } catch (e) {
      AppLogger.error('Error fetching classes', e);
    }
    return [];
  }
  
  /// Update user data on the backend (for persisting admin changes)
  Future<bool> updateUserOnBackend(User user) async {
    try {
      // Use role as is - backend should accept instructor
      String backendRole = user.role;
      
      // Prepare user data matching backend structure
      final Map<String, dynamic> userData = {
        'id': user.id,
        'email': user.email,
        'username': user.email, // Backend expects username
        'name': user.name,
        'full_name': user.name,
        'role': backendRole, // Use mapped role
        'password': user.password ?? 'Innovorex@123', // Include password for backend
      };
      
      // Add role-specific fields
      if (user.role == 'student') {
        if (user.assignedClass != null) {
          userData['assigned_class'] = user.assignedClass;
        }
        if (user.assignedSubjects != null) {
          userData['assigned_subjects'] = user.assignedSubjects;
        }
      } else if (user.role == 'instructor') {
        // Convert class subjects to backend format
        if (user.assignedClassSubjects != null) {
          userData['assigned_classes'] = user.assignedClassSubjects!.map((cs) => cs.className).toList();
          userData['assigned_subjects'] = user.assignedClassSubjects!.expand((cs) => cs.subjects).toSet().toList();
          userData['class_subjects'] = user.assignedClassSubjects!.map((cs) => {
            'class_name': cs.className,
            'subjects': cs.subjects,
          }).toList();
        }
      }
      
      AppLogger.debug('📤 Attempting backend user update:');
      AppLogger.debug('  Email: ${user.email}');
      AppLogger.debug('  Role: $backendRole');
      
      // Use PATCH for more forgiving updates and handle all status codes gracefully
      final response = await _backendDio.patch(
        '/api/users/${user.id}',
        data: userData,
        options: Options(
          validateStatus: (status) => true, // Accept any status to handle gracefully
        ),
      );
      
      AppLogger.debug('📥 Backend response: ${response.statusCode}');
      
      if (response.statusCode == 200 || response.statusCode == 201 || response.statusCode == 204) {
        AppLogger.success('✅ User successfully updated on backend: ${user.email}');
        return true;
      } else if (response.statusCode == 404) {
        // User doesn't exist, try creating instead
        AppLogger.warning('⚠️ User not found, attempting to create new user');
        final createResponse = await _backendDio.post(
          '/api/users',
          data: userData,
          options: Options(
            validateStatus: (status) => true, // Accept any status
          ),
        );
        if (createResponse.statusCode == 200 || createResponse.statusCode == 201) {
          AppLogger.success('✅ User created on backend: ${user.email}');
          return true;
        } else if (createResponse.statusCode == 409) {
          AppLogger.info('User already exists on backend');
          return false;
        }
      } else if (response.statusCode == 500) {
        AppLogger.info('Server error (500) - using fallback data');
        // Don't treat as complete failure, just use local persistence
        return false;
      } else {
        AppLogger.warning('Backend returned status ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.error('❌ Failed to update user on backend', e);
      if (e is DioException) {
        AppLogger.debug('  Error type: ${e.type}');
        AppLogger.debug('  Error message: ${e.message}');
        AppLogger.debug('  Response: ${e.response?.data}');
      }
    }
    return false;
  }
}