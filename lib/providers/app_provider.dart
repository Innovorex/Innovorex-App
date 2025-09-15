import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import '../utils/logger.dart';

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
  final List<ChatMessage> _chatMessages = [];
  Document? _selectedDocument;
  List<ERPNextConnection> _erpNextConnections = [];
  ERPNextConnection? _activeERPNextConnection;
  
  // Dashboard refresh tracking
  DateTime _lastRefreshTime = DateTime.now();
  bool _isRefreshing = false;
  
  AppProvider() {
    // Initialize ERPNext connections immediately in constructor
    AppLogger.info('🏗️ AppProvider constructor - initializing services');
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
      AppLogger.info('Sync status: $status');
      if (status == SyncStatus.error) {
        // Handle sync errors
        AppLogger.error('Sync error occurred');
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
    AppLogger.info('🚀 Starting AppProvider initialization...');
    await _authService.init();
    AppLogger.success('✅ Auth service initialized');
    
    // Initialize ERPNext connection immediately and synchronously
    _initializeDefaultERPNextConnection();
    AppLogger.success('✅ ERPNext connection initialized');
    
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
          AppLogger.success('✅ Backend data loaded for admin user');
          backendDataLoaded = true;
        } else if (_authService.isInstructor) {
          await KnowledgeBaseService.fetchDocuments();
          AppLogger.success('✅ Backend data loaded for instructor user');
          backendDataLoaded = true;
        } else if (_authService.isStudent) {
          await KnowledgeBaseService.fetchDocuments();
          AppLogger.success('✅ Backend data loaded for student user');
          backendDataLoaded = true;
        }
      } else {
        // Even if not logged in, try to load public backend data
        await _loadPublicBackendData();
        backendDataLoaded = true;
        AppLogger.success('✅ Public backend data loaded');
      }
    } catch (e) {
      AppLogger.warning('⚠️ Backend data loading failed: $e');
    }
    
    // Only use sample data as absolute last resort
    if (!backendDataLoaded) {
      KnowledgeBaseService.initializeSampleData();
      AppLogger.warning('⚠️ Using sample data as fallback - backend unavailable');
    }
    
    // Use Future.microtask to avoid calling notifyListeners during build
    Future.microtask(() => notifyListeners());
    AppLogger.success('🏁 AppProvider initialization complete');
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
      AppLogger.success('✅ Public backend data (subjects and classes) loaded');
    } catch (e) {
      AppLogger.warning('⚠️ Failed to load public backend data: $e');
      rethrow;
    }
  }
  
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    final success = await _authService.login(email, password);
    
    if (success) {
      // Update service auth tokens after successful login
      // Token is managed internally by AuthService
      
      // Load subjects and classes for all users (needed for AI assistant)
      await fetchSubjectsAndClasses();
      
      // Initialize data based on role
      if (isInstructor || isAdmin) {
        await KnowledgeBaseService.fetchDocuments();
      }
      
      // Load chat sessions
      if (currentUser != null) {
        await ChatService.fetchSessions(currentUser!.id);
      }
      
      // Load full ERPNext data if admin (includes users)
      if (isAdmin) {
        await fetchERPNextData();
      } else {
        // For non-admin users, fetch the latest user list to get updated user data
        await _fetchLatestUserData();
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
    
    // Fetch all users first
    final allUsersResponse = await _erpNextService.fetchAllUsers();
    
    // Separate users by role
    _students = allUsersResponse.where((user) => user.role == 'student').toList();
    _instructors = allUsersResponse.where((user) => user.role == 'instructor').toList();
    final admins = allUsersResponse.where((user) => user.role == 'admin').toList();
    
    // Combine all users for admin view (including admins)
    _allUsers = allUsersResponse;
    
    // Fetch subjects and classes from backend API
    await fetchSubjectsAndClasses();
    
    // Sort all users by name for better display
    _allUsers.sort((a, b) => a.name.compareTo(b.name));
    
    AppLogger.success('✅ Fetched ${_students.length} students, ${_instructors.length} instructors, and ${admins.length} admins');
    AppLogger.info('📊 Total users loaded: ${_allUsers.length}');
    AppLogger.info('📚 Subjects loaded: ${_subjects.length}');
    AppLogger.info('🏫 Classes loaded: ${_classes.length}');
    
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
      AppLogger.error('Error fetching subjects and classes', e);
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
    setCurrentDocument(document);
  }
  
  void setDocumentContext(List<Document> documents) {
    _llmService.setDocumentContext(documents);
  }
  
  void setCurrentDocument(Document? document) {
    _selectedDocument = document;
    if (document != null) {
      _llmService.setCurrentDocument(document);
    } else {
      _llmService.clearDocumentContext();
    }
    notifyListeners();
  }
  
  Document? get currentDocument => _selectedDocument;
  bool get hasDocumentContext => _llmService.hasDocumentContext;
  
  Future<void> sendDocumentChatMessage(String message) async {
    if (message.trim().isEmpty) return;
    
    // Add user message to chat
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: message,
      isUser: true,
      timestamp: DateTime.now(),
      documentContext: _selectedDocument?.title,
    );
    
    _chatMessages.add(userMessage);
    _syncService.sendChatMessage(userMessage);
    notifyListeners();
    
    _setLoading(true);
    final aiResponse = await _llmService.sendDocumentMessage(message);
    _chatMessages.add(aiResponse);
    _syncService.sendChatMessage(aiResponse);
    _setLoading(false);
    notifyListeners();
  }
  
  Future<void> sendGeneralChatMessage(String message) async {
    if (message.trim().isEmpty) return;
    
    // Add user message to chat
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: message,
      isUser: true,
      timestamp: DateTime.now(),
    );
    
    _chatMessages.add(userMessage);
    _syncService.sendChatMessage(userMessage);
    notifyListeners();
    
    _setLoading(true);
    final aiResponse = await _llmService.sendGeneralMessage(message);
    _chatMessages.add(aiResponse);
    _syncService.sendChatMessage(aiResponse);
    _setLoading(false);
    notifyListeners();
  }

  // Legacy method - now routes to appropriate chat type
  Future<void> sendChatMessage(String message) async {
    // Route to appropriate chat method based on context
    if (hasDocumentContext) {
      await sendDocumentChatMessage(message);
    } else {
      await sendGeneralChatMessage(message);
    }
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
      AppLogger.error('Error testing ERPNext connection', e);
      return false;
    }
  }

  void _initializeDefaultERPNextConnection() {
    AppLogger.info('🔄 Initializing default ERPNext connection...');
    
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
    
    AppLogger.success('✅ ERPNext connection added: ${defaultConnection.name}');
    AppLogger.info('📊 Total connections: ${_erpNextConnections.length}');
    AppLogger.info('🔗 Active connection: ${_activeERPNextConnection?.name}');
    
    // Notify listeners immediately
    notifyListeners();
    
    // Test the default connection in background (disabled - ERPNext credentials not configured)
    // Future.delayed(const Duration(milliseconds: 500), () async {
    //   print('🧪 Testing ERPNext connection...');
    //   await testERPNextConnection(defaultConnection);
    //   print('🏁 ERPNext connection test completed');
    // });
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

  Future<void> updateUser(User updatedUser) async {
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
    
    // IMPORTANT: Update current user if it's the one being modified
    // This ensures changes made by admin reflect immediately for the logged-in user
    if (currentUser != null && currentUser!.id == updatedUser.id) {
      _authService.updateCurrentUser(updatedUser);
      AppLogger.info('📝 Updated current user data for ${updatedUser.email}');
    }
    
    // Try to update on backend first (for permanent persistence)
    final backendSuccess = await _erpNextService.updateUserOnBackend(updatedUser);
    if (backendSuccess) {
      AppLogger.success('✅ User changes saved to backend');
    } else {
      AppLogger.warning('⚠️ Backend update failed, using local persistence');
    }
    
    // Always store updated user data in shared preferences for local persistence
    await _persistUserUpdate(updatedUser);
    
    // Sync update to other platforms
    _syncService.updateUserProfile(updatedUser);
    
    // Trigger dashboard refresh after user update
    _lastRefreshTime = DateTime.now();
    
    notifyListeners();
  }

  void removeUser(String userId) {
    _allUsers.removeWhere((u) => u.id == userId);
    _students.removeWhere((u) => u.id == userId);
    _instructors.removeWhere((u) => u.id == userId);
    notifyListeners();
  }
  
  // Dashboard refresh methods
  void clearAllUsers() {
    _allUsers.clear();
    _students.clear();
    _instructors.clear();
  }
  
  void updateClasses(List<Map<String, dynamic>> dbClasses) {
    _classes.clear();
    for (var cls in dbClasses) {
      _classes.add(SchoolClass(
        id: cls['id'].toString(),
        name: cls['name'] ?? cls['class_name'] ?? '',
        description: cls['description'] ?? '',
        gradeLevel: cls['grade_level']?.toString() ?? '',
        studentCount: cls['student_count'] ?? 0,
      ));
    }
  }
  
  void updateSubjects(List<Map<String, dynamic>> dbSubjects) {
    _subjects.clear();
    for (var subj in dbSubjects) {
      _subjects.add(Subject(
        id: subj['id'].toString(),
        name: subj['name'] ?? subj['subject_name'] ?? '',
        code: subj['code'] ?? subj['subject_code'] ?? '',
        description: subj['description'] ?? '',
        classId: subj['class_id']?.toString() ?? '',
        instructorCount: subj['instructor_count'] ?? subj['teacher_count'] ?? 0,
      ));
    }
  }
  
  DateTime get lastRefreshTime => _lastRefreshTime;
  bool get isRefreshing => _isRefreshing;
  
  void setRefreshing(bool value) {
    _isRefreshing = value;
    if (!value) {
      _lastRefreshTime = DateTime.now();
    }
    notifyListeners();
  }
  
  /// Fetch latest user data for non-admin users to get updates made by admin
  Future<void> _fetchLatestUserData() async {
    if (currentUser == null) return;
    
    AppLogger.info('🔄 FETCHING LATEST USER DATA for ${currentUser!.email}');
    
    try {
      // FIRST check for locally persisted updates (from admin changes)
      AppLogger.info('📂 Checking for locally persisted updates from admin...');
      final persistedUser = await _getPersistedUserData(currentUser!.email);
      
      if (persistedUser != null) {
        _authService.updateCurrentUser(persistedUser);
        AppLogger.success('✅ Using persisted data from admin updates for ${persistedUser.email}');
        AppLogger.info('  Role: ${persistedUser.role}');
        AppLogger.info('  Classes: ${persistedUser.assignedClasses.join(", ")}');
        AppLogger.info('  Subjects: ${persistedUser.getAllSubjects().join(", ")}');
        if (persistedUser.assignedClassSubjects != null) {
          AppLogger.info('  Class-Subject assignments:');
          for (var cs in persistedUser.assignedClassSubjects!) {
            AppLogger.info('    ${cs.className}: ${cs.subjects.join(", ")}');
          }
        }
        notifyListeners(); // Notify UI to refresh
        return; // Use persisted data and skip backend fetch
      }
      
      // Only fetch from backend if no persisted data exists
      AppLogger.info('📡 No persisted updates found, fetching from backend API...');
      final allUsersResponse = await _erpNextService.fetchAllUsers();
      
      // Find the current user in the fetched data
      final updatedUser = allUsersResponse.firstWhere(
        (user) => user.email.toLowerCase() == currentUser!.email.toLowerCase(),
        orElse: () {
          AppLogger.warning('⚠️ User not found in backend, using current data');
          return currentUser!;
        },
      );
      
      // Update with backend data
      if (updatedUser.email.toLowerCase() == currentUser!.email.toLowerCase()) {
        _authService.updateCurrentUser(updatedUser);
        AppLogger.success('✅ Updated user with backend data for ${updatedUser.email}');
        AppLogger.info('  Role: ${updatedUser.role}');
        AppLogger.info('  Classes: ${updatedUser.assignedClasses.join(", ")}');
        AppLogger.info('  Subjects: ${updatedUser.getAllSubjects().join(", ")}');
        notifyListeners(); // Notify UI to refresh
      }
    } catch (e) {
      AppLogger.error('❌ Failed to fetch latest user data', e);
      
      // On error, try persisted data as fallback
      try {
        final persistedUser = await _getPersistedUserData(currentUser!.email);
        if (persistedUser != null) {
          _authService.updateCurrentUser(persistedUser);
          AppLogger.success('✅ Using persisted data as fallback for ${persistedUser.email}');
          notifyListeners();
        }
      } catch (persistError) {
        AppLogger.error('❌ Failed to load persisted data', persistError);
      }
    }
  }
  
  /// Persist user updates to shared preferences for cross-session access
  Future<void> _persistUserUpdate(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = {
        'id': user.id,
        'email': user.email,
        'name': user.name,
        'role': user.role,
        'assigned_class': user.assignedClass,
        'assigned_subjects': user.assignedSubjects,
        'assigned_class_subjects': user.assignedClassSubjects?.map((cs) => {
          'className': cs.className,
          'subjects': cs.subjects,
        }).toList(),
      };
      
      // DEBUG: Log what we're persisting
      AppLogger.debug('📝 PERSISTING USER UPDATE for ${user.email}');
      AppLogger.debug('  Role: ${user.role}');
      AppLogger.debug('  Assigned Class: ${user.assignedClass}');
      if (user.assignedClassSubjects != null) {
        AppLogger.debug('  Assigned Class-Subjects:');
        for (var cs in user.assignedClassSubjects!) {
          AppLogger.debug('    ${cs.className}: ${cs.subjects.join(", ")}');
        }
      }
      if (user.assignedSubjects != null) {
        AppLogger.debug('  Assigned Subjects: ${user.assignedSubjects!.join(", ")}');
      }
      
      // Store with email as key for easy retrieval
      final key = 'user_update_${user.email}';
      await prefs.setString(key, jsonEncode(userJson));
      
      // DEBUG: Verify it was saved
      final savedData = prefs.getString(key);
      if (savedData != null) {
        AppLogger.success('✅ VERIFICATION: Data successfully saved to SharedPreferences');
        AppLogger.debug('  Key: $key');
        AppLogger.debug('  Saved data length: ${savedData.length} characters');
      } else {
        AppLogger.error('❌ ERROR: Data was NOT saved to SharedPreferences!');
      }
    } catch (e) {
      AppLogger.error('❌ Failed to persist user update', e, StackTrace.current);
    }
  }
  
  /// Get persisted user data from shared preferences
  Future<User?> _getPersistedUserData(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'user_update_$email';
      final userDataString = prefs.getString(key);
      
      AppLogger.debug('🔍 LOADING PERSISTED DATA for $email');
      AppLogger.debug('  Key: $key');
      AppLogger.debug('  Data found: ${userDataString != null ? "YES (${userDataString.length} chars)" : "NO"}');
      
      if (userDataString != null) {
        final userData = jsonDecode(userDataString);
        
        AppLogger.debug('📋 PERSISTED DATA CONTENTS:');
        AppLogger.debug('  Name: ${userData['name']}');
        AppLogger.debug('  Role: ${userData['role']}');
        AppLogger.debug('  Assigned Class: ${userData['assigned_class']}');
        if (userData['assigned_class_subjects'] != null) {
          AppLogger.debug('  Assigned Class-Subjects:');
          for (var cs in userData['assigned_class_subjects']) {
            AppLogger.debug('    ${cs['className']}: ${cs['subjects'].join(", ")}');
          }
        }
        if (userData['assigned_subjects'] != null) {
          AppLogger.debug('  Assigned Subjects: ${userData['assigned_subjects'].join(", ")}');
        }
        
        final user = User(
          id: userData['id'],
          email: userData['email'],
          name: userData['name'],
          role: userData['role'],
          assignedClass: userData['assigned_class'],
          assignedSubjects: userData['assigned_subjects'] != null
              ? List<String>.from(userData['assigned_subjects'])
              : null,
          assignedClassSubjects: userData['assigned_class_subjects'] != null
              ? (userData['assigned_class_subjects'] as List)
                  .map((cs) => ClassSubject(
                    className: cs['className'],
                    subjects: List<String>.from(cs['subjects']),
                  ))
                  .toList()
              : null,
        );
        
        AppLogger.success('✅ Successfully loaded persisted user data');
        return user;
      } else {
        AppLogger.info('ℹ️ No persisted data found for $email');
      }
    } catch (e) {
      AppLogger.error('❌ Failed to get persisted user data', e, StackTrace.current);
    }
    return null;
  }
  
  // Class management methods
  void addClass(SchoolClass newClass) {
    _classes.add(newClass);
    notifyListeners();
  }
  
  void updateClass(int index, SchoolClass updatedClass) {
    if (index >= 0 && index < _classes.length) {
      _classes[index] = updatedClass;
      notifyListeners();
    }
  }
  
  void removeClass(int index) {
    if (index >= 0 && index < _classes.length) {
      _classes.removeAt(index);
      notifyListeners();
    }
  }
  
  // Subject management methods
  void addSubject(Subject newSubject) {
    _subjects.add(newSubject);
    notifyListeners();
  }
  
  void updateSubject(int index, Subject updatedSubject) {
    if (index >= 0 && index < _subjects.length) {
      _subjects[index] = updatedSubject;
      notifyListeners();
    }
  }
  
  void removeSubject(int index) {
    if (index >= 0 && index < _subjects.length) {
      _subjects.removeAt(index);
      notifyListeners();
    }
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