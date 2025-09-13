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
  Document? _currentDocument;
  final bool _useInnovorexBackend = false; // Disabled until backend is properly configured
  final bool _useMockService = true; // Use mock service for testing without API key
  
  // Document-aware chat mode vs general chat mode
  bool get hasDocumentContext => _currentDocument != null;
  Document? get currentDocument => _currentDocument;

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
  
  void setCurrentDocument(Document document) {
    _currentDocument = document;
    _contextDocuments = [document];
    _buildDocumentContext();
    // Also set context for Innovorex service
    _innovorexService.setContextDocuments([document]);
  }
  
  void clearDocumentContext() {
    _currentDocument = null;
    _contextDocuments = [];
    _documentContext = '';
    _innovorexService.setContextDocuments([]);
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

  // Document-specific chat - only answers questions from the selected document
  Future<ChatMessage> sendDocumentMessage(String message) async {
    if (_currentDocument == null) {
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: 'Please select a document first to start learning and asking questions about it.',
        isUser: false,
        timestamp: DateTime.now(),
      );
    }
    
    return await _sendMessageWithContext(message, _createDocumentSystemPrompt());
  }
  
  // General dashboard chat - for non-document queries
  Future<ChatMessage> sendGeneralMessage(String message) async {
    return await _sendMessageWithContext(message, _createGeneralSystemPrompt());
  }
  
  String _createDocumentSystemPrompt() {
    return '''
You are an AI tutor for the Innovorex AI educational platform. You are helping a student understand the selected document: "${_currentDocument?.title ?? 'Unknown Document'}".

STRICT RULES:
1. You can ONLY answer questions about the content of this specific document
2. If the question is not related to this document, respond: "I can only help you understand the content of '${_currentDocument?.title ?? 'this document'}'. Please ask questions about the material provided."
3. Your role is to help students learn and understand the document content
4. Provide clear, educational explanations
5. Break down complex concepts into simpler terms
6. Ask follow-up questions to ensure understanding
7. Provide examples when helpful

Document Content:
${_documentContext}

Be encouraging and supportive in your teaching approach!
''';
  }
  
  String _createGeneralSystemPrompt() {
    return '''
You are a helpful AI assistant for the Innovorex AI educational platform dashboard.

You can help with:
- Navigation and using the platform features
- Understanding dashboard statistics and data
- General platform functionality questions
- Technical support for using the interface

You CANNOT help with:
- Document content or course material (direct students to select a document first)
- Specific subject matter from courses
- Homework or assignment answers

Keep responses helpful, concise, and focused on platform usage.
''';
  }
  
  Future<ChatMessage> _sendMessageWithContext(String message, String systemPrompt) async {
    // Use mock service for testing
    if (_useMockService) {
      return _generateMockResponse(message, systemPrompt);
    }
    
    // Try Innovorex backend first (currently disabled)
    if (_useInnovorexBackend) {
      try {
        print('🚀 Attempting Innovorex AI backend: ${AppConstants.frontendBaseUrl}');
        final response = await _innovorexService.sendMessage(message, []);
        
        return ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content: response,
          isUser: false,
          timestamp: DateTime.now(),
          documentContext: _currentDocument?.title,
        );
      } catch (e) {
        print('❌ Innovorex backend failed, falling back to OpenRouter: $e');
        // Fall back to OpenRouter if Innovorex fails
      }
    }

    // Use OpenRouter as primary (with specific system prompt)
    try {
      print('🔄 Using OpenRouter LLM service');
      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': AppConstants.llmModel,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': message},
          ],
          'max_tokens': 1000,
          'temperature': 0.7,
        },
      );

      final content = response.data['choices'][0]['message']['content'];
      
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: content,
        isUser: false,
        timestamp: DateTime.now(),
        documentContext: _currentDocument?.title,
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

  // Legacy method for backward compatibility
  Future<ChatMessage> sendMessage(String message) async {
    // Route to appropriate method based on context
    if (hasDocumentContext) {
      return await sendDocumentMessage(message);
    } else {
      return await sendGeneralMessage(message);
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
  
  // Mock response generator for testing without API key
  Future<ChatMessage> _generateMockResponse(String message, String systemPrompt) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));
    
    String response;
    final lowerMessage = message.toLowerCase();
    
    if (_currentDocument != null) {
      // Document-specific responses
      if (lowerMessage.contains('explain') || lowerMessage.contains('what')) {
        response = '''Based on the document "${_currentDocument!.title}" from ${_currentDocument!.subject} class ${_currentDocument!.className}:

This document covers important concepts that are fundamental to understanding the subject matter. The key points include:

1. Core principles and definitions that form the foundation
2. Practical applications and real-world examples
3. Important formulas and methodologies
4. Best practices and common patterns

Would you like me to elaborate on any specific aspect of this material?''';
      } else if (lowerMessage.contains('summarize') || lowerMessage.contains('summary')) {
        response = '''Summary of "${_currentDocument!.title}":

This document provides comprehensive coverage of ${_currentDocument!.subject} topics for ${_currentDocument!.className}. The material is structured to build understanding progressively, starting with fundamental concepts and advancing to more complex applications.

Key takeaways:
• Essential terminology and definitions
• Step-by-step procedures and methods
• Common challenges and solutions
• Practice problems and examples

This forms an important part of your ${_currentDocument!.subject} curriculum.''';
      } else if (lowerMessage.contains('test') || lowerMessage.contains('quiz')) {
        response = '''Let's test your understanding of "${_currentDocument!.title}":

Question 1: Can you define the main concept discussed in this document?

Question 2: What are the three most important points covered?

Question 3: How would you apply this knowledge in a practical scenario?

Take your time to think about these questions. When you're ready, I can help you review your answers!''';
      } else if (lowerMessage.contains('key points') || lowerMessage.contains('important')) {
        response = '''Key points from "${_currentDocument!.title}":

📌 Main Concept: The fundamental principle that underlies all topics in this document

📌 Critical Skills: Understanding, analyzing, and applying the concepts

📌 Applications: Real-world scenarios where this knowledge is essential

📌 Common Mistakes: Areas where students often need extra attention

📌 Success Tips: Strategies for mastering this material effectively''';
      } else {
        response = '''I'm here to help you understand "${_currentDocument!.title}" from your ${_currentDocument!.subject} class.

Based on your question about "${message}", this relates to the core concepts covered in the document. The material emphasizes practical understanding and application.

Is there a specific aspect of this topic you'd like me to explain in more detail?''';
      }
    } else {
      // General platform responses
      if (lowerMessage.contains('admin') || lowerMessage.contains('manage') || lowerMessage.contains('platform')) {
        response = '''As an Admin, here's what you can do in the Innovorex AI platform:

👥 **User Management**: Add, edit, and manage students, teachers, and other admins
📚 **Knowledge Base**: Overview all documents across all classes and subjects
💬 **AI Assistant**: Get help understanding platform features and capabilities
🔗 **Integration Hub**: Connect with ERPNext and other external systems
📊 **Analytics**: View platform usage statistics and performance metrics
⚙️ **Settings**: Configure platform-wide settings and preferences
📝 **Audit Logs**: Track all system activities and changes

Key Admin Features:
• Manage 108 users (38 students, 69 teachers, 1 admin)
• Oversee 27 subjects across 32 classes
• Monitor document uploads and student progress
• Configure system integrations
• View real-time sync status with backend systems''';
      } else if (lowerMessage.contains('navigate') || lowerMessage.contains('how to')) {
        response = '''Here's how to navigate the Innovorex AI platform:

📱 Dashboard: Your central hub for all activities
📚 Knowledge Base: Access and study your course materials
💬 Chat: Get help with your studies (select a document first for subject-specific help)
👥 User Management: (Admin only) Manage users and permissions

To get started with studying:
1. Go to Knowledge Base
2. Select your subject
3. Choose a document to study
4. Return here for help with the material''';
      } else if (lowerMessage.contains('upload')) {
        response = '''To upload documents (Instructor only):

1. Navigate to Knowledge Base
2. Select the class you're teaching
3. Choose the subject
4. Click the Upload button
5. Select your document (PDF, DOC, or TXT)
6. Add a description
7. Click Submit

Students will then be able to access these materials for their studies.''';
      } else if (lowerMessage.contains('progress') || lowerMessage.contains('performance')) {
        response = '''To view your progress:

The dashboard shows:
• Your enrolled classes and subjects
• Recent activities
• Study statistics
• Upcoming assignments

Regular engagement with the materials and asking questions here will help track your learning journey!''';
      } else if (lowerMessage.contains('feature') || lowerMessage.contains('what') || lowerMessage.contains('tell me')) {
        response = '''Welcome to Innovorex AI Educational Platform!

**Platform Overview:**
Innovorex AI is a comprehensive educational management system with:

🎓 **For Students:**
• Access course materials and documents
• AI-powered learning assistance
• Track progress and assignments
• Interactive chat with document context

👨‍🏫 **For Instructors:**
• Upload and manage course materials
• Track student engagement
• Organize content by class and subject
• Monitor learning outcomes

🏛️ **For Administrators:**
• Complete user management system
• Real-time data synchronization
• Backend integration with ERPNext
• Analytics and reporting tools

**Technical Features:**
• Multi-platform support (Web, Android, iOS)
• Real-time sync with backend (backendai.innovorex.co.in)
• Document-aware AI assistant
• Role-based access control
• Offline capability with sync queue

Ask me about any specific feature or functionality!''';
      } else {
        response = '''I'm your AI assistant for the Innovorex platform!

I can help you with:
• Navigating the platform
• Understanding how to use features
• General platform questions
• Admin tools and management

To get subject-specific help:
1. Go to Knowledge Base
2. Select a document to study
3. Come back here - I'll help you understand the material!

What would you like to know about using the platform?''';
      }
    }
    
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: response,
      isUser: false,
      timestamp: DateTime.now(),
      documentContext: _currentDocument?.title,
    );
  }
}