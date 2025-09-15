import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/dashboard_refresh_service.dart';
import '../../utils/responsive_helper.dart';
import '../../utils/logger.dart';

class AdminLayout extends StatefulWidget {
  final Widget child;
  final String currentRoute;
  
  const AdminLayout({
    super.key,
    required this.child,
    required this.currentRoute,
  });

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  final List<_SidebarItem> _sidebarItems = [
    _SidebarItem(icon: Icons.dashboard_outlined, label: 'Dashboard', route: '/admin/dashboard'),
    _SidebarItem(icon: Icons.people_outline, label: 'User Management', route: '/admin/users'),
    _SidebarItem(icon: Icons.book_outlined, label: 'Knowledge Base', route: '/admin/knowledge-base'),
    _SidebarItem(icon: Icons.chat_bubble_outline, label: 'AI Assistant', route: '/admin/chat'),
    _SidebarItem(icon: Icons.hub_outlined, label: 'Integration Hub', route: '/admin/erpnext'),
    _SidebarItem(icon: Icons.settings_applications, label: 'ERPNext Settings', route: '/admin/erpnext-management'),
    _SidebarItem(icon: Icons.analytics_outlined, label: 'Analytics', route: '/admin/analytics'),
    _SidebarItem(icon: Icons.settings_outlined, label: 'Settings', route: '/admin/settings'),
    _SidebarItem(icon: Icons.description_outlined, label: 'Audit Logs', route: '/admin/audit-logs'),
  ];

  int get _selectedIndex {
    final index = _sidebarItems.indexWhere((item) => item.route == widget.currentRoute);
    return index >= 0 ? index : 0;
  }

  void _handleSidebarNavigation(int index) {
    final route = _sidebarItems[index].route;
    if (route != null) {
      AppLogger.debug('🔄 Navigating to: $route');
      context.go(route);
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
            onPressed: () => Navigator.pop(context),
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
    
    return ResponsiveBuilder(
      builder: (context, screenType) {
        final shouldUseDrawer = ResponsiveHelper.shouldUseDrawer(context);
        
        return Scaffold(
          drawer: shouldUseDrawer ? _buildDrawer(user) : null,
          appBar: shouldUseDrawer ? _buildMobileAppBar() : null,
          body: shouldUseDrawer ? _buildMobileBody() : _buildDesktopBody(user, screenType),
        );
      },
    );
  }
  
  PreferredSizeWidget _buildMobileAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF1A1D2E),
      elevation: 0,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF6366F1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.school,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Innovorex AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          // Add refresh status indicator
          const RefreshStatusWidget(),
        ],
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }
  
  Widget _buildDrawer(dynamic user) {
    return Drawer(
      backgroundColor: const Color(0xFF1A1D2E),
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
                    color: const Color(0xFF6366F1),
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
                      'Learning Assistant',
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
                  user?.name ?? 'Admin User',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Admin',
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
            child: SingleChildScrollView(
              child: Column(
                children: _sidebarItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final isSelected = _selectedIndex == index;
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 4, left: 12, right: 12),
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
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      onTap: () {
                        Navigator.pop(context); // Close drawer
                        _handleSidebarNavigation(index);
                      },
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      minVerticalPadding: 0,
                      horizontalTitleGap: 12,
                      dense: true,
                    ),
                  );
                }).toList(),
              ),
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
              onTap: () {
                Navigator.pop(context); // Close drawer
                _logout();
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMobileBody() {
    return widget.child;
  }
  
  Widget _buildDesktopBody(dynamic user, ResponsiveScreenType screenType) {
    final sidebarWidth = ResponsiveHelper.getSidebarWidth(context);
    
    return Row(
      children: [
        // Dark Sidebar - Desktop Only
        if (sidebarWidth > 0)
          Container(
            width: sidebarWidth,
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
                        color: const Color(0xFF6366F1),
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
                          'Learning Assistant',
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
                      user?.name ?? 'Admin User',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Admin',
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
                child: SingleChildScrollView(
                  child: Column(
                    children: _sidebarItems.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      final isSelected = _selectedIndex == index;
                      final sidebarWidth = ResponsiveHelper.getSidebarWidth(context);
                      final isCollapsed = sidebarWidth <= 200;
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 4, left: 12, right: 12),
                        decoration: BoxDecoration(
                          color: isSelected 
                              ? Colors.white.withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Tooltip(
                          message: isCollapsed ? item.label : '',
                          child: ListTile(
                            leading: Icon(
                              item.icon,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.7),
                              size: 20,
                            ),
                            title: !isCollapsed ? Text(
                              item.label,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.7),
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ) : null,
                            onTap: () {
                              AppLogger.debug('🖱️ Clicked on: ${item.label} (index: $index, route: ${item.route})');
                              _handleSidebarNavigation(index);
                            },
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isCollapsed ? 8 : 16, 
                              vertical: 8
                            ),
                            minVerticalPadding: 0,
                            horizontalTitleGap: isCollapsed ? 0 : 12,
                            dense: true,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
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
        
        // Main Content Area - Shows the child widget
        Expanded(
          child: widget.child,
        ),
      ],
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