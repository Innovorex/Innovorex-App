import 'package:dio/dio.dart';
import '../config/constants.dart';
import '../utils/logger.dart';

class EnrollmentService {
  final Dio _dio = Dio();
  
  EnrollmentService() {
    _dio.options.baseUrl = AppConstants.backendBaseUrl;
    _dio.options.headers = {
      'Content-Type': 'application/json',
    };
  }
  
  // Student Enrollment Management
  Future<bool> enrollStudent({
    required String studentId,
    required String classId,
    List<String>? subjects,
  }) async {
    try {
      final response = await _dio.post('/api/enrollments/enroll', data: {
        'student_id': studentId,
        'class_id': classId,
        'subjects': subjects,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error enrolling student', e);
      return false;
    }
  }
  
  Future<bool> bulkEnrollStudents({
    required List<String> studentIds,
    required String classId,
    List<String>? subjects,
  }) async {
    try {
      final response = await _dio.post('/api/enrollments/bulk-enroll', data: {
        'student_ids': studentIds,
        'class_id': classId,
        'subjects': subjects,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error bulk enrolling students', e);
      return false;
    }
  }
  
  Future<bool> unenrollStudent({
    required String studentId,
    required String classId,
  }) async {
    try {
      final response = await _dio.delete('/api/enrollments/unenroll', data: {
        'student_id': studentId,
        'class_id': classId,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error unenrolling student', e);
      return false;
    }
  }
  
  // Instructor Assignment Management
  Future<bool> assignInstructor({
    required String instructorId,
    required String subjectId,
    String? classId,
  }) async {
    try {
      final response = await _dio.post('/api/assignments/instructor/assign', data: {
        'instructor_id': instructorId,
        'subject_id': subjectId,
        'class_id': classId,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error assigning instructor', e);
      return false;
    }
  }
  
  Future<bool> assignInstructorBulk({
    required String instructorId,
    required List<Map<String, String>> assignments,
  }) async {
    try {
      final response = await _dio.post('/api/assignments/instructor/assign-bulk', data: {
        'instructor_id': instructorId,
        'assignments': assignments,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error bulk assigning instructor', e);
      return false;
    }
  }
  
  Future<bool> unassignInstructor({
    required String instructorId,
    required String subjectId,
    String? classId,
  }) async {
    try {
      final response = await _dio.delete('/api/assignments/instructor/unassign', data: {
        'instructor_id': instructorId,
        'subject_id': subjectId,
        'class_id': classId,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error unassigning instructor', e);
      return false;
    }
  }
  
  // Class-Subject Management
  Future<bool> linkSubjectToClass({
    required String classId,
    required String subjectId,
  }) async {
    try {
      final response = await _dio.post('/api/assignments/link/class-subject', data: {
        'class_id': classId,
        'subject_id': subjectId,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error linking subject to class', e);
      return false;
    }
  }
  
  Future<bool> unlinkSubjectFromClass({
    required String classId,
    required String subjectId,
  }) async {
    try {
      final response = await _dio.delete('/api/assignments/link/class-subject', data: {
        'class_id': classId,
        'subject_id': subjectId,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error unlinking subject from class', e);
      return false;
    }
  }
  
  // Data Fetching Methods
  Future<List<dynamic>> getClassStudents(String classId) async {
    try {
      final response = await _dio.get('/api/enrollments/class/$classId/students');
      if (response.statusCode == 200) {
        return response.data ?? [];
      }
    } catch (e) {
      AppLogger.error('Error fetching class students', e);
    }
    return [];
  }
  
  Future<List<dynamic>> getStudentClasses(String studentId) async {
    try {
      final response = await _dio.get('/api/enrollments/student/$studentId/classes');
      if (response.statusCode == 200) {
        return response.data ?? [];
      }
    } catch (e) {
      AppLogger.error('Error fetching student classes', e);
    }
    return [];
  }
  
  Future<List<dynamic>> getInstructorClasses(String instructorId) async {
    try {
      final response = await _dio.get('/api/enrollments/instructor/$instructorId/classes');
      if (response.statusCode == 200) {
        return response.data ?? [];
      }
    } catch (e) {
      AppLogger.error('Error fetching instructor classes', e);
    }
    return [];
  }
  
  Future<List<dynamic>> getInstructorSubjects(String instructorId) async {
    try {
      final response = await _dio.get('/api/enrollments/instructor/$instructorId/subjects');
      if (response.statusCode == 200) {
        return response.data ?? [];
      }
    } catch (e) {
      AppLogger.error('Error fetching instructor subjects', e);
    }
    return [];
  }
  
  Future<List<dynamic>> getSubjectInstructors(String subjectId) async {
    try {
      final response = await _dio.get('/api/enrollments/subject/$subjectId/instructors');
      if (response.statusCode == 200) {
        return response.data ?? [];
      }
    } catch (e) {
      AppLogger.error('Error fetching subject instructors', e);
    }
    return [];
  }
  
  Future<List<dynamic>> getClassSubjects(String classId) async {
    try {
      final response = await _dio.get('/api/assignments/class/$classId/subjects');
      if (response.statusCode == 200) {
        return response.data ?? [];
      }
    } catch (e) {
      AppLogger.error('Error fetching class subjects', e);
    }
    return [];
  }
  
  Future<List<dynamic>> getSubjectClasses(String subjectId) async {
    try {
      final response = await _dio.get('/api/assignments/subject/$subjectId/classes');
      if (response.statusCode == 200) {
        return response.data ?? [];
      }
    } catch (e) {
      AppLogger.error('Error fetching subject classes', e);
    }
    return [];
  }
  
  Future<Map<String, dynamic>> getClassSummary(String classId) async {
    try {
      final response = await _dio.get('/api/assignments/summary/class/$classId');
      if (response.statusCode == 200) {
        return response.data ?? {};
      }
    } catch (e) {
      AppLogger.error('Error fetching class summary', e);
    }
    return {};
  }
  
  Future<Map<String, dynamic>> getInstructorSummary(String instructorId) async {
    try {
      final response = await _dio.get('/api/assignments/summary/instructor/$instructorId');
      if (response.statusCode == 200) {
        return response.data ?? {};
      }
    } catch (e) {
      AppLogger.error('Error fetching instructor summary', e);
    }
    return {};
  }
  
  Future<Map<String, dynamic>> getDashboardData() async {
    try {
      final response = await _dio.get('/api/enrollments/my-dashboard');
      if (response.statusCode == 200) {
        return response.data ?? {};
      }
    } catch (e) {
      AppLogger.error('Error fetching dashboard data', e);
    }
    return {};
  }
  
  // Class and Subject Creation
  Future<bool> createClass({
    required String name,
    String? description,
  }) async {
    try {
      final response = await _dio.post('/api/classes/create', data: {
        'name': name,
        'description': description,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error creating class', e);
      return false;
    }
  }
  
  Future<bool> createSubject({
    required String name,
    String? description,
    String? code,
  }) async {
    try {
      final response = await _dio.post('/api/assignments/subjects/create', data: {
        'name': name,
        'description': description,
        'code': code,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error creating subject', e);
      return false;
    }
  }
  
  Future<bool> updateSubject({
    required String subjectId,
    String? name,
    String? description,
    String? code,
  }) async {
    try {
      final response = await _dio.put('/api/assignments/subjects/$subjectId', data: {
        'name': name,
        'description': description,
        'code': code,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error updating subject', e);
      return false;
    }
  }
  
  // Batch Operations
  Future<bool> editClassSubjects({
    required String classId,
    required List<String> subjectIds,
  }) async {
    try {
      final response = await _dio.put('/api/assignments/edit/class-subjects/$classId', data: {
        'subject_ids': subjectIds,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error editing class subjects', e);
      return false;
    }
  }
  
  Future<bool> editInstructorAssignment({
    required String instructorId,
    required String oldSubjectId,
    required String newSubjectId,
    String? classId,
  }) async {
    try {
      final response = await _dio.put('/api/assignments/edit/instructor-assignment', data: {
        'instructor_id': instructorId,
        'old_subject_id': oldSubjectId,
        'new_subject_id': newSubjectId,
        'class_id': classId,
      });
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('Error editing instructor assignment', e);
      return false;
    }
  }
  
  // Set authorization token for authenticated requests
  void setAuthToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }
}