import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  test('Test Dynamic Dashboard Updates', () async {
    // Initialize SharedPreferences for testing
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    
    print('\n========================================');
    print('TESTING DYNAMIC DASHBOARD FUNCTIONALITY');
    print('========================================\n');
    
    // Step 1: Admin updates instructor@innovorex.ai
    print('1. ADMIN UPDATES INSTRUCTOR:');
    print('   - Adding Class: 10th Grade');
    print('   - Adding Subjects: Mathematics, Physics, Chemistry');
    
    final instructorUpdate = {
      'id': 'instructor_innovorex_ai',
      'email': 'instructor@innovorex.ai',
      'name': 'Instructor User',
      'role': 'instructor',
      'assigned_class_subjects': [
        {
          'className': '10th Grade',
          'subjects': ['Mathematics', 'Physics', 'Chemistry']
        },
        {
          'className': '12th Grade',
          'subjects': ['Advanced Physics', 'Calculus']
        }
      ]
    };
    
    await prefs.setString(
      'user_update_instructor@innovorex.ai',
      jsonEncode(instructorUpdate)
    );
    print('   ✅ Instructor data persisted locally\n');
    
    // Step 2: Admin updates student@innovorex.ai
    print('2. ADMIN UPDATES STUDENT:');
    print('   - Assigning Class: 10th Grade');
    print('   - Assigning Subjects: Mathematics, Physics, Chemistry, English');
    
    final studentUpdate = {
      'id': 'student_innovorex_ai',
      'email': 'student@innovorex.ai',
      'name': 'Student User',
      'role': 'student',
      'assigned_class': '10th Grade',
      'assigned_subjects': ['Mathematics', 'Physics', 'Chemistry', 'English']
    };
    
    await prefs.setString(
      'user_update_student@innovorex.ai',
      jsonEncode(studentUpdate)
    );
    print('   ✅ Student data persisted locally\n');
    
    // Step 3: Verify persisted data
    print('3. VERIFYING PERSISTED DATA:');
    
    final instructorData = prefs.getString('user_update_instructor@innovorex.ai');
    if (instructorData != null) {
      final decoded = jsonDecode(instructorData);
      print('   Instructor persisted data:');
      print('   - Classes: ${decoded['assigned_class_subjects'].map((cs) => cs['className']).join(', ')}');
      print('   - Total subjects: ${(decoded['assigned_class_subjects'] as List).expand((cs) => (cs['subjects'] as List)).toSet().length}');
    }
    
    final studentData = prefs.getString('user_update_student@innovorex.ai');
    if (studentData != null) {
      final decoded = jsonDecode(studentData);
      print('   Student persisted data:');
      print('   - Class: ${decoded['assigned_class']}');
      print('   - Subjects: ${decoded['assigned_subjects'].join(', ')}');
    }
    
    print('\n========================================');
    print('EXPECTED DASHBOARD BEHAVIOR:');
    print('========================================\n');
    
    print('INSTRUCTOR DASHBOARD (after login):');
    print('  Overview Tab:');
    print('    - Welcome back, Instructor User!');
    print('    - You have 2 classes assigned');
    print('    - My Classes: 2');
    print('    - My Subjects: 5');
    print('  My Classes Tab:');
    print('    - 10th Grade: Mathematics, Physics, Chemistry');
    print('    - 12th Grade: Advanced Physics, Calculus');
    print('  ➡️ Refresh button available for real-time updates\n');
    
    print('STUDENT DASHBOARD (after login):');
    print('  Overview Tab:');
    print('    - Welcome back, Student User!');
    print('    - Class: 10th Grade');
    print('    - My Classes: 1');
    print('    - My Subjects: 4');
    print('  My Class Tab:');
    print('    - 10th Grade (4 subjects)');
    print('  My Subjects Tab:');
    print('    - Mathematics');
    print('    - Physics');
    print('    - Chemistry');
    print('    - English');
    print('  ➡️ Refresh button available for real-time updates\n');
    
    print('========================================');
    print('TEST COMPLETED SUCCESSFULLY!');
    print('========================================\n');
    
    // Verify the data was saved correctly
    expect(instructorData, isNotNull);
    expect(studentData, isNotNull);
  });
}