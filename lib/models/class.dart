class SchoolClass {
  final String id;
  final String name;
  final String description;
  final String gradeLevel;
  final int studentCount;

  SchoolClass({
    required this.id,
    required this.name,
    required this.description,
    required this.gradeLevel,
    required this.studentCount,
  });

  factory SchoolClass.fromJson(Map<String, dynamic> json) {
    return SchoolClass(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      gradeLevel: json['grade_level'] ?? '',
      studentCount: json['student_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'grade_level': gradeLevel,
      'student_count': studentCount,
    };
  }
}