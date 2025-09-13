import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/app_provider.dart';
import '../../models/chat_message.dart';
import '../../models/document.dart';
import '../../models/user.dart';
import '../../utils/logger.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with SingleTickerProviderStateMixin {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late AnimationController _animationController;
  bool _isTyping = false;
  
  // Chat mode selection
  String _chatMode = 'General Chat';
  String? _selectedSubject;
  String? _selectedClass;
  String? _selectedDocumentId;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();
    setState(() => _isTyping = true);
    _animationController.forward();

    final appProvider = Provider.of<AppProvider>(context, listen: false);
    await appProvider.sendChatMessage(message);

    setState(() => _isTyping = false);
    _animationController.reverse();
    _scrollToBottom();
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final theme = Theme.of(context);
    final isUser = message.isUser;
    
    return Container(
      margin: EdgeInsets.only(
        left: isUser ? 64 : 16,
        right: isUser ? 16 : 64,
        top: 4,
        bottom: 4,
      ),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                CircleAvatar(
                  radius: 16,
                  backgroundColor: theme.colorScheme.primary,
                  child: Icon(
                    Icons.psychology,
                    size: 18,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isUser 
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(18).copyWith(
                      bottomLeft: isUser ? const Radius.circular(18) : const Radius.circular(4),
                      bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        message.content,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isUser 
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      if (message.documentContext != null) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (isUser 
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.primary).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                message.documentContext!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isUser 
                                      ? theme.colorScheme.onPrimary
                                      : theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (isUser) ...[
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: theme.colorScheme.secondary,
                  child: Icon(
                    Icons.person,
                    size: 18,
                    color: theme.colorScheme.onSecondary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Padding(
            padding: EdgeInsets.only(
              left: isUser ? 0 : 40,
              right: isUser ? 40 : 0,
            ),
            child: Text(
              _formatTime(message.timestamp),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    final theme = Theme.of(context);
    
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - _animationController.value)),
          child: Opacity(
            opacity: _animationController.value,
            child: Container(
              margin: const EdgeInsets.only(left: 16, right: 64, bottom: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: theme.colorScheme.primary,
                    child: Icon(
                      Icons.psychology,
                      size: 18,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(18).copyWith(
                        bottomLeft: const Radius.circular(4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTypingDot(0),
                        const SizedBox(width: 4),
                        _buildTypingDot(1),
                        const SizedBox(width: 4),
                        _buildTypingDot(2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTypingDot(int index) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        final delay = index * 0.2;
        final animationValue = ((value - delay) / (1 - delay)).clamp(0.0, 1.0);
        final scale = 0.5 + 0.5 * (1 - (animationValue - 0.5).abs() * 2).clamp(0.0, 1.0);
        
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6),
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }

  Widget _buildContextInfo() {
    final appProvider = Provider.of<AppProvider>(context);
    final theme = Theme.of(context);
    final user = appProvider.currentUser;
    final documents = appProvider.documents;
    final allClasses = appProvider.classes;
    final allSubjects = appProvider.subjects;
    final isStudent = user?.role == 'student';
    final isInstructor = user?.role == 'instructor';
    
    // Debug output
    if (allClasses.isEmpty || allSubjects.isEmpty) {
      AppLogger.warning('⚠️ Chat Screen: Classes (${allClasses.length}) or Subjects (${allSubjects.length}) not loaded');
      AppLogger.info('User role: ${user?.role}');
    }
    
    // Get available subjects and classes based on user role
    Set<String> availableSubjects = {};
    Set<String> availableClasses = {};
    
    if (isStudent) {
      // Student: fixed class, get assigned subjects
      _selectedClass = user?.assignedClass ?? 'Class 10';
      
      // Get subjects for student's class
      if (user?.assignedSubjects != null && user!.assignedSubjects!.isNotEmpty) {
        availableSubjects = user.assignedSubjects!.toSet();
      } else {
        // Fallback to all subjects for the class
        availableSubjects = allSubjects.map((s) => s.name).toSet();
      }
    } else if (isInstructor) {
      // Instructor: get assigned classes and subjects
      if (user?.assignedClassSubjects != null && user!.assignedClassSubjects!.isNotEmpty) {
        // Get all assigned classes
        availableClasses = user.assignedClassSubjects!
            .map((cs) => cs.className)
            .where((c) => c.isNotEmpty)
            .toSet();
        
        // Get subjects for selected class
        if (_selectedClass != null) {
          final classSubject = user.assignedClassSubjects!
              .firstWhere((cs) => cs.className == _selectedClass,
                  orElse: () => ClassSubject(className: '', subjects: []));
          availableSubjects = classSubject.subjects.toSet();
        }
      } else {
        // Fallback to all classes and subjects
        availableClasses = allClasses.map((c) => c.name).toSet();
        if (_selectedClass != null) {
          availableSubjects = allSubjects.map((s) => s.name).toSet();
        }
      }
    } else if (appProvider.isAdmin) {
      // Admin: can see all classes and subjects
      availableClasses = allClasses.map((c) => c.name).toSet();
      if (_selectedClass != null) {
        availableSubjects = allSubjects.map((s) => s.name).toSet();
      }
    }
    
    // Get available documents based on selection
    List<Document> availableDocuments = [];
    if (_selectedClass != null && _selectedSubject != null) {
      availableDocuments = documents.where((doc) => 
        doc.className == _selectedClass && 
        doc.subject == _selectedSubject
      ).toList();
    }
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _chatMode == 'KB Chat' 
            ? theme.colorScheme.primaryContainer 
            : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chat Mode Selector
          Row(
            children: [
              Icon(
                _chatMode == 'KB Chat' ? Icons.library_books : Icons.chat_bubble_outline,
                size: 20,
                color: _chatMode == 'KB Chat' 
                    ? theme.colorScheme.onPrimaryContainer
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonFormField<String>(
                    value: _chatMode,
                    decoration: InputDecoration(
                      labelText: 'Chat Mode',
                      labelStyle: TextStyle(
                        color: _chatMode == 'KB Chat' 
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outline.withOpacity(0.5),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                    ),
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontSize: 14,
                    ),
                    dropdownColor: theme.colorScheme.surface,
                    items: const [
                      DropdownMenuItem(
                        value: 'General Chat',
                        child: Row(
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 18),
                            SizedBox(width: 8),
                            Text('General Chat - Platform Help'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'KB Chat',
                        child: Row(
                          children: [
                            Icon(Icons.library_books, size: 18),
                            SizedBox(width: 8),
                            Text('KB Chat - Document Learning'),
                          ],
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _chatMode = value!;
                        if (_chatMode == 'General Chat') {
                          // Clear document selection when switching to general
                          appProvider.selectDocument(null);
                          _selectedDocumentId = null;
                        }
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          
          // Document Selection (only for KB Chat mode)
          if (_chatMode == 'KB Chat') ...[
            const SizedBox(height: 12),
            
            // Show warning if no classes/subjects available
            if (availableClasses.isEmpty && !isStudent) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No classes available. Please check your connection or contact admin.',
                        style: TextStyle(color: Colors.orange[800], fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            
            // Class Selection/Display
            if (!isStudent && availableClasses.isNotEmpty) ...[
              // Instructor/Admin: Select Class
              DropdownButtonFormField<String?>(
                value: _selectedClass,
                decoration: InputDecoration(
                  labelText: 'Step 1: Select Class',
                  labelStyle: const TextStyle(fontSize: 12),
                  prefixIcon: const Icon(Icons.class_, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
                dropdownColor: theme.colorScheme.surface,
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Choose Class', style: TextStyle(fontSize: 13)),
                  ),
                  ...availableClasses.map((className) => 
                    DropdownMenuItem<String?>(
                      value: className,
                      child: Text(className, style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedClass = value;
                    _selectedSubject = null;
                    _selectedDocumentId = null;
                    appProvider.selectDocument(null);
                  });
                },
              ),
              const SizedBox(height: 8),
            ] else ...[
              // Student: Fixed Class Display
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: theme.colorScheme.outline.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.school, size: 16, color: theme.colorScheme.onSecondaryContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Class: ${_selectedClass ?? "Not assigned"}',
                        style: TextStyle(
                          color: theme.colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            
            // Subject Selection
            if (_selectedClass != null || isStudent) ...[
              DropdownButtonFormField<String?>(
                value: _selectedSubject,
                decoration: InputDecoration(
                  labelText: isStudent ? 'Select Subject' : 'Step 2: Select Subject',
                  labelStyle: const TextStyle(fontSize: 12),
                  prefixIcon: const Icon(Icons.book, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
                dropdownColor: theme.colorScheme.surface,
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Choose Subject', style: TextStyle(fontSize: 13)),
                  ),
                  ...availableSubjects.map((subject) => 
                    DropdownMenuItem<String?>(
                      value: subject,
                      child: Text(
                        subject.length > 30 ? '${subject.substring(0, 27)}...' : subject,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedSubject = value;
                    _selectedDocumentId = null;
                    appProvider.selectDocument(null);
                  });
                },
              ),
            ],
            
            // Document Selection
            if (_selectedSubject != null && availableDocuments.isNotEmpty) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                value: _selectedDocumentId,
                decoration: InputDecoration(
                  labelText: 'Step 3: Select Document',
                  labelStyle: const TextStyle(fontSize: 12),
                  prefixIcon: const Icon(Icons.description, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
                dropdownColor: theme.colorScheme.surface,
                isExpanded: true,
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Choose Document', style: TextStyle(fontSize: 13)),
                  ),
                  ...availableDocuments.map((doc) => 
                    DropdownMenuItem<String?>(
                      value: doc.id,
                      child: Text(
                        doc.title.length > 40 ? '${doc.title.substring(0, 37)}...' : doc.title,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedDocumentId = value;
                    if (value != null) {
                      final selectedDoc = availableDocuments.firstWhere((doc) => doc.id == value);
                      appProvider.selectDocument(selectedDoc);
                    } else {
                      appProvider.selectDocument(null);
                    }
                  });
                },
              ),
            ],
            
            // Show selected document info
            if (_selectedDocumentId != null && appProvider.currentDocument != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '📚 Ready to learn from: ${appProvider.currentDocument!.title}',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          
          // Mode Description
          const SizedBox(height: 8),
          Text(
            _chatMode == 'KB Chat' 
                ? (_selectedDocumentId != null 
                    ? 'Ask questions about the selected document'
                    : 'Select a document to start learning')
                : 'Ask about platform features and navigation',
            style: theme.textTheme.bodySmall?.copyWith(
              color: (_chatMode == 'KB Chat' 
                  ? theme.colorScheme.onPrimaryContainer 
                  : theme.colorScheme.onSurfaceVariant).withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appProvider = Provider.of<AppProvider>(context);
    final messages = appProvider.chatMessages;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (appProvider.isAdmin) {
              context.go('/admin/dashboard');
            } else if (appProvider.isInstructor) {
              context.go('/instructor/dashboard');
            } else {
              context.go('/student/dashboard');
            }
          },
        ),
        actions: [
          if (messages.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'clear') {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Clear Chat'),
                      content: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.9,
                        ),
                        child: const Text('Are you sure you want to clear all chat messages?'),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            appProvider.clearChat();
                          },
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  );
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'clear',
                  child: Row(
                    children: [
                      Icon(Icons.clear_all),
                      SizedBox(width: 8),
                      Text('Clear Chat'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // Context Info
          _buildContextInfo(),
          
          // Chat Messages
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.psychology_outlined,
                          size: 64,
                          color: theme.colorScheme.onSurface.withOpacity(0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _chatMode == 'KB Chat' && appProvider.hasDocumentContext 
                              ? 'Ask me about the document!'
                              : 'General AI Assistant',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _chatMode == 'KB Chat' && appProvider.hasDocumentContext
                              ? 'I can help you understand the content, explain concepts,\nand answer questions about this material.'
                              : 'I can help with platform navigation and general questions.\nSwitch to KB Chat mode to learn about course content.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _chatMode == 'KB Chat' && appProvider.hasDocumentContext ? [
                            _buildSuggestedPrompt('Explain this concept'),
                            _buildSuggestedPrompt('Summarize the document'),
                            _buildSuggestedPrompt('Test my understanding'),
                            _buildSuggestedPrompt('Key points summary'),
                          ] : [
                            _buildSuggestedPrompt('How to navigate?'),
                            _buildSuggestedPrompt('Upload documents'),
                            _buildSuggestedPrompt('View my progress'),
                            _buildSuggestedPrompt('Platform features'),
                          ],
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == messages.length && _isTyping) {
                        return _buildTypingIndicator();
                      }
                      return _buildMessageBubble(messages[index]);
                    },
                  ),
          ),
          
          // Message Input
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                ),
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainer,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                    textInputAction: TextInputAction.send,
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton(
                  onPressed: appProvider.isLoading ? null : _sendMessage,
                  mini: true,
                  child: appProvider.isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestedPrompt(String prompt) {
    return ActionChip(
      label: Text(prompt),
      onPressed: () {
        _messageController.text = prompt;
        _sendMessage();
      },
    );
  }
}