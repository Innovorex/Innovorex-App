class User {
  final String id;
  final String email;
  final String name;
  final String role;
  final String? assignedClass; // For students: single class
  final List<ClassSubject>? assignedClassSubjects; // For instructors: class-subject pairs
  final List<String>? assignedSubjects; // For students: subjects within their class
  String? password; // For admin to manage passwords

  User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.assignedClass,
    this.assignedClassSubjects,
    this.assignedSubjects,
    this.password,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? '',
      assignedClass: json['assignedClass'] ?? json['assigned_class'],
      assignedClassSubjects: json['assignedClassSubjects'] != null
          ? (json['assignedClassSubjects'] as List)
              .map((cs) => ClassSubject.fromJson(cs))
              .toList()
          : json['assigned_class_subjects'] != null
              ? (json['assigned_class_subjects'] as List)
                  .map((cs) => ClassSubject.fromJson(cs))
                  .toList()
              : null,
      assignedSubjects: json['assignedSubjects'] != null
          ? List<String>.from(json['assignedSubjects'])
          : json['assigned_subjects'] != null
              ? List<String>.from(json['assigned_subjects'])
              : null,
      password: json['password'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role,
      'assignedClass': assignedClass,
      'assignedClassSubjects': assignedClassSubjects?.map((cs) => cs.toJson()).toList(),
      'assignedSubjects': assignedSubjects,
      'password': password,
    };
  }

  bool get isAdmin => role == 'admin';
  bool get isInstructor => role == 'instructor';
  bool get isStudent => role == 'student';
  
  // Get all classes for an instructor
  List<String> get assignedClasses {
    if (role == 'student' && assignedClass != null) {
      return [assignedClass!];
    } else if (role == 'instructor' && assignedClassSubjects != null) {
      return assignedClassSubjects!.map((cs) => cs.className).toList();
    }
    return [];
  }
  
  // Get all subjects for a user (student or instructor)
  List<String> getAllSubjects() {
    if (role == 'student' && assignedSubjects != null) {
      return assignedSubjects!;
    } else if (role == 'instructor' && assignedClassSubjects != null) {
      final subjects = <String>{};
      for (final cs in assignedClassSubjects!) {
        subjects.addAll(cs.subjects);
      }
      return subjects.toList();
    }
    return [];
  }
}

class ClassSubject {
  final String className;
  final List<String> subjects;

  ClassSubject({
    required this.className,
    required this.subjects,
  });

  factory ClassSubject.fromJson(Map<String, dynamic> json) {
    return ClassSubject(
      className: json['className'] ?? '',
      subjects: json['subjects'] != null
          ? List<String>.from(json['subjects'])
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'className': className,
      'subjects': subjects,
    };
  }
}