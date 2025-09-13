import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/app_provider.dart';
import '../../models/erpnext_connection.dart';
import '../../utils/responsive_helper.dart';
import '../../services/sync_service.dart';
import '../../utils/logger.dart';

class ERPNextManagementScreen extends StatefulWidget {
  const ERPNextManagementScreen({super.key});

  @override
  State<ERPNextManagementScreen> createState() => _ERPNextManagementScreenState();
}

class _ERPNextManagementScreenState extends State<ERPNextManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _apiSecretController = TextEditingController();
  final SyncService _syncService = SyncService();
  SyncStatus _syncStatus = SyncStatus.disconnected;
  
  @override
  void initState() {
    super.initState();
    // Listen to sync status updates
    _syncService.syncStatus.listen((status) {
      if (mounted) {
        setState(() {
          _syncStatus = status;
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _apiKeyController.dispose();
    _apiSecretController.dispose();
    super.dispose();
  }

  void _showAddConnectionDialog() {
    _nameController.clear();
    _urlController.clear();
    _apiKeyController.clear();
    _apiSecretController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add ERPNext Connection'),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: ResponsiveHelper.getDialogWidth(context),
            maxHeight: ResponsiveHelper.getDialogMaxHeight(context),
          ),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Connection Name',
                      hintText: 'e.g., Main School ERP',
                      prefixIcon: Icon(Icons.label),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a connection name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      labelText: 'ERPNext URL',
                      hintText: 'https://yoursite.erpnext.com',
                      prefixIcon: Icon(Icons.link),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter ERPNext URL';
                      }
                      if (Uri.tryParse(value)?.hasScheme != true) {
                        return 'Please enter a valid URL';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _apiKeyController,
                    decoration: const InputDecoration(
                      labelText: 'API Key',
                      prefixIcon: Icon(Icons.key),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter API Key';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _apiSecretController,
                    decoration: const InputDecoration(
                      labelText: 'API Secret',
                      prefixIcon: Icon(Icons.security),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter API Secret';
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
                // Mobile: Stack vertically with reduced spacing
                Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: () => _addConnection(),
                        child: const Text('Add Connection'),
                      ),
                      const SizedBox(height: 4), // Reduced from 8 to 4
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ]
            : [
                // Desktop: Horizontal layout
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => _addConnection(),
                  child: const Text('Add Connection'),
                ),
              ],
      ),
    );
  }

  void _addConnection() async {
    if (_formKey.currentState!.validate()) {
      final connection = ERPNextConnection(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        url: _urlController.text,
        apiKey: _apiKeyController.text,
        apiSecret: _apiSecretController.text,
        isActive: false,
        isConnected: false,
        lastSync: null,
      );

      final appProvider = Provider.of<AppProvider>(context, listen: false);
      await appProvider.addERPNextConnection(connection);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ERPNext connection added successfully')),
        );
      }
    }
  }

  IconData _getSyncStatusIcon() {
    switch (_syncStatus) {
      case SyncStatus.connected:
        return Icons.cloud_done;
      case SyncStatus.disconnected:
        return Icons.cloud_off;
      case SyncStatus.syncing:
        return Icons.cloud_sync;
      case SyncStatus.completed:
        return Icons.check_circle;
      case SyncStatus.error:
        return Icons.error_outline;
    }
  }
  
  Color _getSyncStatusColor() {
    switch (_syncStatus) {
      case SyncStatus.connected:
      case SyncStatus.completed:
        return Colors.green;
      case SyncStatus.disconnected:
        return Colors.grey;
      case SyncStatus.syncing:
        return Colors.blue;
      case SyncStatus.error:
        return Colors.red;
    }
  }
  
  String _getSyncStatusText() {
    switch (_syncStatus) {
      case SyncStatus.connected:
        return 'Connected';
      case SyncStatus.disconnected:
        return 'Disconnected';
      case SyncStatus.syncing:
        return 'Syncing...';
      case SyncStatus.completed:
        return 'Synced';
      case SyncStatus.error:
        return 'Sync Error';
    }
  }
  
  void _performFullSync(BuildContext context) async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Starting full synchronization...'),
        duration: Duration(seconds: 2),
      ),
    );
    
    await appProvider.performFullSync();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _syncStatus == SyncStatus.completed 
                ? 'Synchronization completed successfully!' 
                : 'Synchronization failed. Please check logs.',
          ),
          backgroundColor: _syncStatus == SyncStatus.completed 
              ? Colors.green 
              : Colors.red,
        ),
      );
    }
  }

  void _testConnection(ERPNextConnection connection) async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final result = await appProvider.testERPNextConnection(connection);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result ? 'Connection successful!' : 'Connection failed!'),
          backgroundColor: result ? Colors.green : Colors.red,
        ),
      );
    }
  }

  void _setActiveConnection(ERPNextConnection connection) async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    await appProvider.setActiveERPNextConnection(connection);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${connection.name} is now the active connection')),
      );
    }
  }

  void _removeConnection(ERPNextConnection connection) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Connection'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to remove "${connection.name}"?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action cannot be undone.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: ResponsiveHelper.isMobile(context)
            ? [
                // Mobile: Stack vertically with reduced spacing
                Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: () async {
                          final appProvider = Provider.of<AppProvider>(context, listen: false);
                          await appProvider.removeERPNextConnection(connection);
                          if (mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Connection removed')),
                            );
                          }
                        },
                        style: FilledButton.styleFrom(backgroundColor: Colors.red),
                        child: const Text('Remove'),
                      ),
                      const SizedBox(height: 4), // Reduced from 8 to 4
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ]
            : [
                // Desktop: Horizontal layout
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final appProvider = Provider.of<AppProvider>(context, listen: false);
                    await appProvider.removeERPNextConnection(connection);
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Connection removed')),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text('Remove'),
                ),
              ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, screenType) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'ERPNext Connections',
              style: TextStyle(
                fontSize: ResponsiveHelper.getResponsiveValue(
                  context, 
                  xs: 16.0, 
                  sm: 18.0, 
                  md: 20.0, 
                  defaultValue: 18.0
                ),
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/admin/dashboard'),
            ),
            actions: [
              // Sync status indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      _getSyncStatusIcon(),
                      color: _getSyncStatusColor(),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getSyncStatusText(),
                      style: TextStyle(
                        color: _getSyncStatusColor(),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Full sync button
              IconButton(
                icon: AnimatedRotation(
                  turns: _syncStatus == SyncStatus.syncing ? 1 : 0,
                  duration: const Duration(seconds: 1),
                  child: Icon(
                    Icons.sync,
                    color: _syncStatus == SyncStatus.syncing 
                        ? Colors.blue 
                        : Theme.of(context).iconTheme.color,
                  ),
                ),
                onPressed: _syncStatus == SyncStatus.syncing 
                    ? null 
                    : () => _performFullSync(context),
                tooltip: 'Sync All Platforms',
              ),
              if (ResponsiveHelper.isDesktop(context))
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _showAddConnectionDialog,
                  tooltip: 'Add Connection',
                ),
            ],
          ),
          floatingActionButton: ResponsiveHelper.isMobile(context) 
              ? FloatingActionButton(
                  onPressed: _showAddConnectionDialog,
                  child: const Icon(Icons.add),
                )
              : null,
          body: Consumer<AppProvider>(
            builder: (context, appProvider, child) {
              final connections = appProvider.erpNextConnections;
              AppLogger.debug('🔧 ERPNext Management Screen - Connections: ${connections.length}');
              
              return Column(
                children: [
                  // Always show default connection card first
                  Card(
                    margin: ResponsiveHelper.getResponsiveMargin(context).copyWith(top: 16, bottom: 12),
                    color: Colors.blue.shade50,
                    child: Padding(
                      padding: ResponsiveHelper.getResponsivePadding(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Text(
                                          'Education ERP (Built-in)',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            'DEFAULT',
                                            style: TextStyle(
                                              color: Colors.blue,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'https://erpeducation.innovorex.co.in',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ResponsiveWrap(
                            children: [
                              _StatusChip(
                                label: 'Built-in Connection',
                                color: Colors.green,
                              ),
                              _StatusChip(
                                label: 'Ready to sync',
                                color: Colors.blue,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Dynamic connections section
                  Expanded(
                    child: connections.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_circle_outline,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Add More ERPNext Connections',
                                style: Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'The default connection is already configured. Add additional sites if needed.',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 24),
                              FilledButton.icon(
                                onPressed: _showAddConnectionDialog,
                                icon: const Icon(Icons.add),
                                label: const Text('Add Another Connection'),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: ResponsiveHelper.getResponsivePadding(context),
                          itemCount: connections.length,
                          itemBuilder: (context, index) {
                            final connection = connections[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: ResponsiveHelper.getResponsivePadding(context),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: connection.isConnected
                                                ? Colors.green
                                                : connection.isActive
                                                    ? Colors.orange
                                                    : Colors.grey,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    connection.name,
                                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                  if (connection.isActive) ...[ 
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: Colors.blue.withOpacity(0.1),
                                                        borderRadius: BorderRadius.circular(12),
                                                      ),
                                                      child: Text(
                                                        'Active',
                                                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                                          color: Colors.blue,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                connection.url,
                                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          onSelected: (value) {
                                            switch (value) {
                                              case 'test':
                                                _testConnection(connection);
                                                break;
                                              case 'activate':
                                                _setActiveConnection(connection);
                                                break;
                                              case 'remove':
                                                _removeConnection(connection);
                                                break;
                                            }
                                          },
                                          itemBuilder: (context) => [
                                            const PopupMenuItem(
                                              value: 'test',
                                              child: Row(
                                                children: [
                                                  Icon(Icons.wifi_find),
                                                  SizedBox(width: 12),
                                                  Text('Test Connection'),
                                                ],
                                              ),
                                            ),
                                            if (!connection.isActive)
                                              const PopupMenuItem(
                                                value: 'activate',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.check_circle),
                                                    SizedBox(width: 12),
                                                    Text('Set as Active'),
                                                  ],
                                                ),
                                              ),
                                            const PopupMenuItem(
                                              value: 'remove',
                                              child: Row(
                                                children: [
                                                  Icon(Icons.delete, color: Colors.red),
                                                  SizedBox(width: 12),
                                                  Text('Remove', style: TextStyle(color: Colors.red)),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    ResponsiveWrap(
                                      children: [
                                        _StatusChip(
                                          label: connection.isConnected ? 'Connected' : 'Disconnected',
                                          color: connection.isConnected ? Colors.green : Colors.red,
                                        ),
                                        if (connection.lastSync != null)
                                          _StatusChip(
                                            label: 'Last sync: ${_formatDateTime(connection.lastSync!)}',
                                            color: Colors.blue,
                                          ),
                                      ],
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
            },
          ),
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}