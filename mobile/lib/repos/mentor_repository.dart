import '../core/api_client.dart';
import '../models/models.dart';

class MentorRepository {
  MentorRepository(this._api);

  final ApiClient _api;

  Future<MentorDashboard> dashboard() async {
    final result = await _api.get('/mentor/dashboard');
    return MentorDashboard.fromJson(asMap(result.data));
  }

  Future<MentorReport> report() async {
    final result = await _api.get('/mentor/reports');
    return MentorReport.fromJson(asMap(result.data));
  }

  Future<StudentDetail> student(String id) async {
    final result = await _api.get('/mentor/students/$id');
    return StudentDetail.fromJson(asMap(result.data));
  }

  Future<AttendanceHistory> studentAttendance(String id) async {
    final result = await _api.get('/mentor/attendance/students/$id');
    return AttendanceHistory.fromJson(asMap(result.data));
  }

  Future<List<BatchRow>> batches() async {
    final result = await _api.get('/mentor/batches');
    return asMaps(result.data).map(BatchRow.fromJson).toList();
  }

  Future<AttendanceSheet> attendanceSheet(String batchId, String date) async {
    final result = await _api.get('/mentor/batches/$batchId/attendance', {
      'date': date,
    });
    return AttendanceSheet.fromJson(asMap(result.data));
  }

  Future<void> markAttendance(
    String batchId,
    String date,
    Map<String, String> statuses,
  ) async {
    await _api.post('/mentor/batches/$batchId/attendance', {
      'batchId': batchId,
      'date': date,
      'records': statuses.entries
          .map((entry) => {'studentId': entry.key, 'status': entry.value})
          .toList(),
    });
  }

  Future<List<Assignment>> assignments() async {
    final result = await _api.get('/mentor/assignments');
    return asMaps(result.data).map(Assignment.fromJson).toList();
  }

  Future<Assignment> assignment(String id) async {
    final result = await _api.get('/mentor/assignments/$id');
    return Assignment.fromJson(asMap(result.data));
  }

  Future<void> grade(
    String assignmentId,
    String submissionId,
    int marks,
    String feedback,
  ) async {
    await _api.post(
      '/mentor/assignments/$assignmentId/submissions/$submissionId/grade',
      {'marks': marks, 'feedback': feedback},
    );
  }

  Future<List<Notice>> announcements() async {
    final result = await _api.get('/mentor/announcements');
    return asMaps(result.data)
        .map((item) => Notice.fromJson(item, contentKey: 'content'))
        .toList();
  }

  Future<void> createAnnouncement(
    String title,
    String content,
    String target,
  ) async {
    await _api.post('/mentor/announcements', {
      'title': title,
      'content': content,
      'target': target,
    });
  }
}
