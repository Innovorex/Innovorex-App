class Subject {
  final String id;
  final String name;
  final String code;
  final String description;
  final String classId;
  final int instructorCount;

  Subject({
    required this.id,
    required this.name,
    required this.code,
    required this.description,
    required this.classId,
    required this.instructorCount,
  });

  factory Subject.fromJson(Map<String, dynamic> json) {
    return Subject(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      code: json['code'] ?? '',
      description: json['description'] ?? '',
      classId: json['class_id']?.toString() ?? '',
      instructorCount: json['instructor_count'] ?? json['teacher_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'description': description,
      'class_id': classId,
      'instructor_count': instructorCount,
    };
  }
}