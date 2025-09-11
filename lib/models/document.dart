import 'dart:typed_data';

class Document {
  final String id;
  final String title;
  final String description;
  final String uploadedBy;
  final String uploadedByName;
  final DateTime uploadedAt;
  final String fileUrl;
  final String fileType;
  final int fileSize;
  final String className;
  final String subject;
  final List<String> tags;
  Uint8List? fileContent;

  Document({
    required this.id,
    required this.title,
    required this.description,
    required this.uploadedBy,
    required this.uploadedByName,
    required this.uploadedAt,
    required this.fileUrl,
    required this.fileType,
    required this.fileSize,
    required this.className,
    required this.subject,
    required this.tags,
    this.fileContent,
  });

  factory Document.fromJson(Map<String, dynamic> json) {
    return Document(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      uploadedBy: json['uploaded_by'] ?? '',
      uploadedByName: json['uploaded_by_name'] ?? '',
      uploadedAt: json['uploaded_at'] != null
          ? DateTime.parse(json['uploaded_at'])
          : DateTime.now(),
      fileUrl: json['file_url'] ?? '',
      fileType: json['file_type'] ?? '',
      fileSize: json['file_size'] ?? 0,
      className: json['class_name'] ?? '',
      subject: json['subject'] ?? '',
      tags: json['tags'] != null
          ? List<String>.from(json['tags'])
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'uploaded_by': uploadedBy,
      'uploaded_by_name': uploadedByName,
      'uploaded_at': uploadedAt.toIso8601String(),
      'file_url': fileUrl,
      'file_type': fileType,
      'file_size': fileSize,
      'class_name': className,
      'subject': subject,
      'tags': tags,
    };
  }

  String get formattedFileSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}