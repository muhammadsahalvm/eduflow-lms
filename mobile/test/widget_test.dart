import 'package:flutter_test/flutter_test.dart';

import 'package:eduflow_mobile/core/format.dart';
import 'package:eduflow_mobile/models/models.dart';

void main() {
  test('parses the login payload and derives a display name', () {
    final user = AuthUser.fromLogin({
      'id': 'u1',
      'email': 'student.alice@eduflow.app',
      'firstName': 'Alice',
      'lastName': 'Martins',
      'role': 'STUDENT',
      'status': 'ACTIVE',
    });
    expect(user.fullName, 'Alice Martins');
    expect(user.role, 'STUDENT');
  });

  test('formats initials and parses dates', () {
    expect(Fmt.initials('Alice Martins'), 'AM');
    expect(Fmt.parseDate('2026-11-27T10:00:00.000Z'), isA<DateTime>());
  });

  test('maps attendance into a percentage', () {
    final student = StudentRow.fromJson({
      'id': 's1',
      'admissionNumber': 'EDF-2026-0001',
      'attendanceCount': 4,
      'attendanceSummary': {'PRESENT': 3, 'ABSENT': 1},
      'user': {
        'firstName': 'Alice',
        'lastName': 'Martins',
        'email': 'a@example.com',
        'status': 'ACTIVE',
      },
    });
    expect(student.attendancePercent, 75);
    expect(student.name, 'Alice Martins');
  });
}
