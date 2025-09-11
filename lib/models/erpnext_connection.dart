class ERPNextConnection {
  final String id;
  final String name;
  final String url;
  final String apiKey;
  final String apiSecret;
  final bool isActive;
  final bool isConnected;
  final DateTime? lastSync;
  final Map<String, dynamic>? additionalInfo;

  ERPNextConnection({
    required this.id,
    required this.name,
    required this.url,
    required this.apiKey,
    required this.apiSecret,
    this.isActive = false,
    this.isConnected = false,
    this.lastSync,
    this.additionalInfo,
  });

  ERPNextConnection copyWith({
    String? id,
    String? name,
    String? url,
    String? apiKey,
    String? apiSecret,
    bool? isActive,
    bool? isConnected,
    DateTime? lastSync,
    Map<String, dynamic>? additionalInfo,
  }) {
    return ERPNextConnection(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      apiKey: apiKey ?? this.apiKey,
      apiSecret: apiSecret ?? this.apiSecret,
      isActive: isActive ?? this.isActive,
      isConnected: isConnected ?? this.isConnected,
      lastSync: lastSync ?? this.lastSync,
      additionalInfo: additionalInfo ?? this.additionalInfo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'apiKey': apiKey,
      'apiSecret': apiSecret,
      'isActive': isActive,
      'isConnected': isConnected,
      'lastSync': lastSync?.toIso8601String(),
      'additionalInfo': additionalInfo,
    };
  }

  factory ERPNextConnection.fromJson(Map<String, dynamic> json) {
    return ERPNextConnection(
      id: json['id'],
      name: json['name'],
      url: json['url'],
      apiKey: json['apiKey'],
      apiSecret: json['apiSecret'],
      isActive: json['isActive'] ?? false,
      isConnected: json['isConnected'] ?? false,
      lastSync: json['lastSync'] != null ? DateTime.parse(json['lastSync']) : null,
      additionalInfo: json['additionalInfo']?.cast<String, dynamic>(),
    );
  }

  @override
  String toString() {
    return 'ERPNextConnection(id: $id, name: $name, url: $url, isActive: $isActive, isConnected: $isConnected)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ERPNextConnection && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}