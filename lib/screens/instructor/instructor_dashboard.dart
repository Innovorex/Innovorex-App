import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/dashboard_refresh_service.dart';

class InstructorDashboard extends StatefulWidget {
  const InstructorDashboard({super.key});

  @override
  State<InstructorDashboard> createState() => _InstructorDashboardState();
}

class _InstructorDashboardState extends State<InstructorDashboard> {
  int _selectedTabIndex = 0;
  
  @override
  void initState() {
    super.initState();
    // Start auto-refresh for instructor dashboard
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DashboardRefreshService.startAutoRefresh(context);
    });
  }
  
  @override
  void dispose() {
    // Stop auto-refresh when leaving dashboard
    DashboardRefreshService.stopAutoRefresh();
    super.dispose();
  }

  final List<String> _tabs = [
    'Overview',
    'My Classes', 
    'My Subjects',
    'Documents',
    'Students',
    'Settings',
  ];

  void _handleTabChange(int index) {
    setState(() {
      _selectedTabIndex = index;
    });
    
    if (index == 3) {
      // Documents tab
      context.go('/instructor/knowledge-base');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final documents = appProvider.documents;
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    // Return only the main content - sidebar is handled by InstructorLayout
    return Column(
      children: [
        // Header with Tabs
        Container(
          color: Colors.white,
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16 : 24, 
            vertical: isMobile ? 12 : 16
          ),
          child: isMobile 
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (int i = 0; i < _tabs.length; i++) ...[
                        _TabButton(
                          label: _tabs[i],
                          icon: _getTabIcon(i),
                          isSelected: _selectedTabIndex == i,
                          onTap: () => _handleTabChange(i),
                        ),
                        if (i < _tabs.length - 1) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (int i = 0; i < _tabs.length; i++)
                      _TabButton(
                        label: _tabs[i],
                        icon: _getTabIcon(i),
                        isSelected: _selectedTabIndex == i,
                        onTap: () => _handleTabChange(i),
                      ),
                  ],
                ),
        ),
        
        // Page Content
        Expanded(
          child: Container(
            color: const Color(0xFFF9FAFB),
            child: _buildContent(),
          ),
        ),
      ],
    );
  }
  
  IconData _getTabIcon(int index) {
    switch (index) {
      case 0:
        return Icons.bar_chart;
      case 1:
        return Icons.class_outlined;
      case 2:
        return Icons.subject_outlined;
      case 3:
        return Icons.folder_outlined;
      case 4:
        return Icons.people_outlined;
      case 5:
        return Icons.settings_outlined;
      default:
        return Icons.dashboard;
    }
  }
  
  Widget _buildContent() {
    switch (_selectedTabIndex) {
      case 0:
        return _buildOverviewTab();
      case 1:
        return _buildClassesTab();
      case 2:
        return _buildSubjectsTab();
      case 3:
        return _buildDocumentsTab();
      case 4:
        return _buildStudentsTab();
      default:
        return _buildOverviewTab();
    }
  }
  
  Widget _buildOverviewTab() {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final documents = appProvider.documents;
    final students = appProvider.students;
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    // Get actual counts from user data
    final myClasses = user?.assignedClasses ?? [];
    final mySubjects = user?.getAllSubjects() ?? [];
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section
          Card(
            elevation: 0,
            color: const Color(0xFF10B981),
            child: Padding(
              padding: EdgeInsets.all(isMobile ? 16 : 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back, ${user?.name ?? 'Instructor'}!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isMobile ? 20 : 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You have ${myClasses.length} classes assigned',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: isMobile ? 14 : 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isMobile) ...[
                    const Icon(
                      Icons.person_outline,
                      color: Colors.white,
                      size: 48,
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Stats Cards
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: isMobile ? 2 : 4,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: isMobile ? 1.5 : 1.3,
            children: [
              _buildStatCard(
                'My Documents',
                '${documents.length}',
                Icons.folder,
                Colors.green,
              ),
              _buildStatCard(
                'My Classes',
                '${myClasses.length}',
                Icons.class_,
                Colors.blue,
              ),
              _buildStatCard(
                'My Subjects',
                '${mySubjects.length}',
                Icons.subject,
                Colors.orange,
              ),
              _buildStatCard(
                'Total Students',
                '${students.length}',
                Icons.people,
                Colors.purple,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Recent Documents Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Documents',
                style: TextStyle(
                  fontSize: isMobile ? 18 : 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/instructor/knowledge-base'),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (documents.isEmpty)
            Card(
              elevation: 0,
              child: Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Icon(
                      Icons.folder_open,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No documents uploaded yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => context.go('/instructor/knowledge-base'),
                      icon: const Icon(Icons.upload),
                      label: const Text('Upload First Document'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...documents.take(3).map((doc) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.description),
                ),
                title: Text(doc.title),
                subtitle: Text('${doc.subject} • ${doc.className}'),
                trailing: PopupMenuButton(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'view',
                      child: Text('View'),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ),
            )),
        ],
      ),
    );
  }
  
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    return Card(
      elevation: 0,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(
              icon,
              color: color,
              size: isMobile ? 24 : 28,
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: isMobile ? 20 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: isMobile ? 11 : 12,
                color: Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildClassesTab() {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'My Classes',
                    style: TextStyle(
                      fontSize: isMobile ? 20 : 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Refresh button
                  IconButton(
                    onPressed: () async {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Refreshing user data...'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                      // Force reload user data
                      await appProvider.login(
                        user?.email ?? '',
                        'Innovorex@123', // Use the standard password
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('User data refreshed!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh data',
                    color: Colors.blue,
                  ),
                ],
              ),
              Text(
                '${user?.assignedClasses.length ?? 0} Total',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (user?.assignedClassSubjects != null && user!.assignedClassSubjects!.isNotEmpty)
            ...user.assignedClassSubjects!.map((classSubject) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                leading: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.class_, color: Colors.blue),
                ),
                title: Text(
                  classSubject.className,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text('${classSubject.subjects.length} subjects'),
                children: classSubject.subjects.map((subject) => Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: ListTile(
                    leading: const Icon(Icons.subject, size: 20),
                    title: Text(subject),
                    dense: true,
                    visualDensity: VisualDensity.compact,
                  ),
                )).toList(),
              ),
            ))
          else
            Card(
              elevation: 0,
              child: Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Icon(
                      Icons.class_outlined,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No classes assigned yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  Widget _buildSubjectsTab() {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final allSubjects = user?.getAllSubjects() ?? [];
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'My Subjects',
                    style: TextStyle(
                      fontSize: isMobile ? 20 : 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Refresh button
                  IconButton(
                    onPressed: () async {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Refreshing user data...'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                      // Force reload user data
                      await appProvider.login(
                        user?.email ?? '',
                        'Innovorex@123', // Use the standard password
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('User data refreshed!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh data',
                    color: Colors.blue,
                  ),
                ],
              ),
              Text(
                '${allSubjects.length} Total',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (allSubjects.isNotEmpty)
            ...allSubjects.map((subject) {
              // Find which classes this subject is taught in
              final classes = user?.assignedClassSubjects
                  ?.where((cs) => cs.subjects.contains(subject))
                  .map((cs) => cs.className)
                  .toList() ?? [];
              
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.subject, color: Colors.orange),
                  ),
                  title: Text(
                    subject,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text('Classes: ${classes.join(', ')}'),
                ),
              );
            })
          else
            Card(
              elevation: 0,
              child: Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Icon(
                      Icons.subject_outlined,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No subjects assigned yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  Widget _buildDocumentsTab() {
    return const Center(
      child: Text('Documents - Redirecting to Knowledge Base'),
    );
  }
  
  Widget _buildStudentsTab() {
    final students = Provider.of<AppProvider>(context).students;
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Students',
                style: TextStyle(
                  fontSize: isMobile ? 20 : 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${students.length} Total',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (students.isNotEmpty)
            ...students.map((student) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.purple.withValues(alpha: 0.1),
                  child: const Icon(Icons.person, color: Colors.purple),
                ),
                title: Text(student.name),
                subtitle: Text('${student.email} • Class: ${student.assignedClass ?? 'N/A'}'),
              ),
            ))
          else
            Card(
              elevation: 0,
              child: Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No students in your classes yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFF10B981) : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey[700],
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Removed _SidebarItem class as it's no longer needed