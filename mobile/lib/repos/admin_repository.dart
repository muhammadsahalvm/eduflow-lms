import '../core/api_client.dart';
import '../models/models.dart';
import 'notifications_repository.dart';

class Paged<T> {
  const Paged(this.items, {this.total = 0, this.page = 1, this.totalPages = 1});

  final List<T> items;
  final int total;
  final int page;
  final int totalPages;
}

class AdminRepository implements NotificationsRepository {
  AdminRepository(this._api);

  final ApiClient _api;

  Future<AdminDashboard> dashboard() async {
    final result = await _api.get('/admin/dashboard');
    return AdminDashboard.fromJson(asMap(result.data));
  }

  Future<Paged<StudentRow>> students({String search = '', int page = 1}) async {
    final result = await _api.get('/admin/students', {
      'search': search,
      'page': page,
      'limit': 20,
    });
    return Paged(
      asMaps(result.data).map(StudentRow.fromJson).toList(),
      total: asInt(result.meta?['total']),
      page: asInt(result.meta?['page'], 1),
      totalPages: asInt(result.meta?['totalPages'], 1),
    );
  }

  Future<StudentDetail> student(String id) async {
    final result = await _api.get('/admin/students/$id');
    return StudentDetail.fromJson(asMap(result.data));
  }

  Future<void> createStudent(Map<String, dynamic> payload) =>
      _api.post('/admin/students', payload);

  Future<void> updateStudent(String id, Map<String, dynamic> payload) =>
      _api.patch('/admin/students/$id', payload);

  Future<void> setStatus(String id, String status) =>
      _api.patch('/admin/students/$id/status', {'status': status});

  Future<void> assignBatch(String id, String? batchId) =>
      _api.patch('/admin/students/$id/batch', {'batchId': batchId});

  Future<void> resetPassword(String id, String password) =>
      _api.post('/admin/students/$id/reset-password', {'password': password});

  Future<void> setStudentFee(String id, double totalFee) =>
      _api.put('/admin/students/$id/fee', {'totalFee': totalFee});

  Future<void> recordStudentPayment(
    String id, {
    required double amount,
    String method = 'CASH',
    String? reference,
    String? note,
    DateTime? paidAt,
  }) =>
      _api.post('/admin/students/$id/payments', {
        'amount': amount,
        'method': method,
        'reference': ?reference,
        'note': ?note,
        'paidAt': ?paidAt?.toIso8601String(),
      });

  Future<void> setStudentModuleAccess(String id, String moduleId, bool allowed) =>
      _api.put('/admin/students/$id/modules/$moduleId/access', {'allowed': allowed});

  Future<void> resetStudentModuleAccess(String id, String moduleId) =>
      _api.delete('/admin/students/$id/modules/$moduleId/access');

  Future<List<MentorRow>> mentors() async {
    final result = await _api.get('/admin/mentors', {'limit': 100});
    return asMaps(result.data).map(MentorRow.fromJson).toList();
  }

  Future<void> createMentor(Map<String, dynamic> payload) =>
      _api.post('/admin/mentors', payload);

  Future<void> updateMentor(String id, Map<String, dynamic> payload) =>
      _api.patch('/admin/mentors/$id', payload);

  Future<void> resetMentorPassword(String id, String password) =>
      _api.post('/admin/mentors/$id/reset-password', {'password': password});

  Future<void> deleteMentor(String id) => _api.delete('/admin/mentors/$id');

  Future<Paged<StudentRow>> allStudents({String search = ''}) async {
    final result = await _api.get('/admin/students', {
      'search': search,
      'limit': 100,
    });
    return Paged(
      asMaps(result.data).map(StudentRow.fromJson).toList(),
      total: asInt(result.meta?['total']),
    );
  }

  Future<List<BatchRow>> batches() async {
    final result = await _api.get('/admin/batches', {'limit': 100});
    return asMaps(result.data).map(BatchRow.fromJson).toList();
  }

  Future<BatchDetail> batchDetail(String id) async {
    final result = await _api.get('/admin/batches/$id');
    return BatchDetail.fromJson(asMap(result.data));
  }

  Future<void> createBatch(Map<String, dynamic> payload) =>
      _api.post('/admin/batches', payload);

  Future<void> updateBatch(String id, Map<String, dynamic> payload) =>
      _api.patch('/admin/batches/$id', payload);

  Future<void> deleteBatch(String id) => _api.delete('/admin/batches/$id');

  Future<void> assignStudents(String batchId, List<String> studentIds) =>
      _api.post('/admin/batches/$batchId/students', {'studentIds': studentIds});

  Future<void> removeStudentFromBatch(String batchId, String studentId) =>
      _api.delete('/admin/batches/$batchId/students/$studentId');

  Future<List<CourseProgress>> courses() async {
    final result = await _api.get('/admin/courses', {'limit': 100});
    return asMaps(result.data)
        .map(
          (item) => CourseProgress(
            courseId: asString(item['id']),
            title: asString(item['title']),
            percent: 0,
          ),
        )
        .toList();
  }

  Future<List<Notice>> announcements() async {
    final result = await _api.get('/admin/announcements', {'limit': 20});
    return asMaps(result.data)
        .map((item) => Notice.fromJson(item, contentKey: 'content'))
        .toList();
  }

  @override
  Future<List<Notice>> notifications() async {
    final result = await _api.get('/admin/notifications', {'limit': 20});
    return asMaps(result.data).map(Notice.fromJson).toList();
  }

  @override
  Future<void> markNotificationRead(String id) =>
      _api.patch('/admin/notifications/$id/read');

  @override
  Future<void> markAllNotificationsRead() =>
      _api.patch('/admin/notifications/read-all');
}
