import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedSidebarIndex = 0;
  int _selectedTabIndex = 0;

  final List<String> _tabs = [
    'Overview',
    'My Classes', 
    'My Subjects',
    'Recent Materials',
    'Assignments',
    'Settings',
  ];

  final List<_SidebarItem> _sidebarItems = [
    _SidebarItem(icon: Icons.dashboard_outlined, label: 'Dashboard', route: '/student/dashboard'),
    _SidebarItem(icon: Icons.book_outlined, label: 'Knowledge Base', route: '/student/knowledge-base'),
    _SidebarItem(icon: Icons.chat_bubble_outline, label: 'AI Assistant', route: '/student/chat'),
    _SidebarItem(icon: Icons.assignment_outlined, label: 'Assignments', route: null),
    _SidebarItem(icon: Icons.grade_outlined, label: 'Grades', route: null),
  ];

  void _handleSidebarNavigation(int index) {
    setState(() {
      _selectedSidebarIndex = index;
    });
    
    final route = _sidebarItems[index].route;
    if (route != null && route != '/student/dashboard') {
      context.go(route);
    }
  }

  void _handleTabChange(int index) {
    setState(() {
      _selectedTabIndex = index;
    });
    
    if (index == 3) {
      // Recent Materials tab
      context.go('/student/knowledge-base');
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Provider.of<AppProvider>(context, listen: false).logout();
              context.go('/login');
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final availableDocuments = appProvider.documents;
    final isLoading = appProvider.isLoading;
    
    final theme = Theme.of(context);
    
    // Group documents by subject
    final documentsBySubject = <String, int>{};
    for (final doc in availableDocuments) {
      documentsBySubject[doc.subject] = (documentsBySubject[doc.subject] ?? 0) + 1;
    }
    
    return Scaffold(
      body: Row(
        children: [
          // Dark Sidebar
          Container(
            width: 230,
            color: const Color(0xFF1A1D2E),
            child: Column(
              children: [
                // Logo Section
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.school,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Innovorex AI',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Student Portal',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // User Info
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Student',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Student',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Navigation Items
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _sidebarItems.length,
                    itemBuilder: (context, index) {
                      final item = _sidebarItems[index];
                      final isSelected = _selectedSidebarIndex == index;
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: isSelected 
                              ? Colors.white.withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListTile(
                          leading: Icon(
                            item.icon,
                            color: isSelected
                                ? Colors.white
                                : Colors.white.withOpacity(0.7),
                            size: 20,
                          ),
                          title: Text(
                            item.label,
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.7),
                              fontSize: 14,
                            ),
                          ),
                          onTap: () => _handleSidebarNavigation(index),
                        ),
                      );
                    },
                  ),
                ),
                
                // Logout Button
                Container(
                  padding: const EdgeInsets.all(12),
                  child: ListTile(
                    leading: Icon(
                      Icons.logout,
                      color: Colors.red.shade400,
                      size: 20,
                    ),
                    title: Text(
                      'Logout',
                      style: TextStyle(
                        color: Colors.red.shade400,
                        fontSize: 14,
                      ),
                    ),
                    onTap: _logout,
                  ),
                ),
              ],
            ),
          ),
          
          // Main Content Area
          Expanded(
            child: Column(
              children: [
                // Header with Tabs
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    children: [
                      Row(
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
            ),
          ),
        ],
      ),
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
    final appProvider = Provider.of<AppProvider>(context);
    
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
    
    // Group documents by subject
    final documentsBySubject = <String, int>{};
    for (final doc in availableDocuments) {
      documentsBySubject[doc.subject] = (documentsBySubject[doc.subject] ?? 0) + 1;
    }
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Student Dashboard Overview',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          // Statistics Cards
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Available Materials',
                  value: '${availableDocuments.length}',
                  color: const Color(0xFF3B82F6),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'My Classes',
                  value: '${user?.assignedClasses?.length ?? 0}',
                  color: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'Subjects',
                  value: '${documentsBySubject.length}',
                  color: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildClassesTab() {
    return const Center(
      child: Text('My Classes - Coming Soon'),
    );
  }
  
  Widget _buildSubjectsTab() {
    return const Center(
      child: Text('My Subjects - Coming Soon'),
    );
  }
  
  Widget _buildMaterialsTab() {
    return const Center(
      child: Text('Recent Materials - Navigate to Knowledge Base'),
    );
  }
  
  Widget _buildAssignmentsTab() {
    return const Center(
      child: Text('My Assignments - Coming Soon'),
    );
  }

}

class _SidebarItem {
  final IconData icon;
  final String label;
  final String? route;
  
  _SidebarItem({
    required this.icon,
    required this.label,
    this.route,
  });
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey.shade600,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  
  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}