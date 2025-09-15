import 'package:dio/dio.dart';
import '../config/constants.dart';
import '../models/chat.dart';
import '../utils/logger.dart';

class ChatService {
  static final Dio _dio = Dio();
  static final List<ChatSession> _sessions = [];
  static ChatSession? _activeSession;
  
  static void init() {
    _dio.options.baseUrl = AppConstants.backendBaseUrl;
    _dio.options.headers = {
      'Content-Type': 'application/json',
    };
  }
  
  static void setAuthToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }
  
  static List<ChatSession> get sessions => _sessions;
  static ChatSession? get activeSession => _activeSession;
  
  static Future<ChatSession> createSession({
    required String userId,
    String? title,
    String? context,
  }) async {
    try {
      // Try to create session via backend
      final response = await _dio.post('/api/chat/sessions', data: {
        'user_id': userId,
        'title': title ?? 'New Chat',
        'context': context,
      });
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        final session = ChatSession(
          id: data['session_id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
          userId: userId,
          title: data['title'] ?? title ?? 'New Chat',
          createdAt: DateTime.tryParse(data['created_at'] ?? '') ?? DateTime.now(),
          messages: [],
        );
        
        _sessions.add(session);
        _activeSession = session;
        return session;
      }
    } catch (e) {
      AppLogger.error('Error creating chat session via backend', e);
    }
    
    // Fallback to local session
    final session = ChatSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      title: title ?? 'New Chat',
      createdAt: DateTime.now(),
      messages: [],
    );
    
    _sessions.add(session);
    _activeSession = session;
    return session;
  }
  
  static Future<ChatMessage> sendMessage({
    required String sessionId,
    required String message,
    String? context,
  }) async {
    final session = _sessions.firstWhere((s) => s.id == sessionId);
    
    // Add user message
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sessionId: sessionId,
      content: message,
      isUser: true,
      timestamp: DateTime.now(),
    );
    session.messages.add(userMessage);
    
    try {
      // Send to backend API which uses OpenRouter
      final response = await _dio.post('/api/chat/send', data: {
        'session_id': sessionId,
        'message': message,
        'context': context,
        'model': AppConstants.llmModel,
      });
      
      if (response.statusCode == 200) {
        final data = response.data;
        final aiMessage = ChatMessage(
          id: data['message_id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
          sessionId: sessionId,
          content: data['response'] ?? data['content'] ?? 'I understand your question. Let me help you with that.',
          isUser: false,
          timestamp: DateTime.tryParse(data['timestamp'] ?? '') ?? DateTime.now(),
        );
        session.messages.add(aiMessage);
        return aiMessage;
      }
    } catch (e) {
      AppLogger.error('Error sending message to backend', e);
    }
    
    // Fallback to mock response
    final aiMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sessionId: sessionId,
      content: _generateMockResponse(message),
      isUser: false,
      timestamp: DateTime.now(),
    );
    session.messages.add(aiMessage);
    return aiMessage;
  }
  
  static Future<List<ChatSession>> fetchSessions(String userId) async {
    try {
      final response = await _dio.get('/api/chat/sessions', queryParameters: {
        'user_id': userId,
      });
      
      if (response.statusCode == 200) {
        final List<dynamic> sessionsData = response.data['sessions'] ?? [];
        _sessions.clear();
        
        for (var sessionData in sessionsData) {
          final session = ChatSession(
            id: sessionData['id'] ?? sessionData['session_id'],
            userId: userId,
            title: sessionData['title'] ?? 'Chat',
            createdAt: DateTime.tryParse(sessionData['created_at'] ?? '') ?? DateTime.now(),
            messages: [],
          );
          
          // Fetch messages for this session
          if (sessionData['messages'] != null) {
            for (var msgData in sessionData['messages']) {
              session.messages.add(ChatMessage(
                id: msgData['id'] ?? msgData['message_id'],
                sessionId: session.id,
                content: msgData['content'] ?? msgData['message'] ?? '',
                isUser: msgData['is_user'] ?? msgData['role'] == 'user',
                timestamp: DateTime.tryParse(msgData['timestamp'] ?? '') ?? DateTime.now(),
              ));
            }
          }
          
          _sessions.add(session);
        }
        
        return _sessions;
      }
    } catch (e) {
      AppLogger.error('Error fetching sessions from backend', e);
    }
    
    // Return existing sessions or empty list
    return _sessions;
  }
  
  static void setActiveSession(ChatSession session) {
    _activeSession = session;
  }
  
  static void clearSessions() {
    _sessions.clear();
    _activeSession = null;
  }
  
  static String _generateMockResponse(String message) {
    final lowerMessage = message.toLowerCase();
    
    if (lowerMessage.contains('hello') || lowerMessage.contains('hi')) {
      return 'Hello! I\'m your AI learning assistant. How can I help you today?';
    } else if (lowerMessage.contains('math') || lowerMessage.contains('calculus')) {
      return 'I can help you with mathematics! What specific topic would you like to explore? I can assist with algebra, calculus, geometry, and more.';
    } else if (lowerMessage.contains('physics')) {
      return 'Physics is fascinating! I can help you understand concepts like mechanics, thermodynamics, electromagnetism, and quantum physics. What would you like to learn about?';
    } else if (lowerMessage.contains('help')) {
      return 'I\'m here to help! You can ask me about:\n• Mathematics and Physics concepts\n• Homework assistance\n• Study strategies\n• Course materials\n• Practice problems\n\nWhat would you like to know?';
    } else {
      return 'That\'s an interesting question! Based on your query about "${message.substring(0, message.length > 50 ? 50 : message.length)}...", I can provide detailed explanations, examples, and practice problems. Would you like me to elaborate on any specific aspect?';
    }
  }
}