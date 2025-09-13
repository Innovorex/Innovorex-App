import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/dashboard_refresh_service.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedTabIndex = 0;
  
  @override
  void initState() {
    super.initState();
    // Start auto-refresh for student dashboard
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
    'Recent Materials',
    'Assignments',
    'Settings',
  ];

  void _handleTabChange(int index) {
    setState(() {
      _selectedTabIndex = index;
    });
    
    if (index == 3) {
      // Recent Materials tab
      context.go('/student/knowledge-base');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final availableDocuments = appProvider.documents;
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    // Group documents by subject
    final documentsBySubject = <String, int>{};
    for (final doc in availableDocuments) {
      documentsBySubject[doc.subject] = (documentsBySubject[doc.subject] ?? 0) + 1;
    }
    
    // Return only the main content - sidebar is handled by StudentLayout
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
        return Icons.library_books_outlined;
      case 4:
        return Icons.assignment_outlined;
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
        return _buildMaterialsTab();
      case 4:
        return _buildAssignmentsTab();
      default:
        return _buildOverviewTab();
    }
  }
  
  Widget _buildOverviewTab() {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final availableDocuments = appProvider.documents;
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    
    // Get actual user data
    final myClass = user?.assignedClass;
    final mySubjects = user?.assignedSubjects ?? [];
    
    // Group documents by subject
    final documentsBySubject = <String, int>{};
    for (final doc in availableDocuments) {
      documentsBySubject[doc.subject] = (documentsBySubject[doc.subject] ?? 0) + 1;
    }
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section
          Card(
            elevation: 0,
            color: const Color(0xFF3B82F6),
            child: Padding(
              padding: EdgeInsets.all(isMobile ? 16 : 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back, ${user?.name ?? 'Student'}!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isMobile ? 20 : 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Class: ${myClass ?? 'Not Assigned'}',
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
                      Icons.school_outlined,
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
                'Available Materials',
                '${availableDocuments.length}',
                Icons.library_books,
                Colors.green,
              ),
              _buildStatCard(
                'My Classes',
                myClass != null ? '1' : '0',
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
                'Assignments',
                '0',
                Icons.assignment,
                Colors.purple,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Recent Materials Section
          Text(
            'Recent Materials',
            style: TextStyle(
              fontSize: isMobile ? 18 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          if (availableDocuments.isEmpty)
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
                      'No materials available yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...availableDocuments.take(3).map((doc) => Card(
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
                trailing: TextButton(
                  onPressed: () {},
                  child: const Text('View'),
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
                    'My Class',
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
            ],
          ),
          const SizedBox(height: 16),
          
          if (user?.assignedClass != null)
            Card(
              elevation: 0,
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.class_, color: Colors.blue),
                ),
                title: Text(
                  user!.assignedClass!,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text('${user.assignedSubjects?.length ?? 0} subjects'),
              ),
            )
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
                      'No class assigned yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Please contact your administrator',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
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
                '${user?.assignedSubjects?.length ?? 0} Total',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (user?.assignedSubjects != null && user!.assignedSubjects!.isNotEmpty)
            ...user.assignedSubjects!.map((subject) => Card(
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
                subtitle: Text('Class: ${user.assignedClass ?? 'N/A'}'),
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
  
  Widget _buildMaterialsTab() {
    return const Center(
      child: Text('Recent Materials - Redirecting to Knowledge Base'),
    );
  }
  
  Widget _buildAssignmentsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Assignments Coming Soon',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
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
      color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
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