import '../models/models.dart';

/// Shared notification surface for students and admins. Keeping this small
/// interface lets the notification sheet serve every signed-in role.
abstract interface class NotificationsRepository {
  Future<List<Notice>> notifications();

  Future<void> markNotificationRead(String id);

  Future<void> markAllNotificationsRead();
}
