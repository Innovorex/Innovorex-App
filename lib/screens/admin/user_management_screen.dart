import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/user.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  String _selectedRole = 'student';
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _selectedClass;
  List<String> _selectedSubjects = [];
  List<ClassSubject> _instructorClassSubjects = [];
  
  final List<String> _availableClasses = [
    'Class 6', 'Class 7', 'Class 8', 'Class 9', 'Class 10',
    'Class 11', 'Class 12',
  ];
  
  final List<String> _availableSubjects = [
    'Mathematics', 'Science', 'English', 'History', 'Geography',
    'Physics', 'Chemistry', 'Biology', 'Computer Science',
    'Economics', 'Business Studies', 'Accountancy',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _addUser() {
    if (_formKey.currentState!.validate()) {
      final user = User(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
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
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User ${user.name} added successfully')),
      );
    }
  }

  void _editUser(User user) {
    _nameController.text = user.name;
    _emailController.text = user.email;
    _passwordController.text = user.password ?? '';
    setState(() {
      _selectedRole = user.role;
      _selectedClass = user.assignedClass;
      _selectedSubjects = user.assignedSubjects ?? [];
      _instructorClassSubjects = user.assignedClassSubjects ?? [];
    });
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit User: ${user.name}'),
        content: SingleChildScrollView(
          child: _buildUserForm(),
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
                  password: _passwordController.text,
                );
                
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

  Widget _buildUserForm() {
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
            decoration: const InputDecoration(
              labelText: 'Password',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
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
          
          // Role selection
          DropdownButtonFormField<String>(
            value: _selectedRole,
            decoration: const InputDecoration(
              labelText: 'Role',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'student', child: Text('Student')),
              DropdownMenuItem(value: 'instructor', child: Text('Instructor')),
              DropdownMenuItem(value: 'admin', child: Text('Admin')),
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
              value: _selectedClass,
              decoration: const InputDecoration(
                labelText: 'Assigned Class',
                border: OutlineInputBorder(),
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
            
            // Add class-subject button
            OutlinedButton.icon(
              onPressed: _addClassSubjectPair,
              icon: const Icon(Icons.add),
              label: const Text('Add Class-Subject'),
            ),
            const SizedBox(height: 8),
            
            // List of class-subject pairs
            ..._instructorClassSubjects.map((cs) => Card(
              child: ListTile(
                title: Text(cs.className),
                subtitle: Text('Subjects: ${cs.subjects.join(', ')}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () {
                    setState(() {
                      _instructorClassSubjects.remove(cs);
                    });
                  },
                ),
              ),
            )).toList(),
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
          // Header
          Container(
            color: Colors.white,
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'User Management',
                        style: TextStyle(
                          fontSize: isMobile ? 24 : 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage students, instructors, and administrators',
                        style: TextStyle(
                          fontSize: isMobile ? 14 : 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Add New User'),
                        content: SingleChildScrollView(
                          child: _buildUserForm(),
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
                  label: const Text('Add User'),
                ),
              ],
            ),
          ),
          
          // User list
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.all(isMobile ? 16 : 24),
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];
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
                          icon: const Icon(Icons.edit),
                          onPressed: () => _editUser(user),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () {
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
      ),
    );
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