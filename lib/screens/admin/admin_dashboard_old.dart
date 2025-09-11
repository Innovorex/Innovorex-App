import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../providers/app_provider.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  void _loadDashboardData() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    await appProvider.fetchERPNextData();
  }

  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0:
        // Dashboard - stay here
        break;
      case 1:
        context.go('/admin/erpnext');
        break;
      case 2:
        context.go('/admin/knowledge-base');
        break;
      case 3:
        context.go('/admin/chat');
        break;
    }
  }

  Future<void> _logout() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    await appProvider.logout();
    if (mounted) {
      context.go('/login');
    }
  }

  void _showLogoutDialog() {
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
              Navigator.of(context).pop();
              _logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 24,
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final actionColor = color ?? theme.colorScheme.primary;

    return Card(
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: actionColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: actionColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: theme.colorScheme.onSurface.withOpacity(0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      body: Consumer<AppProvider>(
        builder: (context, appProvider, child) {
          if (appProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final user = appProvider.currentUser;
          
          return Row(
            children: [
              // Navigation Rail (Desktop) / Bottom Navigation (Mobile)
              if (isDesktop)
                NavigationRail(
                  extended: true,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: Text('Dashboard'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.integration_instructions_outlined),
                      selectedIcon: Icon(Icons.integration_instructions),
                      label: Text('ERPNext'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.library_books_outlined),
                      selectedIcon: Icon(Icons.library_books),
                      label: Text('Knowledge Base'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.chat_outlined),
                      selectedIcon: Icon(Icons.chat),
                      label: Text('AI Chat'),
                    ),
                  ],
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: IconButton(
                          onPressed: _showLogoutDialog,
                          icon: const Icon(Icons.logout),
                          tooltip: 'Logout',
                        ),
                      ),
                    ),
                  ),
                ),

              // Main Content
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    // App Bar
                    SliverAppBar.large(
                      automaticallyImplyLeading: !isDesktop,
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Admin Dashboard'),
                          if (user != null)
                            Text(
                              'Welcome, ${user.name}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                        ],
                      ),
                      actions: [
                        if (!isDesktop)
                          PopupMenuButton(
                            icon: const Icon(Icons.more_vert),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                onTap: _showLogoutDialog,
                                child: const Row(
                                  children: [
                                    Icon(Icons.logout),
                                    SizedBox(width: 12),
                                    Text('Logout'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),

                    // Content
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // Statistics Cards
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final crossAxisCount = constraints.maxWidth > 800 ? 4 : 2;
                              return GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: 1.4,
                                children: [
                                  _buildStatsCard(
                                    icon: Icons.people_outline,
                                    title: 'Total Students',
                                    value: '${appProvider.students.length}',
                                    color: Colors.blue,
                                    subtitle: 'Active learners',
                                    onTap: () => context.go('/admin/erpnext'),
                                  ),
                                  _buildStatsCard(
                                    icon: Icons.school_outlined,
                                    title: 'Instructors',
                                    value: '${appProvider.instructors.length}',
                                    color: Colors.green,
                                    subtitle: 'Teaching staff',
                                    onTap: () => context.go('/admin/erpnext'),
                                  ),
                                  _buildStatsCard(
                                    icon: Icons.library_books_outlined,
                                    title: 'Documents',
                                    value: '${appProvider.documents.length}',
                                    color: Colors.orange,
                                    subtitle: 'Knowledge base',
                                    onTap: () => context.go('/admin/knowledge-base'),
                                  ),
                                  _buildStatsCard(
                                    icon: Icons.chat_outlined,
                                    title: 'Chat Messages',
                                    value: '${appProvider.chatMessages.length}',
                                    color: Colors.purple,
                                    subtitle: 'AI interactions',
                                    onTap: () => context.go('/admin/chat'),
                                  ),
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 32),

                          // Quick Actions Section
                          Text(
                            'Quick Actions',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          
                          const SizedBox(height: 16),

                          _buildQuickAction(
                            icon: Icons.sync,
                            title: 'Sync with ERPNext',
                            description: 'Update student and instructor data from ERPNext',
                            onTap: () async {
                              final success = await appProvider.syncWithERPNext();
                              if (mounted) {
                                Fluttertoast.showToast(
                                  msg: success 
                                      ? "ERPNext sync completed successfully" 
                                      : "ERPNext sync failed",
                                  backgroundColor: success 
                                      ? Colors.green 
                                      : colorScheme.error,
                                  textColor: Colors.white,
                                );
                              }
                            },
                            color: Colors.blue,
                          ),

                          const SizedBox(height: 8),

                          _buildQuickAction(
                            icon: Icons.integration_instructions,
                            title: 'Manage ERPNext Integration',
                            description: 'View and manage ERPNext data integration',
                            onTap: () => context.go('/admin/erpnext'),
                            color: Colors.indigo,
                          ),

                          const SizedBox(height: 8),

                          _buildQuickAction(
                            icon: Icons.upload_file,
                            title: 'Upload Documents',
                            description: 'Add new learning materials to knowledge base',
                            onTap: () => context.go('/admin/knowledge-base'),
                            color: Colors.orange,
                          ),

                          const SizedBox(height: 8),

                          _buildQuickAction(
                            icon: Icons.psychology,
                            title: 'Test AI Assistant',
                            description: 'Chat with the AI to test its capabilities',
                            onTap: () => context.go('/admin/chat'),
                            color: Colors.purple,
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      
      // Bottom Navigation (Mobile only)
      bottomNavigationBar: !isDesktop ? NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.integration_instructions_outlined),
            selectedIcon: Icon(Icons.integration_instructions),
            label: 'ERPNext',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined),
            selectedIcon: Icon(Icons.library_books),
            label: 'Knowledge',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat),
            label: 'Chat',
          ),
        ],
      ) : null,
    );
  }
}