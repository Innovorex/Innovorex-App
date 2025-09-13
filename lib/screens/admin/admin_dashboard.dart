import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/erpnext_connection.dart';
import '../../utils/responsive_helper.dart';
import '../../services/dashboard_refresh_service.dart';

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
    // Start auto-refresh for admin dashboard
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DashboardRefreshService.startAutoRefresh(context);
    });
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    // Stop auto-refresh when leaving dashboard
    DashboardRefreshService.stopAutoRefresh();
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
                          if (ResponsiveHelper.isMobile(context)) ...[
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
                    _buildClassesTab(appProvider, screenType),
                    // Subjects tab
                    _buildSubjectsTab(appProvider, screenType),
                    // Integration tab
                    _buildIntegrationTab(appProvider, screenType),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
    
    // For very small screens, use a horizontal scrollable approach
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
    
    final bool isScrollable = ResponsiveHelper.isMobile(context) || ResponsiveHelper.isTablet(context);
    
    return TabBar(
      controller: _tabController,
      labelColor: Theme.of(context).primaryColor,
      unselectedLabelColor: Colors.grey[600],
      indicatorColor: Theme.of(context).primaryColor,
      indicatorWeight: 3,
      isScrollable: isScrollable,
      tabAlignment: isScrollable ? TabAlignment.start : TabAlignment.fill,
      tabs: tabs.map((tabName) => Tab(
        text: tabName,
        height: ResponsiveHelper.getResponsiveValue(context, xs: 40.0, sm: 45.0, md: 50.0, defaultValue: 48.0),
      )).toList(),
    );
  }
  
  Widget _buildHeader(dynamic user, ResponsiveScreenType screenType) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Admin Dashboard',
          style: TextStyle(
            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 20.0, sm: 24.0, md: 28.0, lg: 32.0, defaultValue: 24.0),
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 4.0, sm: 6.0, md: 8.0, defaultValue: 6.0)),
        Text(
          'Welcome back, ${user?.name ?? 'Admin'}! Here\'s what\'s happening today.',
          style: TextStyle(
            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 12.0, sm: 14.0, md: 16.0, defaultValue: 14.0),
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
  
  Widget _buildUsersTab(List students, List instructors, ResponsiveScreenType screenType) {
    return SingleChildScrollView(
      padding: ResponsiveHelper.getResponsivePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Statistics - Responsive Layout
          LayoutBuilder(
            builder: (context, constraints) {
              // Use Column layout for very small screens
              if (constraints.maxWidth < 400) {
                return Column(
                  children: _buildUserStatCards(students, instructors, screenType, isColumn: true),
                );
              }
              
              // Use Row layout for larger screens
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildUserStatCards(students, instructors, screenType, isColumn: false),
                ),
              );
            },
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
  
  List<Widget> _buildUserStatCards(List students, List instructors, ResponsiveScreenType screenType, {required bool isColumn}) {
    final cards = [
      _buildStatCard(
        icon: Icons.school,
        iconColor: Colors.blue,
        title: 'Total Students',
        value: '${students.length}',
        valueColor: Colors.blue,
        screenType: screenType,
      ),
      _buildStatCard(
        icon: Icons.person,
        iconColor: Colors.green,
        title: 'Total Instructors', 
        value: '${instructors.length}',
        valueColor: Colors.green,
        screenType: screenType,
      ),
    ];
    
    if (isColumn) {
      return cards.map((card) => 
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: card,
        )
      ).toList();
    } else {
      return [
        Expanded(child: cards[0]),
        const SizedBox(width: 16),
        Expanded(child: cards[1]),
      ];
    }
  }
  
  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required Color valueColor,
    required ResponsiveScreenType screenType,
  }) {
    return Card(
      child: Padding(
        padding: ResponsiveHelper.getResponsivePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon, 
                  color: iconColor, 
                  size: ResponsiveHelper.getResponsiveValue(context, xs: 18.0, sm: 20.0, md: 24.0, defaultValue: 20.0)
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 12.0, sm: 14.0, md: 16.0, defaultValue: 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 20.0, sm: 24.0, md: 28.0, lg: 32.0, defaultValue: 24.0),
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassesTab(AppProvider appProvider, ResponsiveScreenType screenType) {
    final classes = appProvider.classes;
    
    return SingleChildScrollView(
      padding: ResponsiveHelper.getResponsivePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Add Class Button
          ResponsiveWrap(
            alignment: WrapAlignment.spaceBetween,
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
          
          // Classes Grid - Responsive
          ResponsiveGrid(
            xsCrossAxisCount: 1,
            smCrossAxisCount: 2,
            mdCrossAxisCount: 3,
            lgCrossAxisCount: 4,
            xlCrossAxisCount: 5,
            childAspectRatio: ResponsiveHelper.getResponsiveValue(
              context, 
              xs: 2.5,  // Better balanced for mobile
              sm: 2.2, 
              md: 2.0, 
              lg: 1.8, 
              xl: 1.6,
              defaultValue: 2.0
            ),
            crossAxisSpacing: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0),
            mainAxisSpacing: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: classes.map((cls) {
              return Card(
                child: InkWell(
                  onTap: () {},
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0), // Reduced padding for mobile
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.class_,
                              color: Colors.orange,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cls.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.person, size: 12, color: Colors.grey),
                            const SizedBox(width: 2),
                            Text(
                              '${cls.studentCount}',
                              style: TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.book, size: 12, color: Colors.grey),
                            const SizedBox(width: 2),
                            Text(
                              'Gr ${cls.gradeLevel}',
                              style: TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSubjectsTab(AppProvider appProvider, ResponsiveScreenType screenType) {
    final subjects = appProvider.subjects;
    
    return SingleChildScrollView(
      padding: ResponsiveHelper.getResponsivePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Add Subject Button
          ResponsiveWrap(
            alignment: WrapAlignment.spaceBetween,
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
                      _getSubjectIcon(subject.name),
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  title: Text(
                    subject.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 12.0, sm: 14.0, md: 16.0, defaultValue: 14.0),
                    ),
                  ),
                  subtitle: ResponsiveWrap(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.school, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            'Code: ${subject.code}',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            '${subject.instructorCount} instructors',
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
                        value: 'view',
                        child: Text('View Details'),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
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
  
  Widget _buildStatsGrid(List students, List instructors, ResponsiveScreenType screenType) {
    // Get real data from AppProvider
    final appProvider = Provider.of<AppProvider>(context);
    final classCount = appProvider.classes.length;
    final documentCount = appProvider.documents.length;
    
    // Calculate trend based on recent activity
    final studentTrend = students.length > 0 ? '+${(students.length * 0.12).round()}%' : '0%';
    final instructorTrend = instructors.length > 0 ? '+${(instructors.length * 0.05).round()}%' : '0%';
    
    final stats = [
      {
        'title': 'Total Students',
        'value': '${students.length}',
        'icon': Icons.school,
        'color': Colors.blue,
        'trend': studentTrend,
      },
      {
        'title': 'Active Instructors',
        'value': '${instructors.length}',
        'icon': Icons.person,
        'color': Colors.green,
        'trend': instructorTrend,
      },
      {
        'title': 'Total Classes',
        'value': '$classCount',
        'icon': Icons.class_,
        'color': Colors.orange,
        'trend': classCount > 0 ? '+$classCount' : '0',
      },
      {
        'title': 'Documents',
        'value': '$documentCount',
        'icon': Icons.description,
        'color': Colors.purple,
        'trend': documentCount > 0 ? '+${(documentCount * 0.15).round()}' : '0',
      },
    ];
    
    return ResponsiveGrid(
      xsCrossAxisCount: 1,
      smCrossAxisCount: 2, 
      mdCrossAxisCount: 2,
      lgCrossAxisCount: 4,
      xlCrossAxisCount: 4,
      childAspectRatio: ResponsiveHelper.getResponsiveValue(
        context,
        xs: 1.3,  // Lower ratio for taller stat cards
        sm: 1.4,
        md: 1.5, 
        lg: 1.6,
        xl: 1.7,
        defaultValue: 1.5
      ),
      crossAxisSpacing: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0),
      mainAxisSpacing: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: stats.map((stat) {
        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: ResponsiveHelper.getResponsivePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.all(ResponsiveHelper.getResponsiveValue(context, xs: 6.0, sm: 8.0, md: 10.0, defaultValue: 8.0)),
                      decoration: BoxDecoration(
                        color: (stat['color'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        stat['icon'] as IconData,
                        color: stat['color'] as Color,
                        size: ResponsiveHelper.getResponsiveValue(context, xs: 18.0, sm: 20.0, md: 24.0, defaultValue: 20.0),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: ResponsiveHelper.getResponsiveValue(context, xs: 6.0, sm: 8.0, md: 10.0, defaultValue: 8.0),
                        vertical: ResponsiveHelper.getResponsiveValue(context, xs: 2.0, sm: 4.0, md: 6.0, defaultValue: 4.0),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        stat['trend'] as String,
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 9.0, sm: 10.0, md: 12.0, defaultValue: 10.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 6.0, sm: 8.0, md: 12.0, defaultValue: 8.0)),
                Text(
                  stat['value'] as String,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 18.0, sm: 20.0, md: 24.0, lg: 28.0, defaultValue: 22.0),
                    fontWeight: FontWeight.bold,
                    color: stat['color'] as Color,
                  ),
                ),
                Text(
                  stat['title'] as String,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 11.0, md: 12.0, lg: 14.0, defaultValue: 11.0),
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
  
  Widget _buildQuickActions(BuildContext context, ResponsiveScreenType screenType) {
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
            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 18.0, md: 20.0, defaultValue: 18.0),
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0)),
        ResponsiveGrid(
          xsCrossAxisCount: 2,
          smCrossAxisCount: 2,
          mdCrossAxisCount: 3,
          lgCrossAxisCount: 4,
          xlCrossAxisCount: 4,
          childAspectRatio: ResponsiveHelper.getResponsiveValue(
            context,
            xs: 1.0,  // Lower ratio = taller cards to prevent overflow
            sm: 1.1,
            md: 1.2,
            lg: 1.3,
            xl: 1.4,
            defaultValue: 1.2
          ),
          crossAxisSpacing: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0),
          mainAxisSpacing: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: actions.map((action) {
            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                onTap: () => context.go(action['route'] as String),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: EdgeInsets.all(ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.all(ResponsiveHelper.getResponsiveValue(context, xs: 6.0, sm: 8.0, md: 10.0, defaultValue: 8.0)),
                        decoration: BoxDecoration(
                          color: (action['color'] as Color).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          action['icon'] as IconData,
                          color: action['color'] as Color,
                          size: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 18.0, md: 22.0, lg: 24.0, defaultValue: 20.0),
                        ),
                      ),
                      SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 3.0, sm: 4.0, md: 6.0, defaultValue: 4.0)),
                      Flexible(
                        child: Text(
                          action['title'] as String,
                          style: TextStyle(
                            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 11.0, md: 13.0, defaultValue: 11.0),
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 1.0, sm: 2.0, md: 3.0, defaultValue: 2.0)),
                      Flexible(
                        child: Text(
                          action['subtitle'] as String,
                          style: TextStyle(
                            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 9.0, md: 11.0, defaultValue: 9.0),
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  
  Widget _buildRecentActivity(ResponsiveScreenType screenType) {
    final appProvider = Provider.of<AppProvider>(context);
    final students = appProvider.students;
    final documents = appProvider.documents;
    final users = appProvider.allUsers;
    
    // Generate dynamic activities based on actual data
    final activities = <Map<String, dynamic>>[];
    
    // Add recent student if exists
    if (students.isNotEmpty) {
      final lastStudent = students.last;
      activities.add({
        'title': 'Student enrolled',
        'subtitle': '${lastStudent.name} joined ${lastStudent.assignedClass ?? "a class"}',
        'time': 'Recently',
        'icon': Icons.person_add,
        'color': Colors.green,
      });
    }
    
    // Add document activity if documents exist
    if (documents.isNotEmpty) {
      activities.add({
        'title': 'Documents available',
        'subtitle': '${documents.length} documents in system',
        'time': 'Active',
        'icon': Icons.upload_file,
        'color': Colors.blue,
      });
    }
    
    // Add sync activity
    activities.add({
      'title': 'System synchronized',
      'subtitle': '${users.length} users in database',
      'time': 'Live',
      'icon': Icons.sync,
      'color': Colors.orange,
    });
    
    // If no activities, show default
    if (activities.isEmpty) {
      activities.add({
        'title': 'System ready',
        'subtitle': 'All systems operational',
        'time': 'Now',
        'icon': Icons.check_circle,
        'color': Colors.green,
      });
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Activity',
          style: TextStyle(
            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 18.0, md: 20.0, defaultValue: 18.0),
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0)),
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
                contentPadding: ResponsiveHelper.getResponsivePadding(context),
                leading: Container(
                  padding: EdgeInsets.all(ResponsiveHelper.getResponsiveValue(context, xs: 6.0, sm: 8.0, md: 10.0, defaultValue: 8.0)),
                  decoration: BoxDecoration(
                    color: (activity['color'] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    activity['icon'] as IconData,
                    color: activity['color'] as Color,
                    size: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 18.0, md: 20.0, defaultValue: 18.0),
                  ),
                ),
                title: Text(
                  activity['title'] as String,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 12.0, sm: 14.0, md: 16.0, defaultValue: 14.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  activity['subtitle'] as String,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
                    color: Colors.grey[600],
                  ),
                ),
                trailing: Text(
                  activity['time'] as String,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 9.0, sm: 10.0, md: 12.0, defaultValue: 10.0),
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

  Widget _buildSystemStatus(ResponsiveScreenType screenType) {
    final appProvider = Provider.of<AppProvider>(context);
    final isERPConnected = appProvider.activeERPNextConnection?.isConnected ?? false;
    final totalUsers = appProvider.allUsers.length;
    final totalDocs = appProvider.documents.length;
    
    final statusItems = [
      {
        'label': 'ERPNext Connection',
        'status': isERPConnected ? 'Connected' : 'Disconnected',
        'color': isERPConnected ? Colors.green : Colors.red,
      },
      {
        'label': 'Backend API',
        'status': totalUsers > 0 ? 'Online' : 'Checking...', 
        'color': totalUsers > 0 ? Colors.green : Colors.orange,
      },
      {
        'label': 'Total Users',
        'status': '$totalUsers users',
        'color': Colors.blue,
      },
      {
        'label': 'Documents',
        'status': '$totalDocs files',
        'color': Colors.purple,
      },
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'System Status',
          style: TextStyle(
            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 16.0, sm: 18.0, md: 20.0, defaultValue: 18.0),
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: ResponsiveHelper.getResponsiveValue(context, xs: 8.0, sm: 12.0, md: 16.0, defaultValue: 12.0)),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: ResponsiveHelper.getResponsivePadding(context),
            child: Column(
              children: statusItems.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item['label'] as String,
                        style: TextStyle(
                          fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 11.0, sm: 13.0, md: 14.0, defaultValue: 13.0),
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: ResponsiveHelper.getResponsiveValue(context, xs: 6.0, sm: 8.0, md: 12.0, defaultValue: 8.0),
                        vertical: ResponsiveHelper.getResponsiveValue(context, xs: 3.0, sm: 4.0, md: 6.0, defaultValue: 4.0),
                      ),
                      decoration: BoxDecoration(
                        color: (item['color'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        item['status'] as String,
                        style: TextStyle(
                          color: item['color'] as Color,
                          fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 11.0, md: 12.0, defaultValue: 11.0),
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

  Widget _buildDesktopBottomSection(ResponsiveScreenType screenType) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: _buildRecentActivity(screenType),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: _buildSystemStatus(screenType),
        ),
      ],
    );
  }
  
  Widget _buildIntegrationTab(AppProvider appProvider, ResponsiveScreenType screenType) {
    final connections = appProvider.erpNextConnections;
    final activeConnection = appProvider.activeERPNextConnection;
    final isMobile = ResponsiveHelper.isMobile(context);
    
    return SingleChildScrollView(
      padding: ResponsiveHelper.getResponsivePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header - Responsive Layout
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
            ),
          ] else ...[
            // Desktop: Use Row with proper constraints
            ResponsiveWrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Column(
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
                FilledButton.icon(
                  onPressed: () => _showAddConnectionDialog(appProvider),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Connection'),
                ),
              ],
            ),
          ],
          
          const SizedBox(height: 24),
          
          // Connection Status Overview
          _buildConnectionStatusCard(activeConnection, screenType),
          
          const SizedBox(height: 24),
          
          // Active Connection Details
          if (activeConnection != null) ...[
            _buildActiveConnectionCard(activeConnection, appProvider, screenType),
            const SizedBox(height: 24),
          ],
          
          // All Connections List
          _buildConnectionsList(connections, appProvider, screenType),
          
          const SizedBox(height: 24),
          
          // Sync Actions
          _buildSyncActionsCard(appProvider, screenType),
          
          const SizedBox(height: 24),
          
          // Credentials Management
          _buildCredentialsManagementCard(appProvider, screenType),
          
          const SizedBox(height: 24),
          
          // Sync Health Monitoring
          _buildSyncHealthCard(appProvider, screenType),
        ],
      ),
    );
  }
  
  Widget _buildConnectionStatusCard(ERPNextConnection? activeConnection, ResponsiveScreenType screenType) {
    final isConnected = activeConnection?.isConnected ?? false;
    final lastSync = activeConnection?.lastSync;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: ResponsiveHelper.getResponsivePadding(context),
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
                          fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 12.0, sm: 14.0, md: 16.0, defaultValue: 14.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        isConnected ? 'Connected to ERPNext' : 'Disconnected',
                        style: TextStyle(
                          fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
                          color: isConnected ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: ResponsiveHelper.getResponsiveValue(context, xs: 6.0, sm: 8.0, md: 12.0, defaultValue: 8.0),
                    vertical: ResponsiveHelper.getResponsiveValue(context, xs: 3.0, sm: 4.0, md: 6.0, defaultValue: 4.0),
                  ),
                  decoration: BoxDecoration(
                    color: isConnected ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isConnected ? 'ONLINE' : 'OFFLINE',
                    style: TextStyle(
                      color: isConnected ? Colors.green : Colors.red,
                      fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 9.0, sm: 10.0, md: 12.0, defaultValue: 10.0),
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
                      fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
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
                        fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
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
  
  Widget _buildActiveConnectionCard(ERPNextConnection connection, AppProvider appProvider, ResponsiveScreenType screenType) {
    final isMobile = ResponsiveHelper.isMobile(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: ResponsiveHelper.getResponsivePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ResponsiveWrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      'Active Connection',
                      style: TextStyle(
                        fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 14.0, sm: 16.0, md: 18.0, defaultValue: 16.0),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ResponsiveWrap(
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
                            style: TextStyle(fontSize: isMobile ? 12 : 14),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _showEditConnectionDialog(connection, appProvider),
                          icon: const Icon(Icons.edit, size: 20),
                          tooltip: 'Edit Connection',
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            _buildConnectionDetails(connection, screenType),
          ],
        ),
      ),
    );
  }
  
  Widget _buildConnectionDetails(ERPNextConnection connection, ResponsiveScreenType screenType) {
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
              width: ResponsiveHelper.getResponsiveValue(context, xs: 70.0, sm: 80.0, md: 90.0, lg: 100.0, defaultValue: 80.0),
              child: Text(
                detail['label'] as String,
                style: TextStyle(
                  fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Text(
                detail['value'] as String,
                style: TextStyle(
                  fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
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
  
  Widget _buildConnectionsList(List<ERPNextConnection> connections, AppProvider appProvider, ResponsiveScreenType screenType) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'All Connections (${connections.length})',
          style: TextStyle(
            fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 14.0, sm: 16.0, md: 18.0, defaultValue: 16.0),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        
        if (connections.isEmpty)
          Card(
            child: Padding(
              padding: ResponsiveHelper.getResponsivePadding(context),
              child: Column(
                children: [
                  Icon(
                    Icons.cloud_off,
                    size: ResponsiveHelper.getResponsiveValue(context, xs: 40.0, sm: 48.0, md: 56.0, lg: 64.0, defaultValue: 48.0),
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No connections configured',
                    style: TextStyle(
                      fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 12.0, sm: 14.0, md: 16.0, defaultValue: 14.0),
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add your first ERPNext connection to get started',
                    style: TextStyle(
                      fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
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
              contentPadding: ResponsiveHelper.getResponsivePadding(context),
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
              title: ResponsiveWrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      connection.name,
                      style: TextStyle(
                        fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 12.0, sm: 14.0, md: 16.0, defaultValue: 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (connection.isActive)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: ResponsiveHelper.getResponsiveValue(context, xs: 5.0, sm: 6.0, md: 8.0, defaultValue: 6.0),
                        vertical: ResponsiveHelper.getResponsiveValue(context, xs: 2.0, sm: 3.0, md: 4.0, defaultValue: 3.0),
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
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    connection.url,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 13.0, defaultValue: 12.0),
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
                    value: 'test',
                    child: Row(
                      children: [
                        const Icon(Icons.wifi_protected_setup, size: 16),
                        const SizedBox(width: 8),
                        const Text('Test Connection'),
                      ],
                    ),
                  ),
                  if (!connection.isActive)
                    PopupMenuItem(
                      value: 'activate',
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, size: 16),
                          const SizedBox(width: 8),
                          const Text('Set as Active'),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit, size: 16),
                        const SizedBox(width: 8),
                        const Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete, size: 16, color: Colors.red),
                        const SizedBox(width: 8),
                        const Text('Delete', style: TextStyle(color: Colors.red)),
                      ],
                    ),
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
          )),
      ],
    );
  }
  
  Widget _buildSyncActionsCard(AppProvider appProvider, ResponsiveScreenType screenType) {
    final isMobile = ResponsiveHelper.isMobile(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: ResponsiveHelper.getResponsivePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sync Actions',
              style: TextStyle(
                fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 14.0, sm: 16.0, md: 18.0, defaultValue: 16.0),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            Text(
              'Synchronize data between ERPNext and the application',
              style: TextStyle(
                fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 14.0, defaultValue: 12.0),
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
              ResponsiveWrap(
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
                          fontSize: ResponsiveHelper.getResponsiveValue(context, xs: 10.0, sm: 12.0, md: 13.0, defaultValue: 12.0),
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
              maxWidth: ResponsiveHelper.getDialogWidth(context),
              maxHeight: ResponsiveHelper.getDialogMaxHeight(context),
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
          actions: ResponsiveHelper.isMobile(context) 
              ? [
                  // Mobile: Stack vertically
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: isLoading ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ]
              : [
                  // Desktop: Horizontal layout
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
        actions: ResponsiveHelper.isMobile(context)
            ? [
                // Mobile: Stack vertically  
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ]
            : [
                // Desktop: Horizontal layout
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
            Expanded(child: Text('Testing connection to ${connection.name}...')),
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

  Widget _buildCredentialsManagementCard(AppProvider appProvider, ResponsiveScreenType screenType) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.security, color: Theme.of(context).primaryColor),
                const SizedBox(width: 12),
                Text(
                  'Authentication & Credentials',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            Text(
              'Standard Login Credentials',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 12),
            
            _buildCredentialRow('Admin', 'admin@innovorex.ai', 'Innovorex@123'),
            const SizedBox(height: 8),
            _buildCredentialRow('Instructor', 'instructor@innovorex.ai', 'Innovorex@123'),
            const SizedBox(height: 8),
            _buildCredentialRow('Student', 'student@innovorex.ai', 'Innovorex@123'),
            
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Platform Synchronization',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'These credentials work across all platforms:',
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Flutter App (Local Authentication)',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  Text(
                    '• Web Interface at ai.innovorex.co.in',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  Text(
                    '• Backend API at backendai.innovorex.co.in',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Data synchronization is real-time between all platforms.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.blue[700],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCredentialRow(String role, String email, String password) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              role,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              email,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                color: Colors.grey[800],
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              password,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncHealthCard(AppProvider appProvider, ResponsiveScreenType screenType) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.health_and_safety, color: Theme.of(context).primaryColor),
                const SizedBox(width: 12),
                Text(
                  'Sync Health Monitoring',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Real-time sync status
            Consumer<AppProvider>(
              builder: (context, provider, child) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHealthStatusRow(
                      'Backend API', 
                      provider.allUsers.isNotEmpty, 
                      '${provider.allUsers.length} users loaded'
                    ),
                    const SizedBox(height: 8),
                    _buildHealthStatusRow(
                      'Subjects Sync', 
                      provider.subjects.isNotEmpty, 
                      '${provider.subjects.length} subjects'
                    ),
                    const SizedBox(height: 8),
                    _buildHealthStatusRow(
                      'Classes Sync', 
                      provider.classes.isNotEmpty, 
                      '${provider.classes.length} classes'
                    ),
                    const SizedBox(height: 8),
                    _buildHealthStatusRow(
                      'Documents Sync', 
                      provider.documents.isNotEmpty, 
                      '${provider.documents.length} documents'
                    ),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green[700], size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Auto-Recovery Enabled',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Automatic health checks every 5 minutes',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  Text(
                    '• Auto-recovery if sync fails for >15 minutes',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  Text(
                    '• Offline queue for failed operations',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  Text(
                    '• Real-time status monitoring',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthStatusRow(String title, bool isHealthy, String details) {
    return Row(
      children: [
        Icon(
          isHealthy ? Icons.check_circle : Icons.error,
          color: isHealthy ? Colors.green : Colors.red,
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Text(
                details,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isHealthy ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            isHealthy ? 'ACTIVE' : 'ERROR',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isHealthy ? Colors.green[700] : Colors.red[700],
            ),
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
    if (name.contains('drawing') || name.contains('painting')) return Icons.brush;
    if (name.contains('games') || name.contains('sports')) return Icons.sports;
    if (name.contains('hindi') || name.contains('telugu') || name.contains('sanskrit')) return Icons.translate;
    return Icons.book; // Default icon
  }
}