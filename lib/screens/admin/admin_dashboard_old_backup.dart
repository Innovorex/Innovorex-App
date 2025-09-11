import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/erpnext_connection.dart';
import '../../utils/responsive_helper.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final user = appProvider.currentUser;
    final students = appProvider.students;
    final instructors = appProvider.instructors;
    
    return ResponsiveBuilder(
      builder: (context, screenType) {
        return _buildDashboardContent(context, appProvider, user, students, instructors, screenType);
      },
    );
  }
  
  Widget _buildDashboardContent(BuildContext context, AppProvider appProvider, dynamic user, List students, List instructors, ResponsiveScreenType screenType) {
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    
    return Container(
      color: Colors.grey[100],
      child: Column(
        children: [
          // Header with tabs
          Container(
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: ResponsiveHelper.getResponsivePadding(context),
                  child: _buildHeader(user, screenType),
                ),
                _buildResponsiveTabBar(context, screenType),
              ],
            ),
          ),
          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Overview tab
                SingleChildScrollView(
                  padding: ResponsiveHelper.getResponsivePadding(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatsGrid(students, instructors, screenType),
                      SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 20.0, md: 24.0, defaultValue: 20.0)),
                      _buildQuickActions(context, screenType),
                      SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 20.0, md: 24.0, defaultValue: 20.0)),
                      if (isMobile) ...[
                        _buildRecentActivity(screenType),
                        SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 20.0, md: 24.0, defaultValue: 20.0)),
                        _buildSystemStatus(screenType),
                      ] else
                        _buildDesktopBottomSection(screenType),
                    ],
                  ),
                ),
                // Users tab
                _buildUsersTab(students, instructors, screenType),
                // Classes tab
                _buildClassesTab(screenType),
                // Subjects tab
                _buildSubjectsTab(screenType),
                // Integration tab
                _buildIntegrationTab(appProvider, screenType),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildResponsiveTabBar(BuildContext context, ResponsiveScreenType screenType) {
    final tabs = [
      'Overview',
      'Users', 
      'Classes',
      'Subjects',
      'Integration',
    ];
    
    // For very small screens, use a different approach
    if (ResponsiveHelper.isXS(context)) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.asMap().entries.map((entry) {
            final index = entry.key;
            final tabName = entry.value;
            final isSelected = _tabController.index == index;
            
            return GestureDetector(
              onTap: () => _tabController.animateTo(index),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected ? Theme.of(context).primaryColor : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  tabName,
                  style: TextStyle(
                    color: isSelected ? Theme.of(context).primaryColor : Colors.grey[600],
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }
    
    return TabBar(
      controller: _tabController,
      labelColor: Theme.of(context).primaryColor,
      unselectedLabelColor: Colors.grey[600],
      indicatorColor: Theme.of(context).primaryColor,
      indicatorWeight: 3,
      isScrollable: ResponsiveHelper.isMobile(context) || ResponsiveHelper.isTablet(context),
      tabAlignment: ResponsiveHelper.isMobile(context) ? TabAlignment.start : TabAlignment.fill,
      tabs: tabs.map((tabName) => Tab(
        text: tabName,
        height: ResponsiveHelper.getResponsiveValue(context, xs: 40.0, sm: 45.0, md: 50.0, defaultValue: 48.0),
      )).toList(),
    );
  }
  
  Widget _buildHeader(dynamic user, ResponsiveScreenType screenType) {
    final isMobile = ResponsiveHelper.isMobile(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Admin Dashboard',
          style: TextStyle(
            fontSize: isMobile ? 24 : 32,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: isMobile ? 4 : 8),
        Text(
          'Welcome back, ${user?.name ?? 'Admin'}! Here\'s what\'s happening today.',
          style: TextStyle(
            fontSize: isMobile ? 14 : 16,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
  
  Widget _buildUsersTab(List students, List instructors, bool isMobile) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Statistics
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.school, color: Colors.blue, size: isMobile ? 20 : 24),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Total Students',
                                style: TextStyle(
                                  fontSize: isMobile ? 14 : 16,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${students.length}',
                          style: TextStyle(
                            fontSize: isMobile ? 24 : 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.person, color: Colors.green, size: isMobile ? 20 : 24),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Total Instructors',
                                style: TextStyle(
                                  fontSize: isMobile ? 14 : 16,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${instructors.length}',
                          style: TextStyle(
                            fontSize: isMobile ? 24 : 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Students List
          Text(
            'Students',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: students.isEmpty ? 1 : students.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                if (students.isEmpty) {
                  return ListTile(
                    title: Text('No students registered yet'),
                    subtitle: Text('Students will appear here once they register'),
                  );
                }
                final student = students[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.withOpacity(0.1),
                    child: Icon(Icons.person, color: Colors.blue),
                  ),
                  title: Text(student.name ?? 'Student ${index + 1}'),
                  subtitle: Text(student.email ?? 'student@example.com'),
                  trailing: Chip(
                    label: Text('Student'),
                    backgroundColor: Colors.blue.withOpacity(0.1),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          
          // Instructors List
          Text(
            'Instructors',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: instructors.isEmpty ? 1 : instructors.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                if (instructors.isEmpty) {
                  return ListTile(
                    title: Text('No instructors registered yet'),
                    subtitle: Text('Instructors will appear here once they register'),
                  );
                }
                final instructor = instructors[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.withOpacity(0.1),
                    child: Icon(Icons.person, color: Colors.green),
                  ),
                  title: Text(instructor.name ?? 'Instructor ${index + 1}'),
                  subtitle: Text(instructor.email ?? 'instructor@example.com'),
                  trailing: Chip(
                    label: Text('Instructor'),
                    backgroundColor: Colors.green.withOpacity(0.1),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildClassesTab(bool isMobile) {
    final classes = [
      {'name': 'Class 10', 'students': 45, 'subjects': 8},
      {'name': 'Class 9', 'students': 38, 'subjects': 8},
      {'name': 'Class 8', 'students': 42, 'subjects': 7},
      {'name': 'Class 7', 'students': 35, 'subjects': 7},
      {'name': 'Class 6', 'students': 40, 'subjects': 6},
    ];
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Add Class Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'All Classes',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              FilledButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add),
                label: const Text('Add Class'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Classes Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 2 : 3,
              childAspectRatio: isMobile ? 1.2 : 1.5,
              crossAxisSpacing: isMobile ? 8 : 16,
              mainAxisSpacing: isMobile ? 8 : 16,
            ),
            itemCount: classes.length,
            itemBuilder: (context, index) {
              final cls = classes[index];
              return Card(
                child: InkWell(
                  onTap: () {},
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.class_,
                                color: Colors.orange,
                                size: 20,
                              ),
                            ),
                            const Spacer(),
                            PopupMenuButton(
                              icon: const Icon(Icons.more_vert, size: 20),
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  child: Text('Edit'),
                                  value: 'edit',
                                ),
                                PopupMenuItem(
                                  child: Text('Delete'),
                                  value: 'delete',
                                ),
                              ],
                            ),
                          ],
                        ),
                        Text(
                          cls['name'] as String,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Wrap(
                              spacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Icon(Icons.person, size: 14, color: Colors.grey),
                                Text(
                                  '${cls['students']}',
                                  style: TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Icon(Icons.book, size: 14, color: Colors.grey),
                                Text(
                                  '${cls['subjects']}',
                                  style: TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
  
  Widget _buildSubjectsTab(bool isMobile) {
    final subjects = [
      {'name': 'Mathematics', 'classes': 5, 'documents': 23, 'icon': Icons.calculate},
      {'name': 'Science', 'classes': 5, 'documents': 18, 'icon': Icons.science},
      {'name': 'English', 'classes': 5, 'documents': 15, 'icon': Icons.abc},
      {'name': 'History', 'classes': 4, 'documents': 12, 'icon': Icons.history_edu},
      {'name': 'Geography', 'classes': 4, 'documents': 10, 'icon': Icons.public},
      {'name': 'Physics', 'classes': 3, 'documents': 14, 'icon': Icons.rocket_launch},
      {'name': 'Chemistry', 'classes': 3, 'documents': 13, 'icon': Icons.biotech},
      {'name': 'Biology', 'classes': 3, 'documents': 11, 'icon': Icons.eco},
    ];
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Add Subject Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'All Subjects',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              FilledButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add),
                label: const Text('Add Subject'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Subjects List
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: subjects.length,
            itemBuilder: (context, index) {
              final subject = subjects[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      subject['icon'] as IconData,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  title: Text(
                    subject['name'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: isMobile ? 14 : 16,
                    ),
                  ),
                  subtitle: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Wrap(
                        spacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(Icons.class_, size: 14, color: Colors.grey),
                          Text(
                            '${subject['classes']} classes',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(Icons.description, size: 14, color: Colors.grey),
                          Text(
                            '${subject['documents']} docs',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton(
                    icon: const Icon(Icons.more_vert),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: Text('View Details'),
                        value: 'view',
                      ),
                      PopupMenuItem(
                        child: Text('Edit'),
                        value: 'edit',
                      ),
                      PopupMenuItem(
                        child: Text('Delete'),
                        value: 'delete',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatsGrid(List students, List instructors, bool isMobile) {
    final stats = [
      {
        'title': 'Total Students',
        'value': '${students.length}',
        'icon': Icons.school,
        'color': Colors.blue,
        'trend': '+12%',
      },
      {
        'title': 'Active Instructors',
        'value': '${instructors.length}',
        'icon': Icons.person,
        'color': Colors.green,
        'trend': '+5%',
      },
      {
        'title': 'Total Classes',
        'value': '8',
        'icon': Icons.class_,
        'color': Colors.orange,
        'trend': '+2',
      },
      {
        'title': 'Documents',
        'value': '127',
        'icon': Icons.description,
        'color': Colors.purple,
        'trend': '+15',
      },
    ];
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isMobile ? 2 : 4,
        childAspectRatio: isMobile ? 1.3 : 1.2,
        crossAxisSpacing: isMobile ? 12 : 16,
        mainAxisSpacing: isMobile ? 12 : 16,
      ),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final stat = stats[index];
        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isMobile ? 8 : 10),
                      decoration: BoxDecoration(
                        color: (stat['color'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        stat['icon'] as IconData,
                        color: stat['color'] as Color,
                        size: isMobile ? 20 : 24,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 6 : 8,
                        vertical: isMobile ? 2 : 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        stat['trend'] as String,
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: isMobile ? 10 : 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isMobile ? 8 : 12),
                Text(
                  stat['value'] as String,
                  style: TextStyle(
                    fontSize: isMobile ? 20 : 28,
                    fontWeight: FontWeight.bold,
                    color: stat['color'] as Color,
                  ),
                ),
                Text(
                  stat['title'] as String,
                  style: TextStyle(
                    fontSize: isMobile ? 11 : 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildQuickActions(BuildContext context, bool isMobile) {
    final actions = [
      {
        'title': 'Knowledge Base',
        'subtitle': 'Manage documents',
        'icon': Icons.book,
        'color': Colors.blue,
        'route': '/admin/knowledge-base',
      },
      {
        'title': 'Integration Hub',
        'subtitle': 'ERPNext sync',
        'icon': Icons.hub,
        'color': Colors.green,
        'route': '/admin/erpnext',
      },
      {
        'title': 'Analytics',
        'subtitle': 'View reports',
        'icon': Icons.analytics,
        'color': Colors.orange,
        'route': '/admin/analytics',
      },
      {
        'title': 'Settings',
        'subtitle': 'System config',
        'icon': Icons.settings,
        'color': Colors.purple,
        'route': '/admin/settings',
      },
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: isMobile ? 18 : 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: isMobile ? 12 : 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isMobile ? 2 : 4,
            childAspectRatio: isMobile ? 1.6 : 1.3,
            crossAxisSpacing: isMobile ? 12 : 16,
            mainAxisSpacing: isMobile ? 12 : 16,
          ),
          itemCount: actions.length,
          itemBuilder: (context, index) {
            final action = actions[index];
            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                onTap: () => context.go(action['route'] as String),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(isMobile ? 10 : 12),
                        decoration: BoxDecoration(
                          color: (action['color'] as Color).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          action['icon'] as IconData,
                          color: action['color'] as Color,
                          size: isMobile ? 20 : 28,
                        ),
                      ),
                      SizedBox(height: isMobile ? 6 : 8),
                      Text(
                        action['title'] as String,
                        style: TextStyle(
                          fontSize: isMobile ? 12 : 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[800],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: isMobile ? 2 : 4),
                      Text(
                        action['subtitle'] as String,
                        style: TextStyle(
                          fontSize: isMobile ? 10 : 12,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
  
  Widget _buildRecentActivity(bool isMobile) {
    final activities = [
      {
        'title': 'New student enrollment',
        'subtitle': 'John Doe joined Class 10',
        'time': '2 hours ago',
        'icon': Icons.person_add,
        'color': Colors.green,
      },
      {
        'title': 'Document uploaded',
        'subtitle': 'Mathematics notes added',
        'time': '4 hours ago',
        'icon': Icons.upload_file,
        'color': Colors.blue,
      },
      {
        'title': 'ERPNext sync completed',
        'subtitle': '127 records synchronized',
        'time': '6 hours ago',
        'icon': Icons.sync,
        'color': Colors.orange,
      },
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Activity',
          style: TextStyle(
            fontSize: isMobile ? 18 : 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: isMobile ? 12 : 16),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activities.length,
            separatorBuilder: (context, index) => Divider(
              color: Colors.grey[200],
              height: 1,
            ),
            itemBuilder: (context, index) {
              final activity = activities[index];
              return ListTile(
                contentPadding: EdgeInsets.all(isMobile ? 12 : 16),
                leading: Container(
                  padding: EdgeInsets.all(isMobile ? 8 : 10),
                  decoration: BoxDecoration(
                    color: (activity['color'] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    activity['icon'] as IconData,
                    color: activity['color'] as Color,
                    size: isMobile ? 18 : 20,
                  ),
                ),
                title: Text(
                  activity['title'] as String,
                  style: TextStyle(
                    fontSize: isMobile ? 14 : 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  activity['subtitle'] as String,
                  style: TextStyle(
                    fontSize: isMobile ? 12 : 14,
                    color: Colors.grey[600],
                  ),
                ),
                trailing: Text(
                  activity['time'] as String,
                  style: TextStyle(
                    fontSize: isMobile ? 10 : 12,
                    color: Colors.grey[500],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSystemStatus(bool isMobile) {
    final statusItems = [
      {
        'label': 'ERPNext Connection',
        'status': 'Connected',
        'color': Colors.green,
      },
      {
        'label': 'Backend API',
        'status': 'Online', 
        'color': Colors.green,
      },
      {
        'label': 'Last Backup',
        'status': '2 hours ago',
        'color': Colors.blue,
      },
      {
        'label': 'Storage Used',
        'status': '2.3 GB / 10 GB',
        'color': Colors.orange,
      },
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'System Status',
          style: TextStyle(
            fontSize: isMobile ? 18 : 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: isMobile ? 12 : 16),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 16),
            child: Column(
              children: statusItems.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item['label'] as String,
                      style: TextStyle(
                        fontSize: isMobile ? 13 : 14,
                        color: Colors.grey[700],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 8 : 12,
                        vertical: isMobile ? 4 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: (item['color'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        item['status'] as String,
                        style: TextStyle(
                          color: item['color'] as Color,
                          fontSize: isMobile ? 11 : 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              )).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopBottomSection(bool isMobile) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: _buildRecentActivity(isMobile),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: _buildSystemStatus(isMobile),
        ),
      ],
    );
  }
  
  Widget _buildIntegrationTab(AppProvider appProvider, bool isMobile) {
    final connections = appProvider.erpNextConnections;
    final activeConnection = appProvider.activeERPNextConnection;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header - Mobile/Desktop Responsive
          if (isMobile) ...[
            // Mobile: Stack vertically to avoid overflow
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ERPNext Integration',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage ERPNext connections and sync settings',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ] else ...[
            // Desktop: Use Row with constraints
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ERPNext Integration',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage ERPNext connections and sync settings',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: () => _showAddConnectionDialog(appProvider),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Connection'),
                ),
              ],
            ),
          ],
          
          if (isMobile) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _showAddConnectionDialog(appProvider),
                icon: const Icon(Icons.add),
                label: const Text('Add Connection'),
              ),
            ),
          ],
          
          const SizedBox(height: 24),
          
          // Connection Status Overview
          _buildConnectionStatusCard(activeConnection, isMobile),
          
          const SizedBox(height: 24),
          
          // Active Connection Details
          if (activeConnection != null) ...[
            _buildActiveConnectionCard(activeConnection, appProvider, isMobile),
            const SizedBox(height: 24),
          ],
          
          // All Connections List
          _buildConnectionsList(connections, appProvider, isMobile),
          
          const SizedBox(height: 24),
          
          // Sync Actions
          _buildSyncActionsCard(appProvider, isMobile),
        ],
      ),
    );
  }
  
  Widget _buildConnectionStatusCard(ERPNextConnection? activeConnection, bool isMobile) {
    final isConnected = activeConnection?.isConnected ?? false;
    final lastSync = activeConnection?.lastSync;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isConnected ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isConnected ? Icons.cloud_done : Icons.cloud_off,
                    color: isConnected ? Colors.green : Colors.red,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Connection Status',
                        style: TextStyle(
                          fontSize: isMobile ? 14 : 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        isConnected ? 'Connected to ERPNext' : 'Disconnected',
                        style: TextStyle(
                          fontSize: isMobile ? 12 : 14,
                          color: isConnected ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 8 : 12,
                    vertical: isMobile ? 4 : 6,
                  ),
                  decoration: BoxDecoration(
                    color: isConnected ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isConnected ? 'ONLINE' : 'OFFLINE',
                    style: TextStyle(
                      color: isConnected ? Colors.green : Colors.red,
                      fontSize: isMobile ? 10 : 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            
            if (lastSync != null) ...[
              const SizedBox(height: 12),
              Divider(color: Colors.grey[300]),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.sync,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Last sync: ${_formatDateTime(lastSync)}',
                    style: TextStyle(
                      fontSize: isMobile ? 12 : 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
            
            if (activeConnection != null) ...[
              const SizedBox(height: 12),
              Divider(color: Colors.grey[300]),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.link,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Active: ${activeConnection.name}',
                      style: TextStyle(
                        fontSize: isMobile ? 12 : 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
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
  
  Widget _buildActiveConnectionCard(ERPNextConnection connection, AppProvider appProvider, bool isMobile) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Active Connection',
                        style: TextStyle(
                          fontSize: isMobile ? 16 : 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (!isMobile) ...[
                      TextButton.icon(
                        onPressed: appProvider.isLoading ? null : () => _testConnection(connection, appProvider),
                        icon: appProvider.isLoading 
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.wifi_protected_setup, size: 18),
                        label: Text(
                          appProvider.isLoading ? 'Testing...' : 'Test Connection',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _showEditConnectionDialog(connection, appProvider),
                        icon: const Icon(Icons.edit, size: 20),
                        tooltip: 'Edit Connection',
                      ),
                    ],
                  ],
                ),
                if (isMobile) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: appProvider.isLoading ? null : () => _testConnection(connection, appProvider),
                        icon: appProvider.isLoading 
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.wifi_protected_setup, size: 18),
                        label: Text(
                          appProvider.isLoading ? 'Testing...' : 'Test Connection',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showEditConnectionDialog(connection, appProvider),
                        icon: const Icon(Icons.edit, size: 18),
                        label: const Text('Edit', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            
            const SizedBox(height: 16),
            
            _buildConnectionDetails(connection, isMobile),
          ],
        ),
      ),
    );
  }
  
  Widget _buildConnectionDetails(ERPNextConnection connection, bool isMobile) {
    final details = [
      {'label': 'Name', 'value': connection.name, 'icon': Icons.label},
      {'label': 'URL', 'value': connection.url, 'icon': Icons.link},
      {'label': 'API Key', 'value': _maskApiKey(connection.apiKey), 'icon': Icons.key},
      {'label': 'API Secret', 'value': _maskApiKey(connection.apiSecret), 'icon': Icons.security},
    ];
    
    return Column(
      children: details.map((detail) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                detail['icon'] as IconData,
                size: 16,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: isMobile ? 80 : 100,
              child: Text(
                detail['label'] as String,
                style: TextStyle(
                  fontSize: isMobile ? 12 : 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Text(
                detail['value'] as String,
                style: TextStyle(
                  fontSize: isMobile ? 12 : 14,
                  fontFamily: detail['label'] == 'URL' ? 'monospace' : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }
  
  Widget _buildConnectionsList(List<ERPNextConnection> connections, AppProvider appProvider, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'All Connections (${connections.length})',
          style: TextStyle(
            fontSize: isMobile ? 16 : 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        
        if (connections.isEmpty)
          Card(
            child: Padding(
              padding: EdgeInsets.all(isMobile ? 16 : 24),
              child: Column(
                children: [
                  Icon(
                    Icons.cloud_off,
                    size: isMobile ? 48 : 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No connections configured',
                    style: TextStyle(
                      fontSize: isMobile ? 14 : 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add your first ERPNext connection to get started',
                    style: TextStyle(
                      fontSize: isMobile ? 12 : 14,
                      color: Colors.grey[500],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ...connections.map((connection) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: EdgeInsets.all(isMobile ? 12 : 16),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: connection.isConnected ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  connection.isConnected ? Icons.cloud_done : Icons.cloud_off,
                  color: connection.isConnected ? Colors.green : Colors.grey,
                  size: 20,
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      connection.name,
                      style: TextStyle(
                        fontSize: isMobile ? 14 : 16,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (connection.isActive) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 6 : 8,
                        vertical: isMobile ? 2 : 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'ACTIVE',
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    connection.url,
                    style: TextStyle(
                      fontSize: isMobile ? 12 : 13,
                      fontFamily: 'monospace',
                      color: Colors.grey[600],
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  if (connection.lastSync != null)
                    Text(
                      'Last sync: ${_formatDateTime(connection.lastSync!)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                ],
              ),
              trailing: PopupMenuButton(
                icon: const Icon(Icons.more_vert),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: Row(
                      children: [
                        const Icon(Icons.wifi_protected_setup, size: 16),
                        const SizedBox(width: 8),
                        const Text('Test Connection'),
                      ],
                    ),
                    value: 'test',
                  ),
                  if (!connection.isActive)
                    PopupMenuItem(
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, size: 16),
                          const SizedBox(width: 8),
                          const Text('Set as Active'),
                        ],
                      ),
                      value: 'activate',
                    ),
                  PopupMenuItem(
                    child: Row(
                      children: [
                        const Icon(Icons.edit, size: 16),
                        const SizedBox(width: 8),
                        const Text('Edit'),
                      ],
                    ),
                    value: 'edit',
                  ),
                  PopupMenuItem(
                    child: Row(
                      children: [
                        const Icon(Icons.delete, size: 16, color: Colors.red),
                        const SizedBox(width: 8),
                        const Text('Delete', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                    value: 'delete',
                  ),
                ],
                onSelected: (value) {
                  switch (value) {
                    case 'test':
                      _testConnection(connection, appProvider);
                      break;
                    case 'activate':
                      appProvider.setActiveERPNextConnection(connection);
                      break;
                    case 'edit':
                      _showEditConnectionDialog(connection, appProvider);
                      break;
                    case 'delete':
                      _showDeleteConnectionDialog(connection, appProvider);
                      break;
                  }
                },
              ),
            ),
          )).toList(),
      ],
    );
  }
  
  Widget _buildSyncActionsCard(AppProvider appProvider, bool isMobile) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sync Actions',
              style: TextStyle(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            Text(
              'Synchronize data between ERPNext and the application',
              style: TextStyle(
                fontSize: isMobile ? 12 : 14,
                color: Colors.grey[600],
              ),
            ),
            
            const SizedBox(height: 16),
            
            if (isMobile)
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: appProvider.isLoading || appProvider.activeERPNextConnection?.isConnected != true
                          ? null
                          : () => appProvider.syncWithERPNext(),
                      icon: appProvider.isLoading 
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.sync),
                      label: Text(appProvider.isLoading ? 'Syncing...' : 'Sync Now'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: appProvider.isLoading ? null : () => appProvider.fetchERPNextData(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh Data'),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: appProvider.isLoading || appProvider.activeERPNextConnection?.isConnected != true
                        ? null
                        : () => appProvider.syncWithERPNext(),
                    icon: appProvider.isLoading 
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.sync),
                    label: Text(appProvider.isLoading ? 'Syncing...' : 'Sync Now'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: appProvider.isLoading ? null : () => appProvider.fetchERPNextData(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Data'),
                  ),
                ],
              ),
            
            if (appProvider.activeERPNextConnection?.isConnected != true) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning,
                      color: Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No active connection. Please configure and test a connection first.',
                        style: TextStyle(
                          fontSize: isMobile ? 12 : 13,
                          color: Colors.orange[800],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    } else {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    }
  }
  
  String _maskApiKey(String apiKey) {
    if (apiKey.length <= 8) return '*' * apiKey.length;
    return '${apiKey.substring(0, 4)}${'*' * (apiKey.length - 8)}${apiKey.substring(apiKey.length - 4)}';
  }
  
  void _showAddConnectionDialog(AppProvider appProvider) {
    _showConnectionDialog(appProvider, null);
  }
  
  void _showEditConnectionDialog(ERPNextConnection connection, AppProvider appProvider) {
    _showConnectionDialog(appProvider, connection);
  }
  
  void _showConnectionDialog(AppProvider appProvider, ERPNextConnection? connection) {
    final nameController = TextEditingController(text: connection?.name ?? '');
    final urlController = TextEditingController(text: connection?.url ?? '');
    final apiKeyController = TextEditingController(text: connection?.apiKey ?? '');
    final apiSecretController = TextEditingController(text: connection?.apiSecret ?? '');
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(connection == null ? 'Add ERPNext Connection' : 'Edit Connection'),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.9,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Connection Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.label),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a connection name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: urlController,
                    decoration: const InputDecoration(
                      labelText: 'ERPNext URL',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.link),
                      hintText: 'https://your-erpnext-instance.com',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter the ERPNext URL';
                      }
                      if (!value.startsWith('http://') && !value.startsWith('https://')) {
                        return 'URL must start with http:// or https://';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: apiKeyController,
                    decoration: const InputDecoration(
                      labelText: 'API Key',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.key),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter the API key';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: apiSecretController,
                    decoration: const InputDecoration(
                      labelText: 'API Secret',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.security),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter the API secret';
                      }
                      return null;
                    },
                  ),
                ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isLoading
                ? null
                : () async {
                  if (formKey.currentState!.validate()) {
                    setState(() => isLoading = true);
                    
                    final newConnection = ERPNextConnection(
                      id: connection?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                      name: nameController.text.trim(),
                      url: urlController.text.trim(),
                      apiKey: apiKeyController.text.trim(),
                      apiSecret: apiSecretController.text.trim(),
                      isActive: connection?.isActive ?? false,
                      isConnected: false,
                    );
                    
                    // Test the connection first
                    final isConnected = await appProvider.testERPNextConnection(newConnection);
                    
                    if (connection == null) {
                      await appProvider.addERPNextConnection(
                        newConnection.copyWith(isConnected: isConnected),
                      );
                    } else {
                      // For editing, we need to remove the old one and add the updated one
                      await appProvider.removeERPNextConnection(connection);
                      await appProvider.addERPNextConnection(
                        newConnection.copyWith(
                          isConnected: isConnected,
                          isActive: connection.isActive,
                        ),
                      );
                    }
                    
                    Navigator.of(context).pop();
                    
                    // Show success/failure message
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isConnected
                                ? 'Connection ${connection == null ? 'added' : 'updated'} and tested successfully'
                                : 'Connection ${connection == null ? 'added' : 'updated'} but test failed',
                          ),
                          backgroundColor: isConnected ? Colors.green : Colors.orange,
                        ),
                      );
                    }
                  }
                },
              child: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(connection == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }
  
  void _showDeleteConnectionDialog(ERPNextConnection connection, AppProvider appProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Connection'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to delete this connection?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.link, color: Colors.grey[600]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          connection.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          connection.url,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (connection.isActive) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This is the active connection. Deleting it will disconnect ERPNext integration.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange[800],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              appProvider.removeERPNextConnection(connection);
              Navigator.of(context).pop();
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Connection "${connection.name}" deleted'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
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
  
  Future<void> _testConnection(ERPNextConnection connection, AppProvider appProvider) async {
    // Show loading state via ScaffoldMessenger
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Text('Testing connection to ${connection.name}...'),
          ],
        ),
        duration: const Duration(seconds: 10),
      ),
    );
    
    final isConnected = await appProvider.testERPNextConnection(connection);
    
    // Remove loading snackbar
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    
    // Show result
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isConnected ? Icons.check_circle : Icons.error,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isConnected
                      ? 'Connection to ${connection.name} successful'
                      : 'Failed to connect to ${connection.name}',
                ),
              ),
            ],
          ),
          backgroundColor: isConnected ? Colors.green : Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
}