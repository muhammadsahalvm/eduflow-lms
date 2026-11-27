import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/admin_repository.dart';

class AdminBatchesScreen extends StatefulWidget {
  const AdminBatchesScreen({
    super.key,
    required this.repo,
    this.initialTab = 0,
  });

  final AdminRepository repo;
  final int initialTab;

  @override
  State<AdminBatchesScreen> createState() => _AdminBatchesScreenState();
}

class _AdminBatchesScreenState extends State<AdminBatchesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Future<List<BatchRow>>? _batches;
  Future<List<MentorRow>>? _mentors;
  Future<List<CourseProgress>>? _courses;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      vsync: this,
    );
    _reload();
  }

  void _reload() {
    setState(() {
      _batches = widget.repo.batches();
      _mentors = widget.repo.mentors();
      _courses = widget.repo.courses();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabs,
          labelColor: AppColors.primaryDark,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Batches'),
            Tab(text: 'Mentors'),
            Tab(text: 'Courses'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _ListFuture(
                _batches,
                (item) => _BatchTile(item),
                'No batches yet.',
                _reload,
              ),
              _ListFuture(
                _mentors,
                (item) => _MentorTile(item),
                'No mentors yet.',
                _reload,
              ),
              _ListFuture(
                _courses,
                (item) => _CourseTile(item),
                'No courses yet.',
                _reload,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ListFuture<T> extends StatelessWidget {
  const _ListFuture(this.future, this.tile, this.empty, this.onRetry);

  final Future<List<T>>? future;
  final Widget Function(T item) tile;
  final String empty;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<T>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LoadingView();
      }
      if (snapshot.hasError) {
        return ErrorView('${snapshot.error}', onRetry: onRetry);
      }
      if (snapshot.data!.isEmpty) return EmptyView(empty);
      return RefreshIndicator(
        onRefresh: () async => onRetry(),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: snapshot.data!.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) => tile(snapshot.data![index]),
        ),
      );
    },
  );
}

class _BatchTile extends StatelessWidget {
  const _BatchTile(this.batch);

  final BatchRow batch;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.groups_outlined, color: AppColors.primary),
      title: Text(
        batch.name,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        '${batch.code}, ${batch.courseTitle}, ${batch.mentorName ?? 'No mentor'}',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${batch.studentCount}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          Text(
            'students',
            style: const TextStyle(fontSize: 10, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}

class _MentorTile extends StatelessWidget {
  const _MentorTile(this.mentor);

  final MentorRow mentor;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Avatar(mentor.name),
      title: Text(
        mentor.name,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text('${mentor.email}, ${mentor.department ?? 'Mentor'}'),
      trailing: Chip(label: Text('${mentor.batchCount ?? 0} batches')),
    ),
  );
}

class _CourseTile extends StatelessWidget {
  const _CourseTile(this.course);

  final CourseProgress course;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.menu_book_outlined, color: AppColors.secondary),
      title: Text(
        course.title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: const Text('Course in the catalog'),
    ),
  );
}
