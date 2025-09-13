import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/user.dart';
import '../../services/database_service.dart';
import '../../utils/logger.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  String _selectedRole = 'student';
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _selectedClass;
  List<String> _selectedSubjects = [];
  List<ClassSubject> _instructorClassSubjects = [];
  
  // Database sync
  bool _isLoading = false;
  List<Map<String, dynamic>> _dbUsers = [];
  List<Map<String, dynamic>> _dbClasses = [];
  List<Map<String, dynamic>> _dbSubjects = [];
  
  // Search and filter controllers
  final _searchController = TextEditingController();
  String _filterRole = 'all';
  String _searchQuery = '';
  
  // Tab controller for Users, Classes, Subjects
  late TabController _tabController;
  
  // Controllers for class/subject management
  final _classNameController = TextEditingController();
  final _subjectNameController = TextEditingController();
  final _subjectCodeController = TextEditingController();
  
  List<String> _availableClasses = [
    'Class 6', 'Class 7', 'Class 8', 'Class 9', 'Class 10',
    'Class 11', 'Class 12',
    'Grade 6', 'Grade 7', 'Grade 8', 'Grade 9', 'Grade 10',
    'Grade 11', 'Grade 12',
    'Grade 6-A', 'Grade 7-A', 'Grade 8-A', 'Grade 9-A', 'Grade 10-A',
    'Grade 11-A', 'Grade 12-A',
    'Grade 6-B', 'Grade 7-B', 'Grade 8-B', 'Grade 9-B', 'Grade 10-B',
    'Grade 11-B', 'Grade 12-B',
  ];
  
  List<String> _availableSubjects = [
    'Mathematics', 'Science', 'English', 'History', 'Geography',
    'Physics', 'Chemistry', 'Biology', 'Computer Science',
    'Economics', 'Business Studies', 'Accountancy',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
    _loadDatabaseData();
  }
  
  Future<void> _loadDatabaseData() async {
    setState(() => _isLoading = true);
    try {
      // Load users from database
      final usersData = await DatabaseService.getAllUsers();
      _dbUsers = List<Map<String, dynamic>>.from(usersData['users'] ?? []);
      
      // Sync users with local storage
      if (_dbUsers.isNotEmpty) {
        final appProvider = Provider.of<AppProvider>(context, listen: false);
        for (var dbUser in _dbUsers) {
          // Convert database user to local User model
          final user = User(
            id: dbUser['id'].toString(),
            email: dbUser['email'] ?? '',
            name: dbUser['full_name'] ?? dbUser['username'] ?? '',
            role: dbUser['role'] ?? 'student',
            password: 'Innovorex@123', // Default password for display
          );
          
          // Check if user exists locally, if not add it
          if (!appProvider.allUsers.any((u) => u.email == user.email)) {
            appProvider.addUser(user);
          }
        }
      }
      
      // Load classes from database
      final classesData = await DatabaseService.getAllClasses();
      _dbClasses = List<Map<String, dynamic>>.from(classesData['classes'] ?? []);
      
      // Load subjects from database
      final subjectsData = await DatabaseService.getAllSubjects();
      _dbSubjects = List<Map<String, dynamic>>.from(subjectsData['subjects'] ?? []);
      
      // Update available classes and subjects from database
      if (_dbClasses.isNotEmpty) {
        _availableClasses = _dbClasses.map((c) => c['name']?.toString() ?? c['class_name']?.toString() ?? '').where((name) => name.isNotEmpty).toList();
      }
      if (_dbSubjects.isNotEmpty) {
        _availableSubjects = _dbSubjects.map((s) => s['name']?.toString() ?? s['subject_name']?.toString() ?? '').where((name) => name.isNotEmpty).toList();
      }
      
      setState(() => _isLoading = false);
    } catch (e) {
      AppLogger.error('Error loading database data', e);
      setState(() => _isLoading = false);
      
      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Note: Using local data. Backend connection: ${e.toString().contains('200') ? 'Connected' : 'Limited'}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _searchController.dispose();
    _classNameController.dispose();
    _subjectNameController.dispose();
    _subjectCodeController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _addUser() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Create user in database
        final result = await DatabaseService.createUser(
          email: _emailController.text,
          password: _passwordController.text,
          role: _selectedRole,
          name: _nameController.text,
        );
        
        final userId = result['id'] ?? DateTime.now().millisecondsSinceEpoch;
        
        // Enroll in classes/subjects if needed
        if (_selectedRole == 'student' && _selectedClass != null) {
          final classData = _dbClasses.firstWhere(
            (c) => c['name'] == _selectedClass || c['class_name'] == _selectedClass,
            orElse: () => {'id': null},
          );
          final classId = classData['id'];
          
          if (classId != null) {
            try {
              await DatabaseService.enrollUserInClass(userId is int ? userId : int.tryParse(userId.toString()) ?? 0, classId);
            } catch (e) {
              AppLogger.warning('Enrollment error (non-critical): $e');
            }
          }
          
          // Enroll in subjects
          for (String subject in _selectedSubjects) {
            final subjectData = _dbSubjects.firstWhere(
              (s) => s['name'] == subject || s['subject_name'] == subject,
              orElse: () => {'id': null},
            );
            final subjectId = subjectData['id'];
            
            if (subjectId != null) {
              try {
                await DatabaseService.enrollUserInSubject(userId is int ? userId : int.tryParse(userId.toString()) ?? 0, subjectId);
              } catch (e) {
                AppLogger.warning('Subject enrollment error (non-critical): $e');
              }
            }
          }
        }
        
        // Also add to local storage
        final user = User(
          id: userId.toString(),
          email: _emailController.text,
          name: _nameController.text,
          role: _selectedRole,
          assignedClass: _selectedRole == 'student' ? _selectedClass : null,
          assignedSubjects: _selectedRole == 'student' ? _selectedSubjects : null,
          assignedClassSubjects: _selectedRole == 'instructor' ? _instructorClassSubjects : null,
          password: _passwordController.text,
        );
        
        Provider.of<AppProvider>(context, listen: false).addUser(user);
        
        // Reset form
        _nameController.clear();
        _emailController.clear();
        _passwordController.clear();
        setState(() {
          _selectedClass = null;
          _selectedSubjects = [];
          _instructorClassSubjects = [];
        });
        
        // Reload database data
        await _loadDatabaseData();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User ${user.name} added successfully to database')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding user: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _editUser(User user) {
    // Prevent editing admin users
    if (user.role == 'admin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Admin user cannot be edited. Only one admin is allowed in the system.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    _nameController.text = user.name;
    _emailController.text = user.email;
    _passwordController.text = ''; // Clear password field for editing
    setState(() {
      // Use role as is
      _selectedRole = user.role;
      // Ensure the assigned class is in the available classes list
      if (user.assignedClass != null && !_availableClasses.contains(user.assignedClass!)) {
        _selectedClass = null; // Reset to null if not in list
      } else {
        _selectedClass = user.assignedClass;
      }
      _selectedSubjects = user.assignedSubjects ?? [];
      _instructorClassSubjects = user.assignedClassSubjects ?? [];
    });
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit User: ${user.name}'),
        content: SingleChildScrollView(
          child: _buildUserForm(isEditing: true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                final updatedUser = User(
                  id: user.id,
                  email: _emailController.text,
                  name: _nameController.text,
                  role: _selectedRole,
                  assignedClass: _selectedRole == 'student' ? _selectedClass : null,
                  assignedSubjects: _selectedRole == 'student' ? _selectedSubjects : null,
                  assignedClassSubjects: _selectedRole == 'instructor' ? _instructorClassSubjects : null,
                  password: _passwordController.text.isNotEmpty ? _passwordController.text : user.password,
                );
                
                AppLogger.info('🔄 Updating user: ${updatedUser.email}');
                AppLogger.info('  Role: ${updatedUser.role}');
                if (updatedUser.role == 'instructor' && updatedUser.assignedClassSubjects != null) {
                  AppLogger.info('  Class-Subject assignments:');
                  for (var cs in updatedUser.assignedClassSubjects!) {
                    AppLogger.info('    ${cs.className}: ${cs.subjects.join(", ")}');
                  }
                }
                
                Provider.of<AppProvider>(context, listen: false).updateUser(updatedUser);
                Navigator.pop(context);
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('User ${updatedUser.name} updated successfully')),
                );
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Widget _buildUserForm({bool isEditing = false}) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name field
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a name';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          
          // Email field
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter an email';
              }
              if (!value.contains('@')) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          
          // Password field
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: isEditing ? 'Password (leave empty to keep current)' : 'Password',
              border: const OutlineInputBorder(),
              helperText: isEditing ? 'Only fill if you want to change the password' : null,
            ),
            validator: (value) {
              // For editing, password is optional
              if (isEditing) {
                if (value != null && value.isNotEmpty && value.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null; // Optional for editing
              }
              // For creating new user, password is required
              if (value == null || value.isEmpty) {
                return 'Please enter a password';
              }
              if (value.length < 6) {
                return 'Password must be at least 6 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          
          // Role selection - Admin role removed (only one admin allowed)
          DropdownButtonFormField<String>(
            value: (_selectedRole == 'student' || _selectedRole == 'instructor') ? _selectedRole : 'student',
            decoration: const InputDecoration(
              labelText: 'Role',
              border: OutlineInputBorder(),
              helperText: 'Only Student and Instructor roles can be added',
            ),
            items: const [
              DropdownMenuItem(value: 'student', child: Text('Student')),
              DropdownMenuItem(value: 'instructor', child: Text('Instructor')),
            ],
            onChanged: (value) {
              setState(() {
                _selectedRole = value!;
                _selectedClass = null;
                _selectedSubjects = [];
                _instructorClassSubjects = [];
              });
            },
          ),
          const SizedBox(height: 16),
          
          // Student-specific fields
          if (_selectedRole == 'student') ...[
            DropdownButtonFormField<String>(
              value: _selectedClass != null && _availableClasses.contains(_selectedClass) 
                  ? _selectedClass 
                  : null,
              decoration: const InputDecoration(
                labelText: 'Assigned Class',
                border: OutlineInputBorder(),
                hintText: 'Select a class',
              ),
              items: _availableClasses
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedClass = value;
                });
              },
              validator: (value) {
                if (_selectedRole == 'student' && value == null) {
                  return 'Please select a class for the student';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            const Text('Assigned Subjects:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _availableSubjects.map((subject) {
                final isSelected = _selectedSubjects.contains(subject);
                return FilterChip(
                  label: Text(subject),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedSubjects.add(subject);
                      } else {
                        _selectedSubjects.remove(subject);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
          
          // Instructor-specific fields
          if (_selectedRole == 'instructor') ...[
            const Text('Class-Subject Assignments:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            
            // Show current assignments if any
            if (_instructorClassSubjects.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current Assignments:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ..._instructorClassSubjects.map((cs) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '• ${cs.className}: ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Expanded(
                            child: Text(
                              cs.subjects.join(', '),
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            
            // Add class-subject button
            OutlinedButton.icon(
              onPressed: _addClassSubjectPair,
              icon: const Icon(Icons.add),
              label: const Text('Add Class-Subject'),
            ),
            const SizedBox(height: 8),
            
            // List of class-subject pairs with delete option
            ..._instructorClassSubjects.map((cs) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                title: Text(cs.className),
                subtitle: Text('Subjects: ${cs.subjects.join(', ')}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  onPressed: () {
                    setState(() {
                      _instructorClassSubjects.remove(cs);
                    });
                  },
                ),
              ),
            )),
          ],
        ],
      ),
    );
  }

  void _addClassSubjectPair() {
    String? selectedClass;
    List<String> selectedSubjects = [];
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Class-Subject Assignment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                value: selectedClass,
                decoration: const InputDecoration(
                  labelText: 'Class',
                  border: OutlineInputBorder(),
                ),
                items: _availableClasses
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (value) {
                  setDialogState(() {
                    selectedClass = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              const Text('Subjects:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    children: _availableSubjects.map((subject) {
                      final isSelected = selectedSubjects.contains(subject);
                      return FilterChip(
                        label: Text(subject),
                        selected: isSelected,
                        onSelected: (selected) {
                          setDialogState(() {
                            if (selected) {
                              selectedSubjects.add(subject);
                            } else {
                              selectedSubjects.remove(subject);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (selectedClass != null && selectedSubjects.isNotEmpty) {
                  setState(() {
                    _instructorClassSubjects.add(ClassSubject(
                      className: selectedClass!,
                      subjects: selectedSubjects,
                    ));
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  // Filter users based on search and role
  List<User> _getFilteredUsers(List<User> users) {
    return users.where((user) {
      // Filter by role
      if (_filterRole != 'all' && user.role != _filterRole) {
        return false;
      }
      
      // Filter by search query
      if (_searchQuery.isNotEmpty) {
        final searchLower = _searchQuery.toLowerCase();
        return user.name.toLowerCase().contains(searchLower) ||
               user.email.toLowerCase().contains(searchLower) ||
               (user.assignedClass?.toLowerCase().contains(searchLower) ?? false);
      }
      
      return true;
    }).toList();
  }
  
  // Add new class
  void _addClass(AppProvider appProvider) {
    _classNameController.clear();
    final classCodeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Class'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _classNameController,
              decoration: const InputDecoration(
                labelText: 'Class Name',
                hintText: 'e.g., Grade 10-A',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: classCodeController,
              decoration: const InputDecoration(
                labelText: 'Class Code',
                hintText: 'e.g., G10A',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (_classNameController.text.isNotEmpty && classCodeController.text.isNotEmpty) {
                try {
                  // Add to database
                  await DatabaseService.createClass(
                    className: _classNameController.text,
                    classCode: classCodeController.text,
                  );
                  
                  // Reload data
                  await _loadDatabaseData();
                  
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Class "${_classNameController.text}" added to database')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
  
  // Add new subject
  void _addSubject(AppProvider appProvider) {
    _subjectNameController.clear();
    _subjectCodeController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Subject'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _subjectNameController,
              decoration: const InputDecoration(
                labelText: 'Subject Name',
                hintText: 'e.g., Advanced Mathematics',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _subjectCodeController,
              decoration: const InputDecoration(
                labelText: 'Subject Code',
                hintText: 'e.g., MATH-101',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (_subjectNameController.text.isNotEmpty && _subjectCodeController.text.isNotEmpty) {
                try {
                  // Add to database
                  await DatabaseService.createSubject(
                    subjectName: _subjectNameController.text,
                    subjectCode: _subjectCodeController.text,
                  );
                  
                  // Reload data
                  await _loadDatabaseData();
                  
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Subject "${_subjectNameController.text}" added to database')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final users = appProvider.allUsers;
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;

    return Container(
      color: Colors.grey[100],
      child: Column(
        children: [
          // Header with Tabs
          Container(
            color: Colors.white,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(isMobile ? 16 : 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'User & Data Management',
                                  style: TextStyle(
                                    fontSize: isMobile ? 20 : 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                if (_isLoading)
                                  const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                if (!_isLoading && _dbUsers.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.green.withOpacity(0.3)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.cloud_done, size: 16, color: Colors.green),
                                        const SizedBox(width: 4),
                                        Text(
                                          'DB Synced',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.green[700],
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Manage users, classes, and subjects (DB: ${_dbUsers.length} users, ${_dbClasses.length} classes, ${_dbSubjects.length} subjects)',
                              style: TextStyle(
                                fontSize: isMobile ? 12 : 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  labelColor: Theme.of(context).primaryColor,
                  unselectedLabelColor: Colors.grey[600],
                  indicatorColor: Theme.of(context).primaryColor,
                  tabs: const [
                    Tab(text: 'Users'),
                    Tab(text: 'Classes'),
                    Tab(text: 'Subjects'),
                  ],
                ),
              ],
            ),
          ),
          
          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Users Tab
                _buildUsersTab(users, isMobile),
                // Classes Tab
                _buildClassesTab(isMobile),
                // Subjects Tab
                _buildSubjectsTab(isMobile),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildUsersTab(List<User> users, bool isMobile) {
    final filteredUsers = _getFilteredUsers(users);
    
    return Column(
      children: [
        // Search and Filter Bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by name, email, or class...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Add New User'),
                          content: SingleChildScrollView(
                            child: _buildUserForm(isEditing: false),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () {
                                _addUser();
                                Navigator.pop(context);
                              },
                              child: const Text('Add User'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: Text(isMobile ? 'Add' : 'Add User'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Role Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text('Filter by role: '),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _filterRole == 'all',
                      onSelected: (selected) {
                        setState(() {
                          _filterRole = 'all';
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Students (${users.where((u) => u.role == 'student').length})'),
                      selected: _filterRole == 'student',
                      onSelected: (selected) {
                        setState(() {
                          _filterRole = selected ? 'student' : 'all';
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Instructors (${users.where((u) => u.role == 'instructor').length})'),
                      selected: _filterRole == 'instructor',
                      onSelected: (selected) {
                        setState(() {
                          _filterRole = selected ? 'instructor' : 'all';
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Admins (${users.where((u) => u.role == 'admin').length})'),
                      selected: _filterRole == 'admin',
                      onSelected: (selected) {
                        setState(() {
                          _filterRole = selected ? 'admin' : 'all';
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Results count
        if (_searchQuery.isNotEmpty || _filterRole != 'all')
          Container(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 8),
            child: Text(
              'Showing ${filteredUsers.length} of ${users.length} users',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ),
          
        // User list
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            itemCount: filteredUsers.length,
            itemBuilder: (context, index) {
              final user = filteredUsers[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getRoleColor(user.role).withValues(alpha: 0.2),
                    child: Icon(
                      _getRoleIcon(user.role),
                      color: _getRoleColor(user.role),
                    ),
                  ),
                  title: Text(user.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.email),
                      if (user.assignedClass != null)
                        Text('Class: ${user.assignedClass}'),
                      if (user.assignedSubjects != null && user.assignedSubjects!.isNotEmpty)
                        Text('Subjects: ${user.assignedSubjects!.join(', ')}'),
                      if (user.assignedClassSubjects != null && user.assignedClassSubjects!.isNotEmpty)
                        Text('Classes: ${user.assignedClasses.join(', ')}'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: Text(user.role.toUpperCase()),
                        backgroundColor: _getRoleColor(user.role).withValues(alpha: 0.2),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.edit,
                          color: user.role == 'admin' ? Colors.grey : null,
                        ),
                        onPressed: () => _editUser(user),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete,
                          color: user.role == 'admin' ? Colors.grey : null,
                        ),
                        onPressed: user.role == 'admin' 
                          ? () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Admin user cannot be deleted. Only one admin is allowed in the system.'),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          : () {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete User'),
                                  content: Text('Are you sure you want to delete ${user.name}?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () {
                                        Provider.of<AppProvider>(context, listen: false)
                                            .removeUser(user.id);
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('User ${user.name} deleted')),
                                        );
                                      },
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              );
                            },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildClassesTab(bool isMobile) {
    final appProvider = Provider.of<AppProvider>(context);
    
    return Column(
      children: [
        // Header with Add button
        Container(
          color: Colors.white,
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Manage Classes',
                  style: TextStyle(
                    fontSize: isMobile ? 16 : 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _addClass(appProvider),
                icon: const Icon(Icons.add),
                label: Text(isMobile ? 'Add' : 'Add Class'),
              ),
            ],
          ),
        ),
        
        // Classes List
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            itemCount: _availableClasses.length,
            itemBuilder: (context, index) {
              final className = _availableClasses[index];
              final studentCount = appProvider.students
                  .where((s) => s.assignedClass == className)
                  .length;
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.class_,
                      color: Colors.orange,
                    ),
                  ),
                  title: Text(
                    className,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('$studentCount students enrolled'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 20),
                        onPressed: () {
                          _classNameController.text = className;
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Edit Class'),
                              content: TextField(
                                controller: _classNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Class Name',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () {
                                    if (_classNameController.text.isNotEmpty) {
                                      setState(() {
                                        _availableClasses[index] = _classNameController.text;
                                      });
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Class updated')),
                                      );
                                    }
                                  },
                                  child: const Text('Update'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Class'),
                              content: Text('Are you sure you want to delete "$className"?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () {
                                    setState(() {
                                      _availableClasses.removeAt(index);
                                    });
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Class "$className" deleted')),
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
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildSubjectsTab(bool isMobile) {
    final appProvider = Provider.of<AppProvider>(context);
    
    return Column(
      children: [
        // Header with Add button
        Container(
          color: Colors.white,
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Manage Subjects',
                  style: TextStyle(
                    fontSize: isMobile ? 16 : 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _addSubject(appProvider),
                icon: const Icon(Icons.add),
                label: Text(isMobile ? 'Add' : 'Add Subject'),
              ),
            ],
          ),
        ),
        
        // Subjects List
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            itemCount: _availableSubjects.length,
            itemBuilder: (context, index) {
              final subjectName = _availableSubjects[index];
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getSubjectIcon(subjectName),
                      color: Colors.blue,
                    ),
                  ),
                  title: Text(
                    subjectName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Active'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 20),
                        onPressed: () {
                          _subjectNameController.text = subjectName;
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Edit Subject'),
                              content: TextField(
                                controller: _subjectNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Subject Name',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () {
                                    if (_subjectNameController.text.isNotEmpty) {
                                      setState(() {
                                        _availableSubjects[index] = _subjectNameController.text;
                                      });
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Subject updated')),
                                      );
                                    }
                                  },
                                  child: const Text('Update'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Subject'),
                              content: Text('Are you sure you want to delete "$subjectName"?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () {
                                    setState(() {
                                      _availableSubjects.removeAt(index);
                                    });
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Subject "$subjectName" deleted')),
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
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  
  IconData _getSubjectIcon(String subjectName) {
    final name = subjectName.toLowerCase();
    if (name.contains('math')) return Icons.calculate;
    if (name.contains('science')) return Icons.science;
    if (name.contains('physics')) return Icons.rocket_launch;
    if (name.contains('chemistry')) return Icons.biotech;
    if (name.contains('biology')) return Icons.eco;
    if (name.contains('english')) return Icons.abc;
    if (name.contains('history')) return Icons.history_edu;
    if (name.contains('geography')) return Icons.public;
    if (name.contains('computer')) return Icons.computer;
    if (name.contains('business')) return Icons.business;
    if (name.contains('economics')) return Icons.trending_up;
    if (name.contains('accountancy')) return Icons.account_balance;
    return Icons.book;
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.red;
      case 'instructor':
        return Colors.green;
      case 'student':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'admin':
        return Icons.admin_panel_settings;
      case 'instructor':
        return Icons.person;
      case 'student':
        return Icons.school;
      default:
        return Icons.person_outline;
    }
  }
}