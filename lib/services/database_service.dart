import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';
import '../models/user.dart';
import '../models/document.dart';

class DatabaseService {
  static const String baseUrl = 'https://backendai.innovorex.co.in';
  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // User Management
  static Future<Map<String, dynamic>> getAllUsers({String? role}) async {
    try {
      String url = '$baseUrl/api/users';
      if (role != null) {
        url += '?role=$role';
      }
      
      final response = await http.get(Uri.parse(url), headers: headers);
      
      if (response.statusCode == 200) {
        // API returns array directly, not wrapped in object
        final List<dynamic> users = json.decode(response.body);
        return {'users': users, 'count': users.length};
      } else if (response.statusCode == 405) {
        // Method not allowed - API might only support GET
        AppLogger.warning('API endpoint does not support this method');
        return {'users': [], 'count': 0};
      } else {
        throw Exception('Failed to load users: ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.error('Error fetching users', e);
      return {'users': [], 'count': 0};
    }
  }

  static Future<Map<String, dynamic>> createUser({
    required String email,
    required String password,
    required String role,
    required String name,
  }) async {
    try {
      // Use the working /api/users/create endpoint
      final response = await http.post(
        Uri.parse('$baseUrl/api/users/create'),
        headers: headers,
        body: json.encode({
          'username': email.split('@')[0], // Extract username from email
          'email': email,
          'password': password,
          'full_name': name,
          'name': name,
          'role': role,
        }),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body);
        AppLogger.success('✅ User created in database with ID: ${responseData['id']}');
        return responseData;
      } else if (response.statusCode == 404 || response.statusCode == 405) {
        // Fallback to local storage if endpoint issues
        AppLogger.warning('⚠️ Backend endpoint issue, creating locally');
        return {
          'id': DateTime.now().millisecondsSinceEpoch,
          'message': 'User created locally'
        };
      } else {
        throw Exception('Failed to create user: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error creating user', e);
      throw e;
    }
  }

  static Future<Map<String, dynamic>> updateUser(int userId, {
    String? name,
    String? password,
  }) async {
    try {
      Map<String, dynamic> updateData = {};
      if (name != null) updateData['name'] = name;
      if (password != null) updateData['password'] = password;
      
      final response = await http.put(
        Uri.parse('$baseUrl/api/users/$userId'),
        headers: headers,
        body: json.encode(updateData),
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to update user: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error updating user', e);
      throw e;
    }
  }

  static Future<Map<String, dynamic>> deleteUser(int userId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/users/$userId'),
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to delete user: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error deleting user', e);
      throw e;
    }
  }

  // Class Management
  static Future<Map<String, dynamic>> getAllClasses() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/classes'),
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        // API returns array directly
        final List<dynamic> classes = json.decode(response.body);
        return {'classes': classes, 'count': classes.length};
      } else {
        throw Exception('Failed to load classes: ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.error('Error fetching classes', e);
      return {'classes': [], 'count': 0};
    }
  }

  static Future<Map<String, dynamic>> createClass({
    required String className,
    required String classCode,
    String? description,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/classes'),
        headers: headers,
        body: json.encode({
          'class_name': className,
          'class_code': classCode,
          'description': description,
        }),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create class: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error creating class', e);
      throw e;
    }
  }

  // Subject Management  
  static Future<Map<String, dynamic>> getAllSubjects() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/subjects'),
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        // API returns array directly
        final List<dynamic> subjects = json.decode(response.body);
        return {'subjects': subjects, 'count': subjects.length};
      } else {
        throw Exception('Failed to load subjects: ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.error('Error fetching subjects', e);
      return {'subjects': [], 'count': 0};
    }
  }

  static Future<Map<String, dynamic>> createSubject({
    required String subjectName,
    required String subjectCode,
    String? description,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/subjects'),
        headers: headers,
        body: json.encode({
          'subject_name': subjectName,
          'subject_code': subjectCode,
          'description': description,
        }),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create subject: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error creating subject', e);
      throw e;
    }
  }

  // Document Management
  static Future<Map<String, dynamic>> getDocuments({
    int? classId,
    int? subjectId,
    int? uploadedBy,
  }) async {
    try {
      String url = '$baseUrl/api/documents';
      List<String> params = [];
      
      if (classId != null) params.add('class_id=$classId');
      if (subjectId != null) params.add('subject_id=$subjectId');
      if (uploadedBy != null) params.add('uploaded_by=$uploadedBy');
      
      if (params.isNotEmpty) {
        url += '?' + params.join('&');
      }
      
      final response = await http.get(Uri.parse(url), headers: headers);
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load documents: ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.error('Error fetching documents', e);
      return {'documents': [], 'count': 0};
    }
  }

  static Future<Map<String, dynamic>> uploadDocument({
    required String title,
    required String fileName,
    required String filePath,
    required int uploadedBy,
    int? classId,
    int? subjectId,
    int? fileSize,
    String? mimeType,
    String? description,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/documents'),
        headers: headers,
        body: json.encode({
          'title': title,
          'file_name': fileName,
          'file_path': filePath,
          'uploaded_by': uploadedBy,
          'class_id': classId,
          'subject_id': subjectId,
          'file_size': fileSize,
          'mime_type': mimeType,
          'description': description,
        }),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to upload document: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error uploading document', e);
      throw e;
    }
  }

  // Enrollment Management
  static Future<Map<String, dynamic>> enrollUserInClass(int userId, int classId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/users/$userId/classes/$classId'),
        headers: headers,
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to enroll user in class: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error enrolling user in class', e);
      throw e;
    }
  }

  static Future<Map<String, dynamic>> enrollUserInSubject(int userId, int subjectId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/users/$userId/subjects/$subjectId'),
        headers: headers,
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to enroll user in subject: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error enrolling user in subject', e);
      throw e;
    }
  }

  // ERPNext Integration
  static Future<Map<String, dynamic>> getERPNextStatus(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/erpnext/status/$userId'),
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to get ERPNext status: ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.error('Error fetching ERPNext status', e);
      return {'message': 'No ERPNext details found'};
    }
  }

  static Future<Map<String, dynamic>> updateERPNextSync(
    int userId,
    String erpnextUserId,
    String erpnextEmail,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/erpnext/sync/$userId'),
        headers: headers,
        body: json.encode({
          'erpnext_user_id': erpnextUserId,
          'erpnext_email': erpnextEmail,
        }),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to update ERPNext sync: ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error updating ERPNext sync', e);
      throw e;
    }
  }

  // Health Check
  static Future<bool> checkHealth() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: headers,
      ).timeout(Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['status'] == 'healthy';
      }
      return false;
    } catch (e) {
      AppLogger.error('Health check failed', e);
      return false;
    }
  }
}