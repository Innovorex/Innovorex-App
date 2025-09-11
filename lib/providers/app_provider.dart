import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/document.dart';
import '../models/chat_message.dart';
import '../models/erpnext_connection.dart';
import '../models/subject.dart';
import '../models/class.dart';
import '../services/auth_service.dart';
import '../services/erpnext_service.dart';
import '../services/knowledge_base_service.dart';
import '../services/llm_service.dart';
import '../services/chat_service.dart';
import '../services/sync_service.dart';

class AppProvider extends ChangeNotifier {
  final AuthService _authService = AuthService.instance;
  final ERPNextService _erpNextService = ERPNextService();
  final LLMService _llmService = LLMService();
  final SyncService _syncService = SyncService();
  
  bool _isLoading = false;
  List<User> _students = [];
  List<User> _instructors = [];
  List<User> _allUsers = [];  // All users including admin
  List<Subject> _subjects = [];
  List<SchoolClass> _classes = [];
  List<ChatMessage> _chatMessages = [];
  Document? _selectedDocument;
  List<ERPNextConnection> _erpNextConnections = [];
  ERPNextConnection? _activeERPNextConnection;
  
  AppProvider() {
    // Initialize ERPNext connections immediately in constructor
    print('🏗️ AppProvider constructor - initializing services');
    _initializeDefaultERPNextConnection();
    _initializeBackendServices();
    _initializeSyncService();
  }
  
  void _initializeBackendServices() {
    // Initialize backend-connected services
    KnowledgeBaseService.init();
    ChatService.init();
  }
  
  void _initializeSyncService() {
    // Initialize sync service and listen to real-time updates
    _syncService.init();
    
    // Listen to user updates
    _syncService.userUpdates.listen((user) {
      updateUser(user);
    });
    
    // Listen to document updates
    _syncService.documentUpdates.listen((document) {
      KnowledgeBaseService.updateDocument(document);
      notifyListeners();
    });
    
    // Listen to chat updates
    _syncService.chatUpdates.listen((message) {
      _chatMessages.add(message);
      notifyListeners();
    });
    
    // Listen to sync status
    _syncService.syncStatus.listen((status) {
      print('Sync status: $status');
      if (status == SyncStatus.error) {
        // Handle sync errors
        print('Sync error occurred');
      }
    });
  }
  
  bool get isLoading => _isLoading;
  User? get currentUser => _authService.currentUser;
  bool get isLoggedIn => _authService.isLoggedIn;
  bool get isAdmin => _authService.isAdmin;
  bool get isInstructor => _authService.isInstructor;
  bool get isStudent => _authService.isStudent;
  List<User> get students => _students;
  List<User> get instructors => _instructors;
  List<User> get allUsers => _allUsers;
  List<Subject> get subjects => _subjects;
  List<SchoolClass> get classes => _classes;
  List<ChatMessage> get chatMessages => _chatMessages;
  Document? get selectedDocument => _selectedDocument;
  List<ERPNextConnection> get erpNextConnections => _erpNextConnections;
  ERPNextConnection? get activeERPNextConnection => _activeERPNextConnection;
  
  List<Document> get documents {
    if (isAdmin) {
      return KnowledgeBaseService.allDocuments;
    } else if (isInstructor && currentUser != null) {
      // Instructors see documents for their assigned class-subject pairs
      final classSubjects = currentUser!.assignedClassSubjects ?? [];
      return KnowledgeBaseService.allDocuments.where((doc) {
        return classSubjects.any((cs) => 
          cs.className == doc.className && cs.subjects.contains(doc.subject));
      }).toList();
    } else if (isStudent && currentUser != null) {
      // Students see documents for their assigned class and subjects
      final assignedClass = currentUser!.assignedClass;
      final assignedSubjects = currentUser!.assignedSubjects ?? [];
      return KnowledgeBaseService.allDocuments.where((doc) {
        return doc.className == assignedClass && assignedSubjects.contains(doc.subject);
      }).toList();
    }
    return [];
  }
  
  Future<void> initialize() async {
    print('🚀 Starting AppProvider initialization...');
    await _authService.init();
    print('✅ Auth service initialized');
    
    // Initialize ERPNext connection immediately and synchronously
    _initializeDefaultERPNextConnection();
    print('✅ ERPNext connection initialized');
    
    // ALWAYS try to fetch backend data first
    bool backendDataLoaded = false;
    try {
      // Test backend connectivity first
      await _testBackendConnectivity();
      
      // If user is logged in, fetch their role-specific data
      if (_authService.isLoggedIn) {
        if (_authService.isAdmin) {
          await fetchERPNextData();
          await KnowledgeBaseService.fetchDocuments();
          print('✅ Backend data loaded for admin user');
          backendDataLoaded = true;
        } else if (_authService.isInstructor) {
          await KnowledgeBaseService.fetchDocuments();
          print('✅ Backend data loaded for instructor user');
          backendDataLoaded = true;
        } else if (_authService.isStudent) {
          await KnowledgeBaseService.fetchDocuments();
          print('✅ Backend data loaded for student user');
          backendDataLoaded = true;
        }
      } else {
        // Even if not logged in, try to load public backend data
        await _loadPublicBackendData();
        backendDataLoaded = true;
        print('✅ Public backend data loaded');
      }
    } catch (e) {
      print('⚠️ Backend data loading failed: $e');
    }
    
    // Only use sample data as absolute last resort
    if (!backendDataLoaded) {
      KnowledgeBaseService.initializeSampleData();
      print('⚠️ Using sample data as fallback - backend unavailable');
    }
    
    // Use Future.microtask to avoid calling notifyListeners during build
    Future.microtask(() => notifyListeners());
    print('🏁 AppProvider initialization complete');
  }
  
  /// Test backend connectivity
  Future<void> _testBackendConnectivity() async {
    // Use a simple health check call through the service
    final subjects = await _erpNextService.fetchSubjects();
    if (subjects.isEmpty) {
      throw Exception('Backend health check failed - no subjects returned');
    }
  }
  
  /// Load public backend data (subjects and classes that don't require authentication)
  Future<void> _loadPublicBackendData() async {
    try {
      await fetchSubjectsAndClasses();
      print('✅ Public backend data (subjects and classes) loaded');
    } catch (e) {
      print('⚠️ Failed to load public backend data: $e');
      rethrow;
    }
  }
  
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    final success = await _authService.login(email, password);
    
    if (success) {
      // Update service auth tokens after successful login
      // Token is managed internally by AuthService
      
      // Initialize data based on role
      if (isInstructor || isAdmin) {
        await KnowledgeBaseService.fetchDocuments();
      }
      
      // Load chat sessions
      if (currentUser != null) {
        await ChatService.fetchSessions(currentUser!.id);
      }
      
      // Load ERPNext data if admin
      if (isAdmin) {
        await fetchERPNextData();
      }
      
      _chatMessages.clear();
      notifyListeners();
    }
    
    _setLoading(false);
    return success;
  }
  
  Future<void> logout() async {
    await _authService.logout();
    _students.clear();
    _instructors.clear();
    _chatMessages.clear();
    _selectedDocument = null;
    notifyListeners();
  }
  
  Future<void> fetchERPNextData() async {
    if (!isAdmin) return;
    
    _setLoading(true);
    _students = await _erpNextService.fetchStudents();
    _instructors = await _erpNextService.fetchInstructors();
    
    // Fetch subjects and classes from backend API
    await fetchSubjectsAndClasses();
    
    // Combine all users for admin view
    _allUsers = [..._students, ..._instructors];
    
    // Sort all users by name for better display
    _allUsers.sort((a, b) => a.name.compareTo(b.name));
    
    print('✅ Fetched ${_students.length} students and ${_instructors.length} instructors from backend');
    print('📊 Total users loaded: ${_allUsers.length}');
    print('📚 Subjects loaded: ${_subjects.length}');
    print('🏫 Classes loaded: ${_classes.length}');
    
    _setLoading(false);
    notifyListeners();
  }
  
  Future<void> fetchSubjectsAndClasses() async {
    try {
      // Fetch subjects
      _subjects = await _erpNextService.fetchSubjects();
      _subjects.sort((a, b) => a.name.compareTo(b.name));
      
      // Fetch classes
      _classes = await _erpNextService.fetchClasses();
      _classes.sort((a, b) => a.name.compareTo(b.name));
    } catch (e) {
      print('Error fetching subjects and classes: $e');
    }
  }
  
  Future<bool> syncWithERPNext() async {
    if (!isAdmin) return false;
    
    _setLoading(true);
    final success = await _erpNextService.syncWithERPNext();
    if (success) {
      await fetchERPNextData();
    }
    _setLoading(false);
    return success;
  }
  
  Future<void> uploadDocument({
    required String title,
    required String description,
    required String className,
    required String subject,
    required String fileType,
    required Uint8List fileContent,
    required int fileSize,
    List<String> tags = const [],
  }) async {
    if (!isInstructor && !isAdmin) return;
    
    _setLoading(true);
    
    // Upload via backend-connected KnowledgeBaseService
    final document = await KnowledgeBaseService.addDocument(
      title: title,
      description: description,
      uploadedBy: currentUser!.email,
      uploadedByName: currentUser!.name,
      className: className,
      subject: subject,
      fileType: fileType,
      fileContent: fileContent,
      fileSize: fileSize,
      tags: tags,
    );
    
    // Sync document to other platforms
    if (document != null) {
      _syncService.updateDocument(document);
    }
    
    // Refresh documents list from backend
    await KnowledgeBaseService.fetchDocuments();
    
    _setLoading(false);
    notifyListeners();
  }
  
  Future<void> deleteDocument(String documentId) async {
    if (!isInstructor && !isAdmin) return;
    
    _setLoading(true);
    await KnowledgeBaseService.deleteDocument(documentId);
    if (_selectedDocument?.id == documentId) {
      _selectedDocument = null;
    }
    _setLoading(false);
    notifyListeners();
  }
  
  void selectDocument(Document? document) {
    _selectedDocument = document;
    if (document != null) {
      _llmService.setDocumentContext([document]);
    } else {
      _llmService.clearContext();
    }
    notifyListeners();
  }
  
  void setDocumentContext(List<Document> documents) {
    _llmService.setDocumentContext(documents);
  }
  
  Future<void> sendChatMessage(String message) async {
    if (message.trim().isEmpty) return;
    
    // Ensure we have an active chat session
    if (ChatService.activeSession == null && currentUser != null) {
      await ChatService.createSession(
        userId: currentUser!.id,
        title: 'New Chat',
        context: _selectedDocument?.title,
      );
    }
    
    final sessionId = ChatService.activeSession?.id;
    if (sessionId == null) {
      // Fallback to LLM service
      final userMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: message,
        isUser: true,
        timestamp: DateTime.now(),
      );
      
      _chatMessages.add(userMessage);
      // Sync chat message
      _syncService.sendChatMessage(userMessage);
      notifyListeners();
      
      _setLoading(true);
      final aiResponse = await _llmService.sendMessage(message);
      _chatMessages.add(aiResponse);
      // Sync AI response
      _syncService.sendChatMessage(aiResponse);
      _setLoading(false);
      notifyListeners();
      return;
    }
    
    _setLoading(true);
    
    try {
      // Send message via backend API
      await ChatService.sendMessage(
        sessionId: sessionId,
        message: message,
        context: _selectedDocument?.title,
      );
      
      // Update local chat messages from active session
      _chatMessages = ChatService.activeSession?.messages
          .map((msg) => ChatMessage(
                id: msg.id,
                content: msg.content,
                isUser: msg.isUser,
                timestamp: msg.timestamp,
              ))
          .toList() ?? [];
    } catch (e) {
      print('Error sending via backend, falling back to LLM service: $e');
      
      // Fallback to direct LLM service
      final userMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: message,
        isUser: true,
        timestamp: DateTime.now(),
      );
      
      _chatMessages.add(userMessage);
      // Sync user message
      _syncService.sendChatMessage(userMessage);
      
      try {
        final aiResponse = await _llmService.sendMessage(message);
        _chatMessages.add(aiResponse);
        // Sync AI response
        _syncService.sendChatMessage(aiResponse);
      } catch (llmError) {
        final errorMessage = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content: 'Sorry, I encountered an error processing your request.',
          isUser: false,
          timestamp: DateTime.now(),
        );
        _chatMessages.add(errorMessage);
        // Sync error message
        _syncService.sendChatMessage(errorMessage);
      }
    }
    
    _setLoading(false);
    notifyListeners();
  }
  
  void clearChat() {
    _chatMessages.clear();
    notifyListeners();
  }

  // ERPNext Connection Management
  Future<void> addERPNextConnection(ERPNextConnection connection) async {
    _erpNextConnections.add(connection);
    
    // If this is the first connection, make it active
    if (_erpNextConnections.length == 1) {
      await setActiveERPNextConnection(connection);
    }
    
    notifyListeners();
  }

  Future<void> removeERPNextConnection(ERPNextConnection connection) async {
    _erpNextConnections.removeWhere((c) => c.id == connection.id);
    
    // If the removed connection was active, clear active connection
    if (_activeERPNextConnection?.id == connection.id) {
      _activeERPNextConnection = null;
      
      // If there are other connections, make the first one active
      if (_erpNextConnections.isNotEmpty) {
        await setActiveERPNextConnection(_erpNextConnections.first);
      }
    }
    
    notifyListeners();
  }

  Future<void> setActiveERPNextConnection(ERPNextConnection connection) async {
    // Update all connections to inactive first
    _erpNextConnections = _erpNextConnections.map((c) => c.copyWith(isActive: false)).toList();
    
    // Find and activate the selected connection
    final index = _erpNextConnections.indexWhere((c) => c.id == connection.id);
    if (index != -1) {
      _erpNextConnections[index] = _erpNextConnections[index].copyWith(isActive: true);
      _activeERPNextConnection = _erpNextConnections[index];
      
      // Test the connection and update its status
      final isConnected = await testERPNextConnection(_activeERPNextConnection!);
      _erpNextConnections[index] = _erpNextConnections[index].copyWith(
        isConnected: isConnected,
        lastSync: isConnected ? DateTime.now() : null,
      );
      _activeERPNextConnection = _erpNextConnections[index];
    }
    
    notifyListeners();
  }

  Future<bool> testERPNextConnection(ERPNextConnection connection) async {
    try {
      // Test the connection by making a simple API call
      final status = await _erpNextService.testConnection(connection);
      
      // Update the connection status
      final index = _erpNextConnections.indexWhere((c) => c.id == connection.id);
      if (index != -1) {
        _erpNextConnections[index] = _erpNextConnections[index].copyWith(
          isConnected: status,
          lastSync: status ? DateTime.now() : null,
        );
        
        if (_activeERPNextConnection?.id == connection.id) {
          _activeERPNextConnection = _erpNextConnections[index];
        }
        
        notifyListeners();
      }
      
      return status;
    } catch (e) {
      print('Error testing ERPNext connection: $e');
      return false;
    }
  }

  void _initializeDefaultERPNextConnection() {
    print('🔄 Initializing default ERPNext connection...');
    
    // Clear existing connections first
    _erpNextConnections.clear();
    _activeERPNextConnection = null;
    
    // Add the default ERPNext connection from constants
    final defaultConnection = ERPNextConnection(
      id: 'default',
      name: 'Education ERP',
      url: 'https://erpeducation.innovorex.co.in',
      apiKey: '4f48dc387a162db',
      apiSecret: 'e439be44bcda6b6',
      isActive: true,
      isConnected: false,
    );
    
    _erpNextConnections.add(defaultConnection);
    _activeERPNextConnection = defaultConnection;
    
    print('✅ ERPNext connection added: ${defaultConnection.name}');
    print('📊 Total connections: ${_erpNextConnections.length}');
    print('🔗 Active connection: ${_activeERPNextConnection?.name}');
    
    // Notify listeners immediately
    notifyListeners();
    
    // Test the default connection in background
    Future.delayed(const Duration(milliseconds: 500), () async {
      print('🧪 Testing ERPNext connection...');
      await testERPNextConnection(defaultConnection);
      print('🏁 ERPNext connection test completed');
    });
  }
  
  void _setLoading(bool value) {
    _isLoading = value;
    // Use Future.microtask to avoid calling notifyListeners during build
    Future.microtask(() => notifyListeners());
  }

  // User Management Methods
  void addUser(User user) {
    _allUsers.add(user);
    if (user.role == 'student') {
      _students.add(user);
    } else if (user.role == 'instructor') {
      _instructors.add(user);
    }
    notifyListeners();
  }

  void updateUser(User updatedUser) {
    // Update in all users list
    final index = _allUsers.indexWhere((u) => u.id == updatedUser.id);
    if (index != -1) {
      _allUsers[index] = updatedUser;
    }
    
    // Update in specific role lists
    if (updatedUser.role == 'student') {
      final studentIndex = _students.indexWhere((u) => u.id == updatedUser.id);
      if (studentIndex != -1) {
        _students[studentIndex] = updatedUser;
      }
    } else if (updatedUser.role == 'instructor') {
      final instructorIndex = _instructors.indexWhere((u) => u.id == updatedUser.id);
      if (instructorIndex != -1) {
        _instructors[instructorIndex] = updatedUser;
      }
    }
    
    // Sync update to other platforms
    _syncService.updateUserProfile(updatedUser);
    
    notifyListeners();
  }

  void removeUser(String userId) {
    _allUsers.removeWhere((u) => u.id == userId);
    _students.removeWhere((u) => u.id == userId);
    _instructors.removeWhere((u) => u.id == userId);
    notifyListeners();
  }

  // Trigger full synchronization with all platforms
  Future<void> performFullSync() async {
    if (!isAdmin) return;
    
    _setLoading(true);
    await _syncService.performFullSync();
    await fetchERPNextData();
    await KnowledgeBaseService.fetchDocuments();
    _setLoading(false);
    notifyListeners();
  }
  
  // Get filtered documents for chat based on user's assigned subjects
  List<Document> getDocumentsForChat() {
    if (isAdmin) {
      return KnowledgeBaseService.allDocuments;
    } else if (isInstructor && currentUser != null) {
      final classSubjects = currentUser!.assignedClassSubjects ?? [];
      return KnowledgeBaseService.allDocuments.where((doc) {
        return classSubjects.any((cs) => 
          cs.className == doc.className && cs.subjects.contains(doc.subject));
      }).toList();
    } else if (isStudent && currentUser != null) {
      final assignedClass = currentUser!.assignedClass;
      final assignedSubjects = currentUser!.assignedSubjects ?? [];
      return KnowledgeBaseService.allDocuments.where((doc) {
        return doc.className == assignedClass && assignedSubjects.contains(doc.subject);
      }).toList();
    }
    return [];
  }
}