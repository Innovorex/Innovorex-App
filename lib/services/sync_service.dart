import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/constants.dart';
import '../models/user.dart';
import '../models/document.dart';
import '../models/chat_message.dart';
import 'erpnext_service.dart';

/// Service to handle real-time synchronization between Flutter app, Web, and ERPNext
class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final Dio _dio = Dio();
  WebSocketChannel? _channel;
  final ERPNextService _erpNextService = ERPNextService();
  
  // Stream controllers for real-time updates
  final _userUpdatesController = StreamController<User>.broadcast();
  final _documentUpdatesController = StreamController<Document>.broadcast();
  final _chatUpdatesController = StreamController<ChatMessage>.broadcast();
  final _syncStatusController = StreamController<SyncStatus>.broadcast();
  
  // Streams for UI updates
  Stream<User> get userUpdates => _userUpdatesController.stream;
  Stream<Document> get documentUpdates => _documentUpdatesController.stream;
  Stream<ChatMessage> get chatUpdates => _chatUpdatesController.stream;
  Stream<SyncStatus> get syncStatus => _syncStatusController.stream;
  
  bool _isConnected = false;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;
  
  // Queue for offline operations
  final List<SyncOperation> _offlineQueue = [];
  
  // Sync health monitoring
  DateTime? _lastSuccessfulSync;
  Timer? _healthCheckTimer;
  final bool _syncEnabled = true;
  
  void init() {
    _dio.options.baseUrl = AppConstants.backendBaseUrl;
    _dio.options.headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    print('🔄 Initializing SyncService...');
    
    // Try to connect to WebSocket for real-time updates (will fail gracefully if not available)
    _connectWebSocket();
    
    // Start heartbeat to maintain connection (only if connected)
    _startHeartbeat();
    
    // Process offline queue periodically
    Timer.periodic(const Duration(seconds: 30), (_) => _processOfflineQueue());
    
    // Start sync health monitoring
    _startSyncHealthMonitoring();
    
    print('✅ SyncService initialized with health monitoring (WebSocket may be pending server implementation)');
  }
  
  /// Connect to WebSocket for real-time synchronization
  void _connectWebSocket() {
    try {
      // Check if WebSocket endpoint is available first
      _checkWebSocketEndpoint().then((available) {
        if (!available) {
          print('⚠️ WebSocket endpoint not available on server yet');
          _isConnected = false;
          _syncStatusController.add(SyncStatus.disconnected);
          // Don't try to reconnect if endpoint doesn't exist
          return;
        }
        
        _performWebSocketConnection();
      }).catchError((error) {
        print('⚠️ WebSocket endpoint check failed: $error');
        _isConnected = false;
        _syncStatusController.add(SyncStatus.disconnected);
      });
    } catch (e) {
      print('Failed to initialize WebSocket: $e');
      _isConnected = false;
      _syncStatusController.add(SyncStatus.disconnected);
    }
  }
  
  Future<bool> _checkWebSocketEndpoint() async {
    try {
      // Try to access the WebSocket endpoint URL to see if it exists
      final wsUrl = AppConstants.backendBaseUrl.replaceFirst('https://', 'wss://').replaceFirst('http://', 'ws://');
      final testUri = Uri.parse('$wsUrl/ws/sync');
      
      // For now, return false since we know the endpoint doesn't exist yet
      // This prevents the connection errors from spamming the console
      return false;
    } catch (e) {
      return false;
    }
  }
  
  void _performWebSocketConnection() {
    try {
      final wsUrl = AppConstants.backendBaseUrl.replaceFirst('https://', 'wss://').replaceFirst('http://', 'ws://');
      _channel = WebSocketChannel.connect(Uri.parse('$wsUrl/ws/sync'));
      
      _channel!.stream.listen(
        (message) {
          _handleWebSocketMessage(message);
        },
        onDone: () {
          _isConnected = false;
          _syncStatusController.add(SyncStatus.disconnected);
          _scheduleReconnect();
        },
        onError: (error) {
          print('WebSocket error: $error');
          _isConnected = false;
          _syncStatusController.add(SyncStatus.error);
          _scheduleReconnect();
        },
      );
      
      _isConnected = true;
      _syncStatusController.add(SyncStatus.connected);
      
      // Send initial authentication
      _authenticate();
      
    } catch (e) {
      print('Failed to connect WebSocket: $e');
      _scheduleReconnect();
    }
  }
  
  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    // Only try to reconnect if WebSocket endpoints are available
    // For now, we know they're not, so don't spam reconnection attempts
    _reconnectTimer = Timer(const Duration(minutes: 5), () {
      if (!_isConnected) {
        print('🔄 Checking WebSocket availability...');
        _connectWebSocket();
      }
    });
  }
  
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_isConnected && _channel != null) {
        try {
          _channel!.sink.add(json.encode({'type': 'ping'}));
        } catch (e) {
          print('⚠️ Heartbeat failed: $e');
          _isConnected = false;
          _syncStatusController.add(SyncStatus.disconnected);
        }
      }
    });
  }
  
  void _authenticate() {
    if (_channel != null) {
      _channel!.sink.add(json.encode({
        'type': 'auth',
        'platform': 'flutter',
        'version': '1.0.0',
      }));
    }
  }
  
  void _handleWebSocketMessage(String message) {
    try {
      final data = json.decode(message);
      final type = data['type'] as String;
      
      switch (type) {
        case 'user_update':
          _handleUserUpdate(data['payload']);
          break;
        case 'document_update':
          _handleDocumentUpdate(data['payload']);
          break;
        case 'chat_message':
          _handleChatMessage(data['payload']);
          break;
        case 'sync_request':
          _handleSyncRequest(data['payload']);
          break;
        case 'pong':
          // Heartbeat response
          break;
        default:
          print('Unknown WebSocket message type: $type');
      }
    } catch (e) {
      print('Error handling WebSocket message: $e');
    }
  }
  
  void _handleUserUpdate(Map<String, dynamic> payload) {
    final user = User.fromJson(payload);
    _userUpdatesController.add(user);
    
    // Sync with ERPNext
    _syncUserToERPNext(user);
  }
  
  void _handleDocumentUpdate(Map<String, dynamic> payload) {
    final document = Document.fromJson(payload);
    _documentUpdatesController.add(document);
    
    // Sync with ERPNext
    _syncDocumentToERPNext(document);
  }
  
  void _handleChatMessage(Map<String, dynamic> payload) {
    final message = ChatMessage.fromJson(payload);
    _chatUpdatesController.add(message);
  }
  
  void _handleSyncRequest(Map<String, dynamic> payload) {
    final syncType = payload['sync_type'] as String;
    
    switch (syncType) {
      case 'full':
        performFullSync();
        break;
      case 'incremental':
        performIncrementalSync(payload['last_sync']);
        break;
    }
  }
  
  /// Sync user changes to ERPNext
  Future<void> _syncUserToERPNext(User user) async {
    try {
      if (user.role == 'student') {
        await _erpNextService.updateStudent(user);
      } else if (user.role == 'instructor') {
        await _erpNextService.updateInstructor(user);
      }
    } catch (e) {
      print('Failed to sync user to ERPNext: $e');
      _addToOfflineQueue(SyncOperation(
        type: 'user_update',
        data: user.toJson(),
        timestamp: DateTime.now(),
      ));
    }
  }
  
  /// Sync document changes to ERPNext
  Future<void> _syncDocumentToERPNext(Document document) async {
    try {
      await _erpNextService.updateDocument(document);
    } catch (e) {
      print('Failed to sync document to ERPNext: $e');
      _addToOfflineQueue(SyncOperation(
        type: 'document_update',
        data: document.toJson(),
        timestamp: DateTime.now(),
      ));
    }
  }
  
  /// Send updates from Flutter app to backend and web
  Future<void> sendUpdate(String type, Map<String, dynamic> data) async {
    final payload = {
      'type': type,
      'platform': 'flutter',
      'timestamp': DateTime.now().toIso8601String(),
      'data': data,
    };
    
    // Try to send via WebSocket first (if connected)
    bool sentViaWebSocket = false;
    if (_isConnected && _channel != null) {
      try {
        _channel!.sink.add(json.encode(payload));
        sentViaWebSocket = true;
        print('📡 Sync update sent via WebSocket: $type');
      } catch (e) {
        print('⚠️ WebSocket send failed: $e');
        _isConnected = false;
        _syncStatusController.add(SyncStatus.disconnected);
      }
    }
    
    // Try HTTP API as fallback or primary method
    if (!sentViaWebSocket) {
      try {
        await _dio.post('/api/sync/update', data: payload);
        print('📡 Sync update sent via HTTP: $type');
      } catch (e) {
        print('⚠️ HTTP sync endpoint not available: $e');
        // Add to offline queue for future processing
        _addToOfflineQueue(SyncOperation(
          type: type,
          data: data,
          timestamp: DateTime.now(),
        ));
        print('💾 Update queued for later sync');
      }
    }
  }
  
  /// Perform full synchronization
  Future<void> performFullSync() async {
    _syncStatusController.add(SyncStatus.syncing);
    
    try {
      // Trigger full sync via backend ERPNext endpoints
      final syncResponses = await Future.wait([
        _dio.post('/api/sync/erpnext/students').catchError((e) => null),
        _dio.post('/api/sync/erpnext/instructors').catchError((e) => null),
        _dio.post('/api/sync/erpnext/courses').catchError((e) => null),
        _dio.post('/api/sync/erpnext/programs').catchError((e) => null),
      ]);
      
      // Alternative: Use the all-in-one sync endpoint
      if (syncResponses.any((r) => r == null)) {
        await _dio.post('/api/sync/erpnext/all');
      }
      
      // Fetch updated data after sync
      final usersResponse = await _dio.get('/api/users');
      final documentsResponse = await _dio.get('/api/documents');
      final classesResponse = await _dio.get('/api/classes');
      final subjectsResponse = await _dio.get('/api/subjects');
      
      // Process users
      if (usersResponse.statusCode == 200) {
        final users = (usersResponse.data as List)
            .map((u) => User.fromJson(u))
            .toList();
        for (final user in users) {
          _userUpdatesController.add(user);
        }
      }
      
      // Process documents
      if (documentsResponse.statusCode == 200) {
        final documents = (documentsResponse.data as List)
            .map((d) => Document.fromJson(d))
            .toList();
        for (final doc in documents) {
          _documentUpdatesController.add(doc);
        }
      }
      
      _lastSuccessfulSync = DateTime.now();
      _syncStatusController.add(SyncStatus.completed);
      print('✅ Full sync completed successfully');
    } catch (e) {
      print('Full sync failed: $e');
      _syncStatusController.add(SyncStatus.error);
    }
  }
  
  /// Perform incremental synchronization
  Future<void> performIncrementalSync(String? lastSync) async {
    _syncStatusController.add(SyncStatus.syncing);
    
    try {
      // Trigger incremental sync
      await _dio.post('/api/sync/erpnext/trigger');
      
      // Get sync status
      final statusResponse = await _dio.get('/api/sync/erpnext/status');
      
      // Fetch changes since last sync
      final response = await _dio.get('/api/sync-logs', queryParameters: {
        'since': lastSync ?? DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
        'platform': 'flutter',
      });
      
      final changes = response.data['changes'] as Map<String, dynamic>;
      
      // Process user changes
      if (changes['users'] != null) {
        for (final userJson in changes['users']) {
          final user = User.fromJson(userJson);
          _userUpdatesController.add(user);
          await _syncUserToERPNext(user);
        }
      }
      
      // Process document changes
      if (changes['documents'] != null) {
        for (final docJson in changes['documents']) {
          final doc = Document.fromJson(docJson);
          _documentUpdatesController.add(doc);
          await _syncDocumentToERPNext(doc);
        }
      }
      
      _syncStatusController.add(SyncStatus.completed);
    } catch (e) {
      print('Incremental sync failed: $e');
      _syncStatusController.add(SyncStatus.error);
    }
  }
  
  /// Add operation to offline queue
  void _addToOfflineQueue(SyncOperation operation) {
    _offlineQueue.add(operation);
  }
  
  /// Process offline queue when connection is restored
  Future<void> _processOfflineQueue() async {
    if (_offlineQueue.isEmpty || !_isConnected) return;
    
    final operations = List<SyncOperation>.from(_offlineQueue);
    _offlineQueue.clear();
    
    for (final op in operations) {
      try {
        await sendUpdate(op.type, op.data);
      } catch (e) {
        print('Failed to process offline operation: $e');
        _offlineQueue.add(op); // Re-add to queue
      }
    }
  }
  
  /// Update user profile
  Future<void> updateUserProfile(User user) async {
    await sendUpdate('user_update', user.toJson());
  }
  
  /// Update document
  Future<void> updateDocument(Document document) async {
    await sendUpdate('document_update', document.toJson());
  }
  
  /// Send chat message
  Future<void> sendChatMessage(ChatMessage message) async {
    await sendUpdate('chat_message', message.toJson());
  }
  
  /// Get sync status
  SyncStatus get currentStatus => _isConnected 
      ? SyncStatus.connected 
      : SyncStatus.disconnected;
  
  /// Start continuous sync health monitoring
  void _startSyncHealthMonitoring() {
    _healthCheckTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      _performHealthCheck();
    });
    
    // Initial health check
    Future.delayed(const Duration(seconds: 10), () => _performHealthCheck());
  }
  
  /// Perform comprehensive sync health check
  Future<void> _performHealthCheck() async {
    if (!_syncEnabled) return;
    
    try {
      // Test backend connectivity with health endpoint
      final healthResponse = await _dio.get('/health').timeout(
        const Duration(seconds: 10),
      );
      
      // Also check sync status
      final syncStatusResponse = await _dio.get('/api/sync/erpnext/status').timeout(
        const Duration(seconds: 10),
      );
      
      // Get statistics for monitoring
      final statsResponse = await _dio.get('/api/statistics').timeout(
        const Duration(seconds: 10),
      );
      
      if (healthResponse.statusCode == 200) {
        _lastSuccessfulSync = DateTime.now();
        
        // Log statistics if available
        if (statsResponse.statusCode == 200) {
          final stats = statsResponse.data;
          print('🟢 Sync health check: Backend API healthy | Users: ${stats['total_users']} | Subjects: ${stats['total_subjects']} | Classes: ${stats['total_classes']}');
        } else {
          print('🟢 Sync health check: Backend API responding normally');
        }
        
        // Check if continuous sync is running
        if (syncStatusResponse.statusCode == 200) {
          final syncStatus = syncStatusResponse.data;
          if (syncStatus['sync_running'] != true) {
            // Start continuous sync if not running
            await _dio.post('/api/sync/erpnext/start').catchError((e) => null);
          }
        }
        
        // If sync was down, try to restore it
        if (_syncStatusController.hasListener) {
          _syncStatusController.add(SyncStatus.connected);
        }
        
        // Process any queued operations
        await _processOfflineQueue();
      } else {
        _handleSyncFailure('Backend API returned status ${healthResponse.statusCode}');
      }
    } catch (e) {
      _handleSyncFailure('Backend connectivity failed: $e');
    }
  }
  
  /// Handle sync failure and implement recovery
  void _handleSyncFailure(String reason) {
    print('🔴 Sync health check failed: $reason');
    
    // Add to sync status
    if (_syncStatusController.hasListener) {
      _syncStatusController.add(SyncStatus.error);
    }
    
    // Check if sync has been down for too long
    if (_lastSuccessfulSync != null) {
      final timeSinceLastSync = DateTime.now().difference(_lastSuccessfulSync!);
      
      if (timeSinceLastSync.inMinutes > 15) {
        print('⚠️ Sync has been down for ${timeSinceLastSync.inMinutes} minutes - attempting recovery');
        _attemptSyncRecovery();
      }
    }
  }
  
  /// Attempt to recover sync functionality
  Future<void> _attemptSyncRecovery() async {
    try {
      // Reinitialize connection
      _connectWebSocket();
      
      // Test with a simple API call
      final testResponse = await _dio.get('/api/subjects?limit=1');
      if (testResponse.statusCode == 200) {
        print('✅ Sync recovery successful');
        _lastSuccessfulSync = DateTime.now();
        _syncStatusController.add(SyncStatus.connected);
      }
    } catch (e) {
      print('❌ Sync recovery failed: $e');
      
      // Schedule another recovery attempt in 5 minutes
      Timer(const Duration(minutes: 5), () => _attemptSyncRecovery());
    }
  }
  
  /// Get sync health status
  Map<String, dynamic> getSyncHealthStatus() {
    final now = DateTime.now();
    final isHealthy = _lastSuccessfulSync != null && 
        now.difference(_lastSuccessfulSync!).inMinutes < 10;
    
    return {
      'healthy': isHealthy,
      'last_successful_sync': _lastSuccessfulSync?.toIso8601String(),
      'queue_size': _offlineQueue.length,
      'websocket_connected': _isConnected,
      'sync_enabled': _syncEnabled,
    };
  }

  void dispose() {
    _channel?.sink.close();
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _healthCheckTimer?.cancel();
    _userUpdatesController.close();
    _documentUpdatesController.close();
    _chatUpdatesController.close();
    _syncStatusController.close();
  }
}

/// Sync operation for offline queue
class SyncOperation {
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  
  SyncOperation({
    required this.type,
    required this.data,
    required this.timestamp,
  });
}

/// Sync status enum
enum SyncStatus {
  connected,
  disconnected,
  syncing,
  completed,
  error,
}

/// Extension for ERPNext service to handle updates
extension ERPNextSyncExtension on ERPNextService {
  Future<void> updateStudent(User user) async {
    // Implementation for updating student in ERPNext
    final dio = Dio();
    dio.options.baseUrl = AppConstants.erpNextBaseUrl;
    dio.options.headers = {
      'Authorization': 'token ${AppConstants.erpNextApiKey}:${AppConstants.erpNextApiSecret}',
    };
    
    await dio.put('/api/resource/Student/${user.id}', data: {
      'student_name': user.name,
      'student_email_id': user.email,
      'student_group': user.assignedClass,
    });
  }
  
  Future<void> updateInstructor(User user) async {
    // Implementation for updating instructor in ERPNext
    final dio = Dio();
    dio.options.baseUrl = AppConstants.erpNextBaseUrl;
    dio.options.headers = {
      'Authorization': 'token ${AppConstants.erpNextApiKey}:${AppConstants.erpNextApiSecret}',
    };
    
    await dio.put('/api/resource/Instructor/${user.id}', data: {
      'instructor_name': user.name,
      'email': user.email,
      'department': user.assignedClassSubjects?.map((cs) => cs.toJson()).toList(),
    });
  }
  
  Future<void> updateDocument(Document document) async {
    // Implementation for updating document in ERPNext
    final dio = Dio();
    dio.options.baseUrl = AppConstants.erpNextBaseUrl;
    dio.options.headers = {
      'Authorization': 'token ${AppConstants.erpNextApiKey}:${AppConstants.erpNextApiSecret}',
    };
    
    await dio.post('/api/resource/Course Material', data: {
      'title': document.title,
      'description': document.description,
      'course': document.subject,
      'student_group': document.className,
      'file_url': document.fileUrl,
    });
  }
}