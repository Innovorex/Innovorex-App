import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../providers/app_provider.dart';
import '../../models/document.dart';
import '../../models/user.dart';

class KnowledgeBaseScreen extends StatefulWidget {
  const KnowledgeBaseScreen({super.key});

  @override
  State<KnowledgeBaseScreen> createState() => _KnowledgeBaseScreenState();
}

class _KnowledgeBaseScreenState extends State<KnowledgeBaseScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedSubject;
  String? _selectedClass;
  bool _isClassSubjectSelected = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Document> _filterDocuments(List<Document> documents) {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final user = appProvider.currentUser;
    
    return documents.where((doc) {
      // First apply role-based filtering
      bool roleAllowed = true;
      
      if (user != null) {
        if (user.role == 'student') {
          // Students can only see documents for their assigned class and subjects
          roleAllowed = (user.assignedClass == null || doc.className == user.assignedClass) &&
                       (user.assignedSubjects == null || user.assignedSubjects!.contains(doc.subject));
        } else if (user.role == 'instructor') {
          // Instructors can only see documents for classes/subjects they teach
          if (user.assignedClassSubjects != null) {
            roleAllowed = user.assignedClassSubjects!.any((cs) =>
                cs.className == doc.className && cs.subjects.contains(doc.subject));
          } else {
            roleAllowed = false;
          }
        }
        // Admins can see all documents (roleAllowed remains true)
      }
      
      if (!roleAllowed) return false;
      
      // Then apply search and filter criteria
      final matchesSearch = _searchQuery.isEmpty ||
          doc.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          doc.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          doc.tags.any((tag) => tag.toLowerCase().contains(_searchQuery.toLowerCase()));
      
      final matchesSubject = _selectedSubject == null || _selectedSubject!.isEmpty || doc.subject == _selectedSubject;
      final matchesClass = _selectedClass == null || _selectedClass!.isEmpty || doc.className == _selectedClass;
      
      return matchesSearch && matchesSubject && matchesClass;
    }).toList();
  }

  Future<void> _uploadDocument() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    
    if (!appProvider.isInstructor && !appProvider.isAdmin) {
      Fluttertoast.showToast(
        msg: "Only instructors and admins can upload documents",
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'md'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    
    if (!mounted) return;
    
    _showUploadDialog(file);
  }

  void _showUploadDialog(PlatformFile file) {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final user = appProvider.currentUser;
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final tagsController = TextEditingController();
    
    // Get available classes and subjects for the instructor
    List<String> availableClasses = [];
    List<String> availableSubjects = [];
    String? selectedClass = _selectedClass;  // Pre-fill from current selection
    String? selectedSubject = _selectedSubject;  // Pre-fill from current selection
    
    if (user != null && user.role == 'instructor' && user.assignedClassSubjects != null) {
      // Get unique classes and subjects
      final classSet = <String>{};
      final subjectSet = <String>{};
      for (var cs in user.assignedClassSubjects!) {
        classSet.add(cs.className);
        subjectSet.addAll(cs.subjects);
      }
      availableClasses = classSet.toList()..sort();
      availableSubjects = subjectSet.toList()..sort();
    } else if (user != null && user.role == 'admin') {
      // Admins can use any class/subject
      availableClasses = appProvider.classes.map((c) => c.name).toList()..sort();
      availableSubjects = appProvider.subjects.map((s) => s.name).toList()..sort();
    }
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upload Document'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedClass,
                decoration: InputDecoration(
                  labelText: 'Class *',
                  border: const OutlineInputBorder(),
                  filled: user?.role == 'instructor',
                  fillColor: user?.role == 'instructor' ? Colors.grey[200] : null,
                ),
                items: availableClasses.map((className) => 
                  DropdownMenuItem(
                    value: className,
                    child: Text(className),
                  ),
                ).toList(),
                onChanged: user?.role == 'instructor' ? null : (value) {
                  selectedClass = value;
                  // Filter subjects based on selected class for instructors
                  if (user?.role == 'instructor' && user?.assignedClassSubjects != null) {
                    final classSubject = user!.assignedClassSubjects!
                        .firstWhere((cs) => cs.className == value, 
                            orElse: () => ClassSubject(className: '', subjects: []));
                    if (classSubject.subjects.isNotEmpty) {
                      availableSubjects = classSubject.subjects.toList()..sort();
                      selectedSubject = null; // Reset subject selection
                    }
                  }
                },
                validator: (value) => value == null ? 'Please select a class' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedSubject,
                decoration: InputDecoration(
                  labelText: 'Subject *',
                  border: const OutlineInputBorder(),
                  filled: user?.role == 'instructor',
                  fillColor: user?.role == 'instructor' ? Colors.grey[200] : null,
                ),
                items: availableSubjects.map((subject) => 
                  DropdownMenuItem(
                    value: subject,
                    child: Text(subject),
                  ),
                ).toList(),
                onChanged: user?.role == 'instructor' ? null : (value) {
                  selectedSubject = value;
                },
                validator: (value) => value == null ? 'Please select a subject' : null,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (comma separated)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'File: ${file.name}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (titleController.text.isEmpty ||
                  selectedClass == null ||
                  selectedSubject == null) {
                Fluttertoast.showToast(
                  msg: "Please fill in all required fields",
                  backgroundColor: Colors.red,
                  textColor: Colors.white,
                );
                return;
              }

              Navigator.of(context).pop();

              final appProvider = Provider.of<AppProvider>(context, listen: false);
              
              try {
                await appProvider.uploadDocument(
                  title: titleController.text,
                  description: descriptionController.text,
                  className: selectedClass!,
                  subject: selectedSubject!,
                  fileType: file.extension ?? '',
                  fileContent: file.bytes!,
                  fileSize: file.size,
                  tags: tagsController.text
                      .split(',')
                      .map((tag) => tag.trim())
                      .where((tag) => tag.isNotEmpty)
                      .toList(),
                );

                Fluttertoast.showToast(
                  msg: "Document uploaded successfully",
                  backgroundColor: Colors.green,
                  textColor: Colors.white,
                );
              } catch (e) {
                Fluttertoast.showToast(
                  msg: "Upload failed: $e",
                  backgroundColor: Colors.red,
                  textColor: Colors.white,
                );
              }
            },
            child: const Text('Upload'),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentCard(Document document) {
    final theme = Theme.of(context);
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          appProvider.selectDocument(document);
          _showDocumentViewer(document);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _getFileTypeColor(document.fileType).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _getFileTypeIcon(document.fileType),
                        color: _getFileTypeColor(document.fileType),
                      ),
                    ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          document.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (document.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            document.description,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _buildTag(document.subject, Colors.blue),
                            _buildTag(document.className, Colors.green),
                            ...document.tags.take(3).map(
                              (tag) => _buildTag(tag, Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (appProvider.isInstructor || appProvider.isAdmin)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'delete') {
                          _confirmDelete(document);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.person,
                    size: 16,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    document.uploadedByName,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(document.uploadedAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatFileSize(document.fileSize),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Color _getFileTypeColor(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
        return Colors.blue;
      case 'txt':
        return Colors.grey;
      case 'md':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getFileTypeIcon(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'txt':
        return Icons.text_snippet;
      case 'md':
        return Icons.code;
      default:
        return Icons.insert_drive_file;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _confirmDelete(Document document) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text('Are you sure you want to delete "${document.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final appProvider = Provider.of<AppProvider>(context, listen: false);
              await appProvider.deleteDocument(document.id);
              Fluttertoast.showToast(
                msg: "Document deleted successfully",
                backgroundColor: Colors.green,
                textColor: Colors.white,
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showDocumentViewer(Document document) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(document.title),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
          body: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.preview, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('Document preview will be implemented here'),
                Text('using syncfusion_flutter_pdfviewer for PDFs'),
                Text('and flutter_markdown for markdown files'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(List<Document> documents) {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    
    // Get available subjects and classes based on user role
    List<String> subjects = [];
    List<String> classes = [];
    
    if (user != null) {
      if (user.role == 'student') {
        // Students see only their assigned subjects and class
        if (user.assignedSubjects != null) {
          subjects = user.assignedSubjects!.toList()..sort();
        }
        if (user.assignedClass != null) {
          classes = [user.assignedClass!];
        }
      } else if (user.role == 'instructor') {
        // Instructors see subjects and classes they teach
        if (user.assignedClassSubjects != null) {
          // Get all unique subjects from instructor's assignments
          final subjectSet = <String>{};
          final classSet = <String>{};
          for (var classSubject in user.assignedClassSubjects!) {
            classSet.add(classSubject.className);
            subjectSet.addAll(classSubject.subjects);
          }
          subjects = subjectSet.toList()..sort();
          classes = classSet.toList()..sort();
        }
      } else if (user.role == 'admin') {
        // Admins see all subjects and classes from documents
        subjects = documents.map((d) => d.subject).toSet().toList()..sort();
        classes = documents.map((d) => d.className).toSet().toList()..sort();
      }
    }
    
    // If no subjects/classes assigned, show message
    if (subjects.isEmpty && classes.isEmpty && user?.role != 'admin') {
      return Card(
        margin: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(
                Icons.info_outline,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 8),
              Text(
                user?.role == 'student' 
                  ? 'No subjects or classes assigned to you yet'
                  : 'No subjects or classes assigned to teach yet',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Please contact your administrator for access',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filters',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            if (user?.role == 'student') ...[
              // For students: Class is fixed, only select subject
              Row(
                children: [
                  Expanded(
                    child: Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(Icons.class_, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              'Class: ${_selectedClass ?? user?.assignedClass ?? "Not assigned"}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      value: _selectedSubject,
                      decoration: InputDecoration(
                        labelText: 'Select Subject to Study',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        filled: true,
                        fillColor: _selectedSubject != null ? Theme.of(context).colorScheme.primaryContainer : null,
                      ),
                      items: subjects.toSet().map((subject) => DropdownMenuItem<String?>(
                        value: subject,
                        child: Text(subject),
                      )).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedSubject = value;
                          if (value != null) {
                            // When student selects a subject, find the related document
                            final relatedDocs = documents.where((doc) => 
                              doc.subject == value && 
                              doc.className == _selectedClass
                            ).toList();
                            
                            if (relatedDocs.isNotEmpty) {
                              // Set the document context for LLM
                              appProvider.selectDocument(relatedDocs.first);
                              // Navigate to chat with document context
                              context.go('/student/chat');
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('No learning materials available for $value'),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          }
                        });
                      },
                    ),
                  ),
                ],
              ),
            ] else if (user?.role == 'instructor') ...[
              // For instructors: Select class first, then subject
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          value: _selectedClass,
                          decoration: InputDecoration(
                            labelText: 'Step 1: Select Class',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            filled: _selectedClass != null,
                            fillColor: _selectedClass != null ? Theme.of(context).colorScheme.primaryContainer : null,
                          ),
                          items: classes.toSet().map((className) => DropdownMenuItem<String?>(
                            value: className,
                            child: Text(className),
                          )).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedClass = value;
                              _selectedSubject = null; // Reset subject when class changes
                              _isClassSubjectSelected = false;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_selectedClass != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            value: _selectedSubject,
                            decoration: InputDecoration(
                              labelText: 'Step 2: Select Subject',
                              border: const OutlineInputBorder(),
                              isDense: true,
                              filled: _selectedSubject != null,
                              fillColor: _selectedSubject != null ? Theme.of(context).colorScheme.primaryContainer : null,
                            ),
                            items: () {
                              // Filter subjects based on selected class for instructor
                              if (user?.assignedClassSubjects != null) {
                                final classSubject = user!.assignedClassSubjects!
                                    .firstWhere((cs) => cs.className == _selectedClass,
                                        orElse: () => ClassSubject(className: '', subjects: []));
                                return classSubject.subjects.map((subject) => 
                                  DropdownMenuItem<String?>(
                                    value: subject,
                                    child: Text(subject),
                                  )
                                ).toList();
                              }
                              return <DropdownMenuItem<String?>>[];
                            }(),
                            onChanged: (value) {
                              setState(() {
                                _selectedSubject = value;
                                _isClassSubjectSelected = value != null;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ] else ...[
              // For admin: Show both dropdowns
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      value: _selectedClass,
                      decoration: const InputDecoration(
                        labelText: 'Class',
                        border: OutlineInputBorder(),
                        isDense: true,
                        hintText: 'All Classes',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('All Classes')),
                        ...classes.toSet().map((className) => DropdownMenuItem<String?>(
                          value: className,
                          child: Text(className),
                        )),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedClass = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      value: _selectedSubject,
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        border: OutlineInputBorder(),
                        isDense: true,
                        hintText: 'All Subjects',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('All Subjects')),
                        ...subjects.toSet().map((subject) => DropdownMenuItem<String?>(
                          value: subject,
                          child: Text(subject),
                        )),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedSubject = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final documents = appProvider.documents;
    final filteredDocuments = _filterDocuments(documents);
    
    // For students, automatically set their class
    if (user?.role == 'student' && user?.assignedClass != null && _selectedClass == null) {
      _selectedClass = user!.assignedClass;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(user?.role == 'student' ? 'Learning Portal' : 'Knowledge Base'),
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search documents...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainer,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _buildFilters(documents),
          
          // Results header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${filteredDocuments.length} document${filteredDocuments.length != 1 ? 's' : ''} found',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                if (appProvider.isInstructor || appProvider.isAdmin)
                  TextButton.icon(
                    onPressed: _uploadDocument,
                    icon: const Icon(Icons.add),
                    label: const Text('Upload'),
                  ),
              ],
            ),
          ),
          
          // Documents list
          Expanded(
            child: filteredDocuments.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.library_books_outlined,
                          size: 64,
                          color: theme.colorScheme.onSurface.withOpacity(0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty || (_selectedSubject != null && _selectedSubject!.isNotEmpty) || (_selectedClass != null && _selectedClass!.isNotEmpty)
                              ? 'No documents match your filters'
                              : 'No documents available',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty || (_selectedSubject != null && _selectedSubject!.isNotEmpty) || (_selectedClass != null && _selectedClass!.isNotEmpty)) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                                _selectedSubject = null;
                                _selectedClass = null;
                                _searchController.clear();
                              });
                            },
                            child: const Text('Clear filters'),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: filteredDocuments.length,
                    itemBuilder: (context, index) {
                      return _buildDocumentCard(filteredDocuments[index]);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: () {
        if (user?.role == 'instructor') {
          // For instructors, show upload button only when both class and subject are selected
          if (_selectedClass != null && _selectedSubject != null) {
            return FloatingActionButton.extended(
              onPressed: _uploadDocument,
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload Document'),
              backgroundColor: theme.colorScheme.primary,
            );
          } else {
            return FloatingActionButton.extended(
              onPressed: null,
              icon: const Icon(Icons.info_outline),
              label: Text(_selectedClass == null 
                ? 'Select class first' 
                : 'Select subject to upload'),
              backgroundColor: Colors.grey,
            );
          }
        } else if (user?.role == 'admin') {
          // Admin can always upload
          return FloatingActionButton.extended(
            onPressed: _uploadDocument,
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload Document'),
          );
        }
        // Students don't get upload button
        return null;
      }(),
    );
  }
}