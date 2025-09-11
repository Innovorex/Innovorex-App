class ChatSession {
  final String id;
  final String userId;
  final String title;
  final DateTime createdAt;
  final List<ChatMessage> messages;
  
  ChatSession({
    required this.id,
    required this.userId,
    required this.title,
    required this.createdAt,
    required this.messages,
  });
}

class ChatMessage {
  final String id;
  final String sessionId;
  final String content;
  final bool isUser;
  final DateTime timestamp;
  
  ChatMessage({
    required this.id,
    required this.sessionId,
    required this.content,
    required this.isUser,
    required this.timestamp,
  });
}