import 'dart:convert';
import 'package:dio/dio.dart';
import '../config/constants.dart';
import '../models/chat_message.dart';
import '../models/document.dart';
import 'innovorex_ai_service.dart';

class LLMService {
  final Dio _dio = Dio();
  final InnovorexAIService _innovorexService = InnovorexAIService();
  List<Document> _contextDocuments = [];
  String _documentContext = '';
  bool _useInnovorexBackend = true; // Flag to switch between backends

  LLMService() {
    // OpenRouter configuration (fallback)
    _dio.options.baseUrl = AppConstants.openRouterBaseUrl;
    _dio.options.headers = {
      'Authorization': 'Bearer ${AppConstants.openRouterApiKey}',
      'HTTP-Referer': 'https://innovorex.ai',
      'Content-Type': 'application/json',
    };
    
    // Add error interceptor for better error handling
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException error, ErrorInterceptorHandler handler) {
          // Handle common HTTP errors silently to prevent console spam
          if (error.response?.statusCode == 401) {
            print('LLM API: Unauthorized access - check API key');
          } else if (error.response?.statusCode == 429) {
            print('LLM API: Rate limit exceeded - please try again later');
          } else if (error.response?.statusCode == 500) {
            print('LLM API: Server error - using fallback response');
          } else if (error.type == DioExceptionType.connectionTimeout ||
                     error.type == DioExceptionType.receiveTimeout ||
                     error.type == DioExceptionType.sendTimeout) {
            print('LLM API: Timeout - using fallback response');
          } else if (error.type == DioExceptionType.connectionError) {
            print('LLM API: Connection error - using fallback response');
          }
          
          // Pass the error to the handler
          handler.next(error);
        },
      ),
    );
  }

  void setDocumentContext(List<Document> documents) {
    _contextDocuments = documents;
    _buildDocumentContext();
    // Also set context for Innovorex service
    _innovorexService.setContextDocuments(documents);
  }

  void _buildDocumentContext() {
    final buffer = StringBuffer();
    buffer.writeln('Available Documents:');
    
    for (final doc in _contextDocuments) {
      buffer.writeln('\n---');
      buffer.writeln('Title: ${doc.title}');
      buffer.writeln('Subject: ${doc.subject}');
      buffer.writeln('Class: ${doc.className}');
      buffer.writeln('Description: ${doc.description}');
      if (doc.fileContent != null) {
        final content = utf8.decode(doc.fileContent!);
        buffer.writeln('Content: $content');
      }
      buffer.writeln('---');
    }
    
    _documentContext = buffer.toString();
  }

  Future<ChatMessage> sendMessage(String message) async {
    // Try Innovorex backend first
    if (_useInnovorexBackend) {
      try {
        print('🚀 Using Innovorex AI backend: ${AppConstants.frontendBaseUrl}');
        final response = await _innovorexService.sendMessage(message, []);
        
        return ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content: response,
          isUser: false,
          timestamp: DateTime.now(),
          documentContext: _contextDocuments.isNotEmpty 
              ? _contextDocuments.map((d) => d.title).join(', ')
              : null,
        );
      } catch (e) {
        print('❌ Innovorex backend failed, falling back to OpenRouter: $e');
        // Fall back to OpenRouter if Innovorex fails
      }
    }

    // Fallback to OpenRouter
    try {
      print('🔄 Using OpenRouter fallback');
      final systemPrompt = '''
You are an AI assistant for Innovorex AI educational platform. 
You must ONLY answer questions based on the provided document context. 
If the question is outside the scope of the provided documents, politely inform the user that you can only answer questions related to the available materials.

Document Context:
$_documentContext

Important Rules:
1. Only provide information from the documents above
2. If asked about something not in the documents, say "I can only provide information from the available course materials."
3. Be helpful and educational in your responses
4. Keep answers concise and relevant
''';

      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': AppConstants.llmModel,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': message},
          ],
          'temperature': 0.7,
          'max_tokens': 1000,
        },
      );

      final content = response.data['choices'][0]['message']['content'];
      
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: content,
        isUser: false,
        timestamp: DateTime.now(),
        documentContext: _contextDocuments.isNotEmpty 
            ? _contextDocuments.map((d) => d.title).join(', ')
            : null,
      );
    } catch (e) {
      String errorMessage = 'Sorry, I encountered an error processing your request. Please try again.';
      
      if (e is DioException) {
        if (e.response?.statusCode == 401) {
          errorMessage = 'API access error. Please contact your administrator.';
        } else if (e.response?.statusCode == 429) {
          errorMessage = 'Too many requests. Please wait a moment and try again.';
        } else if (e.response?.statusCode == 500) {
          errorMessage = 'The AI service is temporarily unavailable. Please try again later.';
        } else if (e.type == DioExceptionType.connectionTimeout ||
                   e.type == DioExceptionType.receiveTimeout ||
                   e.type == DioExceptionType.sendTimeout) {
          errorMessage = 'Request timed out. Please check your connection and try again.';
        } else if (e.type == DioExceptionType.connectionError) {
          errorMessage = 'Connection error. Please check your internet connection.';
        }
      }
      
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: errorMessage,
        isUser: false,
        timestamp: DateTime.now(),
      );
    }
  }

  // Method to test both backends
  Future<Map<String, bool>> testBackends() async {
    final results = <String, bool>{};
    
    // Test Innovorex backend
    try {
      results['innovorex'] = await _innovorexService.testConnection();
    } catch (e) {
      results['innovorex'] = false;
    }
    
    // Test OpenRouter
    try {
      final response = await _dio.get('/models');
      results['openrouter'] = response.statusCode == 200;
    } catch (e) {
      results['openrouter'] = false;
    }
    
    return results;
  }

  void clearContext() {
    _contextDocuments = [];
    _documentContext = '';
  }
}