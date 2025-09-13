import 'dart:typed_data';
import 'dart:convert' show utf8;
import 'package:dio/dio.dart';
import '../models/document.dart';
import '../config/constants.dart';
import '../utils/logger.dart';

class KnowledgeBaseService {
  static final List<Document> _documents = [];
  static final Dio _dio = Dio();
  
  static void init() {
    _dio.options.baseUrl = AppConstants.backendBaseUrl;
    _dio.options.headers = {
      'Content-Type': 'application/json',
    };
  }
  
  static void setAuthToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }
  
  static List<Document> get allDocuments => _documents;
  
  static List<Document> getDocumentsByClass(String className) {
    return _documents.where((doc) => doc.className == className).toList();
  }
  
  static List<Document> getDocumentsBySubject(String subject) {
    return _documents.where((doc) => doc.subject == subject).toList();
  }
  
  static List<Document> getDocumentsByClassAndSubject(String className, String subject) {
    return _documents.where((doc) => 
      doc.className == className && doc.subject == subject
    ).toList();
  }
  
  static List<Document> getDocumentsByUploader(String uploaderId) {
    return _documents.where((doc) => doc.uploadedBy == uploaderId).toList();
  }
  
  static Future<List<Document>> fetchDocuments({String? subjectId, String? classId}) async {
    try {
      // Use the backend documents API endpoint which requires subject_id
      String endpoint = '/api/documents';
      final queryParams = <String, dynamic>{};
      
      // Backend requires subject_id, so use a default one if none provided
      if (subjectId != null) {
        queryParams['subject_id'] = subjectId;
      } else {
        // Default to Mathematics subject (id: 1)
        queryParams['subject_id'] = '1';
      }
      
      if (classId != null) {
        queryParams['class_id'] = classId;
      }
      
      final response = await _dio.get(endpoint, queryParameters: queryParams);
      
      if (response.statusCode == 200) {
        final responseData = response.data;
        List<dynamic> docsData = [];
        
        // Handle different response formats
        if (responseData is Map) {
          docsData = responseData['documents'] ?? [];
        } else if (responseData is List) {
          docsData = responseData;
        }
        
        _documents.clear();
        _documents.addAll(docsData.where((doc) => doc is Map).map((doc) {
          final docMap = doc as Map<String, dynamic>;
          return Document(
            id: (docMap['id'] ?? '').toString(),
            title: docMap['name'] ?? docMap['title'] ?? 'Untitled',
            description: docMap['description'] ?? '',
            uploadedBy: docMap['uploaded_by'] ?? docMap['uploadedBy'] ?? '',
            uploadedByName: docMap['uploaded_by_name'] ?? docMap['uploadedByName'] ?? 'Unknown',
            uploadedAt: DateTime.tryParse(docMap['upload_date'] ?? docMap['uploadedAt'] ?? '') ?? DateTime.now(),
            fileUrl: docMap['file_url'] ?? docMap['fileUrl'] ?? '',
            fileType: docMap['type'] ?? docMap['fileType'] ?? 'pdf',
            fileSize: docMap['size'] ?? docMap['fileSize'] ?? 0,
            className: docMap['class'] ?? docMap['className'] ?? '',
            subject: docMap['subject'] ?? '',
            tags: List<String>.from(docMap['tags'] ?? []),
            fileContent: null,
          );
        }).toList());
        return _documents;
      }
    } catch (e) {
      AppLogger.error('Error fetching documents from backend', e);
    }
    
    // Fallback to local data
    initializeSampleData();
    return _documents;
  }
  
  static Future<Document?> addDocument({
    required String title,
    required String description,
    required String uploadedBy,
    required String uploadedByName,
    required String className,
    required String subject,
    required String fileType,
    required Uint8List fileContent,
    required int fileSize,
    List<String> tags = const [],
  }) async {
    try {
      // Try to upload to backend using the knowledge/upload endpoint
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          fileContent,
          filename: '$title.$fileType',
        ),
        'title': title,
        'subject_id': 1, // Default to Mathematics subject (as integer)
        'uploaded_by_id': 1, // Default admin user ID for now
      });
      
      final response = await _dio.post(
        '/api/knowledge/upload',
        data: formData,
        options: Options(
          headers: {
            'Content-Type': 'multipart/form-data',
          },
        ),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Refresh documents list
        await fetchDocuments();
        // Return the newly created document
        if (response.data != null && response.data['document'] != null) {
          return Document.fromJson(response.data['document']);
        }
        return _documents.lastOrNull;
      }
    } catch (e) {
      AppLogger.error('Error uploading document to backend', e);
    }
    
    // Fallback to local storage
    final document = Document(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      description: description,
      uploadedBy: uploadedBy,
      uploadedByName: uploadedByName,
      uploadedAt: DateTime.now(),
      fileUrl: 'local://document_${DateTime.now().millisecondsSinceEpoch}',
      fileType: fileType,
      fileSize: fileSize,
      className: className,
      subject: subject,
      tags: tags,
      fileContent: fileContent,
    );
    
    _documents.add(document);
    await Future.delayed(const Duration(milliseconds: 500));
    return document;
  }
  
  static void updateDocument(Document document) {
    final index = _documents.indexWhere((d) => d.id == document.id);
    if (index != -1) {
      _documents[index] = document;
    } else {
      _documents.add(document);
    }
  }
  
  static Future<void> deleteDocument(String documentId) async {
    try {
      // Try to delete from backend
      final response = await _dio.delete('/api/knowledge/$documentId');
      if (response.statusCode == 200 || response.statusCode == 204) {
        _documents.removeWhere((doc) => doc.id == documentId);
        return;
      }
    } catch (e) {
      AppLogger.error('Error deleting document from backend', e);
    }
    
    // Fallback to local deletion
    _documents.removeWhere((doc) => doc.id == documentId);
    await Future.delayed(const Duration(milliseconds: 500));
  }
  
  static Document? getDocumentById(String id) {
    try {
      return _documents.firstWhere((doc) => doc.id == id);
    } catch (e) {
      return null;
    }
  }
  
  static void initializeSampleData() {
    if (_documents.isEmpty) {
      _documents.addAll([
        Document(
          id: '1',
          title: 'Introduction to Calculus',
          description: 'Basic concepts of differential and integral calculus',
          uploadedBy: 'instructor@innovorex.ai',
          uploadedByName: 'Instructor User',
          uploadedAt: DateTime.now().subtract(const Duration(days: 5)),
          fileUrl: 'local://sample1.pdf',
          fileType: 'pdf',
          fileSize: 2048000,
          className: 'Class 12',
          subject: 'Mathematics',
          tags: ['calculus', 'mathematics', 'derivatives'],
          fileContent: Uint8List.fromList(utf8.encode(
            '''Introduction to Calculus

Calculus is a branch of mathematics that deals with continuous change.

1. Differential Calculus:
   - Derivatives
   - Rates of change
   - Slopes of curves

2. Integral Calculus:
   - Areas under curves
   - Accumulation
   - Anti-derivatives

3. Applications:
   - Physics: Motion, forces
   - Economics: Optimization
   - Engineering: Design'''
          )),
        ),
        Document(
          id: '2',
          title: 'Newton\'s Laws of Motion',
          description: 'Understanding the three fundamental laws of classical mechanics',
          uploadedBy: 'instructor@innovorex.ai',
          uploadedByName: 'Instructor User',
          uploadedAt: DateTime.now().subtract(const Duration(days: 3)),
          fileUrl: 'local://sample2.pdf',
          fileType: 'pdf',
          fileSize: 1536000,
          className: 'Class 10',
          subject: 'Physics',
          tags: ['physics', 'mechanics', 'newton'],
          fileContent: Uint8List.fromList(utf8.encode(
            '''Newton's Laws of Motion

1. First Law (Law of Inertia):
   An object at rest stays at rest and an object in motion stays in motion unless acted upon by an external force.

2. Second Law:
   F = ma (Force equals mass times acceleration)
   The acceleration of an object is directly proportional to the net force and inversely proportional to its mass.

3. Third Law:
   For every action, there is an equal and opposite reaction.

Applications:
- Vehicle safety systems
- Rocket propulsion
- Sports physics'''
          )),
        ),
      ]);
    }
  }
}