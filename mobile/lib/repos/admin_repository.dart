import '../core/api_client.dart';
import '../models/models.dart';

class Paged<T> {
  const Paged(this.items, {this.total = 0, this.page = 1, this.totalPages = 1});

  final List<T> items;
  final int total;
  final int page;
  final int totalPages;
}

class AdminRepository {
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

  Future<void> assignBatch(String id, String batchId) =>
      _api.patch('/admin/students/$id/batch', {'batchId': batchId});

  Future<void> resetPassword(String id, String password) =>
      _api.post('/admin/students/$id/reset-password', {'password': password});

  Future<List<MentorRow>> mentors() async {
    final result = await _api.get('/admin/mentors', {'limit': 100});
    return asMaps(result.data).map(MentorRow.fromJson).toList();
  }

  Future<List<BatchRow>> batches() async {
    final result = await _api.get('/admin/batches', {'limit': 100});
    return asMaps(result.data).map(BatchRow.fromJson).toList();
  }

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
}
