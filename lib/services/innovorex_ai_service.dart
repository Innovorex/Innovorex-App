import 'package:dio/dio.dart';
import '../config/constants.dart';
import '../models/chat_message.dart';
import '../models/document.dart';
import '../utils/logger.dart';

class InnovorexAIService {
  final Dio _dio = Dio();
  String _documentContext = '';

  InnovorexAIService() {
    _dio.options.baseUrl = AppConstants.frontendBaseUrl; // Use ai.innovorex.co.in
    _dio.options.headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 60);
    
    // Add error interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException error, ErrorInterceptorHandler handler) {
          if (error.response?.statusCode == 401) {
            AppLogger.warning('Innovorex API: Unauthorized access');
          } else if (error.response?.statusCode == 429) {
            AppLogger.warning('Innovorex API: Rate limit exceeded');
          } else if (error.response?.statusCode == 500) {
            AppLogger.warning('Innovorex API: Server error');
          } else if (error.type == DioExceptionType.connectionTimeout) {
            AppLogger.warning('Innovorex API: Connection timeout');
          } else if (error.type == DioExceptionType.receiveTimeout) {
            AppLogger.warning('Innovorex API: Response timeout');
          }
          handler.next(error);
        },
        onRequest: (options, handler) {
          AppLogger.debug('🚀 Innovorex API Request: ${options.method} ${options.uri}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          AppLogger.debug('✅ Innovorex API Response: ${response.statusCode}');
          handler.next(response);
        },
      ),
    );
  }

  void setContextDocuments(List<Document> documents) {
    _documentContext = _buildDocumentContext(documents);
  }

  String _buildDocumentContext(List<Document> documents) {
    if (documents.isEmpty) return '';
    
    final buffer = StringBuffer();
    buffer.writeln('Context Documents:');
    
    for (final doc in documents) {
      buffer.writeln('Document: ${doc.title}');
      buffer.writeln('Subject: ${doc.subject}');
      buffer.writeln('Class: ${doc.className}');
      buffer.writeln('Description: ${doc.description}');
      if (doc.fileContent != null) {
        final content = String.fromCharCodes(doc.fileContent!);
        buffer.writeln('Content: ${content.length > 500 ? '${content.substring(0, 500)}...' : content}');
      }
      buffer.writeln('---');
    }
    
    return buffer.toString();
  }

  Future<String> sendMessage(String message, List<ChatMessage> chatHistory) async {
    try {
      // Build conversation context
      final conversation = chatHistory.map((msg) => {
        'role': msg.isUser ? 'user' : 'assistant',
        'content': msg.content,
      }).toList();

      // Add current message
      conversation.add({
        'role': 'user',
        'content': message,
      });

      final payload = {
        'messages': conversation,
        'context': _documentContext,
        'model': 'innovorex_ai', // Your custom model
        'temperature': 0.7,
        'max_tokens': 2000,
        'stream': false,
      };

      AppLogger.info('📤 Sending to Innovorex AI: ${AppConstants.frontendBaseUrl}${AppConstants.aiApiEndpoint}/chat');
      
      final response = await _dio.post(
        '${AppConstants.aiApiEndpoint}/chat',
        data: payload,
      );

      if (response.statusCode == 200) {
        final responseData = response.data;
        
        if (responseData is Map<String, dynamic>) {
          // Handle different possible response formats
          if (responseData.containsKey('response')) {
            return responseData['response'] as String;
          } else if (responseData.containsKey('message')) {
            return responseData['message'] as String;
          } else if (responseData.containsKey('content')) {
            return responseData['content'] as String;
          } else if (responseData.containsKey('text')) {
            return responseData['text'] as String;
          }
        } else if (responseData is String) {
          return responseData;
        }
        
        return 'Received response from AI service but format is unexpected.';
      }
      
      throw DioException(
        requestOptions: RequestOptions(path: '${AppConstants.aiApiEndpoint}/chat'),
        response: response,
        message: 'Unexpected response format',
      );
      
    } on DioException catch (e) {
      AppLogger.error('❌ Innovorex LLM Error: ${e.message}');
      
      if (e.response?.statusCode == 404) {
        return 'AI service endpoint not found. Please check server configuration.';
      } else if (e.response?.statusCode == 500) {
        return 'AI service is experiencing issues. Please try again later.';
      } else if (e.type == DioExceptionType.connectionTimeout) {
        return 'Connection to AI service timed out. Please check your internet connection.';
      } else if (e.type == DioExceptionType.receiveTimeout) {
        return 'AI service took too long to respond. Please try again.';
      } else {
        return 'Unable to connect to AI service. Please ensure the service is running at ${AppConstants.frontendBaseUrl}';
      }
      
    } catch (e) {
      AppLogger.error('❌ Unexpected error', e);
      return 'An unexpected error occurred while communicating with the AI service.';
    }
  }

  // Test connection to the backend
  Future<bool> testConnection() async {
    try {
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.error('❌ Innovorex backend connection test failed', e);
      return false;
    }
  }

  // Get AI service status
  Future<Map<String, dynamic>> getServiceStatus() async {
    try {
      final response = await _dio.get('${AppConstants.aiApiEndpoint}/status');
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return response.data;
      }
      return {'status': 'unknown', 'message': 'Invalid response format'};
    } catch (e) {
      return {'status': 'error', 'message': 'Failed to get service status: $e'};
    }
  }
}