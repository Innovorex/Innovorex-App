import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Login', 'ERPNext', 'Documents', 'System'];
  
  final List<_AuditLog> _logs = [
    _AuditLog(
      id: '1',
      action: 'User Login',
      description: 'Admin user logged in successfully',
      user: 'admin@innovorex.com',
      timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      type: 'Login',
      icon: Icons.login,
      color: Colors.green,
    ),
    _AuditLog(
      id: '2',
      action: 'ERPNext Sync',
      description: 'Synchronized data with ERPNext - 10 students, 3 instructors',
      user: 'System',
      timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
      type: 'ERPNext',
      icon: Icons.sync,
      color: Colors.blue,
    ),
    _AuditLog(
      id: '3',
      action: 'Document Upload',
      description: 'Uploaded document: "Mathematics Chapter 5.pdf"',
      user: 'instructor@innovorex.com',
      timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      type: 'Documents',
      icon: Icons.upload_file,
      color: Colors.orange,
    ),
    _AuditLog(
      id: '4',
      action: 'Settings Updated',
      description: 'Changed sync interval from 15 minutes to 5 minutes',
      user: 'admin@innovorex.com',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      type: 'System',
      icon: Icons.settings,
      color: Colors.purple,
    ),
    _AuditLog(
      id: '5',
      action: 'User Logout',
      description: 'Student user logged out',
      user: 'student@innovorex.com',
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      type: 'Login',
      icon: Icons.logout,
      color: Colors.red,
    ),
    _AuditLog(
      id: '6',
      action: 'ERPNext Connection Test',
      description: 'Tested connection to Education ERP - Success',
      user: 'admin@innovorex.com',
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      type: 'ERPNext',
      icon: Icons.wifi_find,
      color: Colors.green,
    ),
    _AuditLog(
      id: '7',
      action: 'Document Deleted',
      description: 'Deleted document: "Old Assignment.pdf"',
      user: 'instructor@innovorex.com',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      type: 'Documents',
      icon: Icons.delete,
      color: Colors.red,
    ),
    _AuditLog(
      id: '8',
      action: 'User Created',
      description: 'New student account created: student2@innovorex.com',
      user: 'admin@innovorex.com',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      type: 'System',
      icon: Icons.person_add,
      color: Colors.green,
    ),
  ];
  
  List<_AuditLog> get filteredLogs {
    if (_selectedFilter == 'All') {
      return _logs;
    }
    return _logs.where((log) => log.type == _selectedFilter).toList();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Logs'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/dashboard'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _exportLogs(),
            tooltip: 'Export Logs',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshLogs(),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                  ),
                );
              },
            ),
          ),
          
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search logs...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              onChanged: (value) {
                // Implement search functionality
              },
            ),
          ),
          
          // Logs List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredLogs.length,
              itemBuilder: (context, index) {
                final log = filteredLogs[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: log.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        log.icon,
                        color: log.color,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      log.action,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          log.description,
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.person_outline,
                              size: 14,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              log.user,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatTimestamp(log.timestamp),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getTypeColor(log.type).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        log.type,
                        style: TextStyle(
                          fontSize: 11,
                          color: _getTypeColor(log.type),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    onTap: () => _showLogDetails(log),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Color _getTypeColor(String type) {
    switch (type) {
      case 'Login':
        return Colors.green;
      case 'ERPNext':
        return Colors.blue;
      case 'Documents':
        return Colors.orange;
      case 'System':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
  
  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }
  
  void _showLogDetails(_AuditLog log) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: log.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(log.icon, color: log.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(log.action)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow('Log ID', log.id),
            const SizedBox(height: 12),
            _DetailRow('Type', log.type),
            const SizedBox(height: 12),
            _DetailRow('User', log.user),
            const SizedBox(height: 12),
            _DetailRow('Timestamp', log.timestamp.toString()),
            const SizedBox(height: 12),
            _DetailRow('Description', log.description),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  
  Widget _DetailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14),
        ),
      ],
    );
  }
  
  void _exportLogs() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Exporting logs...')),
    );
  }
  
  void _refreshLogs() {
    setState(() {
      // Refresh logs from server
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logs refreshed')),
    );
  }
}

class _AuditLog {
  final String id;
  final String action;
  final String description;
  final String user;
  final DateTime timestamp;
  final String type;
  final IconData icon;
  final Color color;
  
  _AuditLog({
    required this.id,
    required this.action,
    required this.description,
    required this.user,
    required this.timestamp,
    required this.type,
    required this.icon,
    required this.color,
  });
}