import 'package:flutter/material.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/admin_repository.dart';
import '../shared/batch_detail_screen.dart';

const _batchStatuses = ['ACTIVE', 'COMPLETED', 'ARCHIVED'];
const _dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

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

  Future<List<MentorRow>> _mentorOptions() async {
    try {
      return await _mentors ?? <MentorRow>[];
    } on Object {
      return <MentorRow>[];
    }
  }

  Future<List<CourseProgress>> _courseOptions() async {
    try {
      return await _courses ?? <CourseProgress>[];
    } on Object {
      return <CourseProgress>[];
    }
  }

  Future<void> _showBatchForm({BatchRow? batch}) async {
    final mentors = await _mentorOptions();
    final courses = await _courseOptions();
    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _BatchFormDialog(
        repo: widget.repo,
        mentors: mentors,
        courses: courses,
        batch: batch,
      ),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _showBatchDetail(BatchRow batch) async {
    final result = await Navigator.of(context).push<String>(
      AppPageRoute(
        child: BatchDetailScreen(
          batch: batch,
          canManage: true,
          detail: () => widget.repo.batchDetail(batch.id),
          onDelete: () => widget.repo.deleteBatch(batch.id),
          onAssignStudents: (existing) => _assignStudents(batch, existing),
          onRemoveStudent: (student) =>
              widget.repo.removeStudentFromBatch(batch.id, student.id),
        ),
      ),
    );
    if (!mounted) return;
    if (result == 'deleted' || result == 'changed') {
      _reload();
    } else if (result == 'edit') {
      await _showBatchForm(batch: batch);
    }
  }

  Future<void> _deleteBatch(BatchRow batch) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete batch?'),
        content: Text('“${batch.name}” and its batch assignments will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repo.deleteBatch(batch.id);
    if (mounted) _reload();
  }

  Future<bool> _assignStudents(
    BatchRow batch,
    List<StudentRow> existing,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AssignStudentsDialog(
        repo: widget.repo,
        batchId: batch.id,
        batchName: batch.name,
        existingIds: existing.map((student) => student.id).toSet(),
      ),
    );
    return saved == true;
  }

  Future<void> _showMentorForm({MentorRow? mentor}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _MentorFormDialog(repo: widget.repo, mentor: mentor),
    );
    if (saved == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _tabs,
                builder: (context, _) {
                  const titles = [
                    ('Cohorts', 'Batches', 'Create cohorts and track learners.'),
                    ('People', 'Mentors', 'Assign mentors to guide each batch.'),
                    (
                      'Curriculum',
                      'Courses',
                      'The course catalog available to batches.',
                    ),
                  ];
                  final item = titles[_tabs.index.clamp(0, 2)];
                  return PageHero(
                    eyebrow: item.$1,
                    title: item.$2,
                    subtitle: item.$3,
                  );
                },
              ),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.line),
                ),
                child: TabBar(
                  controller: _tabs,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.muted,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(height: 34, text: 'Batches'),
                    Tab(height: 34, text: 'Mentors'),
                    Tab(height: 34, text: 'Courses'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _BatchList(
                future: _batches,
                onReload: _reload,
                onCreate: () => _showBatchForm(),
                onOpen: _showBatchDetail,
                onEdit: (batch) => _showBatchForm(batch: batch),
                onDelete: _deleteBatch,
              ),
              _MentorList(
                future: _mentors,
                onReload: _reload,
                onCreate: () => _showMentorForm(),
                onOpen: (mentor) => _showMentorForm(mentor: mentor),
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
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: () async => onRetry(),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          itemCount: snapshot.data!.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) => tile(snapshot.data![index]),
        ),
      );
    },
  );
}

class _BatchList extends StatelessWidget {
  const _BatchList({
    required this.future,
    required this.onReload,
    required this.onCreate,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final Future<List<BatchRow>>? future;
  final VoidCallback onReload;
  final VoidCallback onCreate;
  final Future<void> Function(BatchRow batch) onOpen;
  final Future<void> Function(BatchRow batch) onEdit;
  final Future<void> Function(BatchRow batch) onDelete;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<BatchRow>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LoadingView();
      }
      if (snapshot.hasError) {
        return ErrorView('${snapshot.error}', onRetry: onReload);
      }
      final batches = snapshot.data!;
      return RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: () async => onReload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('New batch'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (batches.isEmpty)
              const EmptyView(
                'No batches yet.',
                message:
                    'Create a batch to schedule classes and assign learners.',
                icon: Icons.groups_outlined,
              )
            else
              for (var i = 0; i < batches.length; i++)
                Column(
                  children: [
                    if (i > 0) const SizedBox(height: 10),
                    _BatchTile(
                      batch: batches[i],
                      onOpen: () => onOpen(batches[i]),
                      onEdit: () => onEdit(batches[i]),
                      onDelete: () => onDelete(batches[i]),
                    ),
                  ],
                ),
          ],
        ),
      );
    },
  );
}

class _BatchTile extends StatelessWidget {
  const _BatchTile({
    required this.batch,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final BatchRow batch;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.fromLTRB(14, 14, 12, 13),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IconBadge(
          icon: Icons.groups_outlined,
          color: AppColors.accent,
          tint: AppColors.accentSoft,
          size: 42,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      batch.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 14),
                    ),
                  ),
                  const SizedBox(width: 6),
                  StatusChip.status(batch.status),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                batch.courseTitle.isEmpty ? 'No course set' : batch.courseTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(fontSize: 11.5),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MetaChip(
                    icon: Icons.tag_rounded,
                    label: batch.code.isEmpty ? 'No code' : batch.code,
                  ),
                  _MetaChip(
                    icon: Icons.people_alt_outlined,
                    label: '${batch.studentCount} students',
                  ),
                  _MetaChip(
                    icon: Icons.workspace_premium_outlined,
                    label: batch.mentorName ?? 'No mentor',
                  ),
                ],
              ),
              if (batch.scheduleLabel.isNotEmpty) ...[
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (var day = 0; day < 7; day++)
                            _ScheduleDayPill(
                              label: const [
                                'S',
                                'M',
                                'T',
                                'W',
                                'T',
                                'F',
                                'S',
                              ][day],
                              selected: batch.classDays.contains(day),
                            ),
                          if (batch.classTime != null &&
                              batch.classTime!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 3),
                              child: Text(
                                batch.classTime!,
                                style: AppTextStyles.caption.copyWith(fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 9),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.visibility_outlined, size: 15),
                    label: const Text('View details'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text('Edit'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 15),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
      ],
    ),
  );
}

class _ScheduleDayPill extends StatelessWidget {
  const _ScheduleDayPill({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    width: 20,
    height: 20,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: selected ? AppColors.accent : Colors.transparent,
      shape: BoxShape.circle,
      border: Border.all(
        color: selected ? AppColors.accent : AppColors.line,
      ),
    ),
    child: Text(
      label,
      style: AppTextStyles.caption.copyWith(
        fontSize: 9,
        color: selected ? Colors.white : AppColors.muted,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.muted),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _MentorList extends StatelessWidget {
  const _MentorList({
    required this.future,
    required this.onReload,
    required this.onCreate,
    required this.onOpen,
  });

  final Future<List<MentorRow>>? future;
  final VoidCallback onReload;
  final VoidCallback onCreate;
  final void Function(MentorRow mentor) onOpen;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<MentorRow>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LoadingView();
      }
      if (snapshot.hasError) {
        return ErrorView('${snapshot.error}', onRetry: onReload);
      }
      final mentors = snapshot.data!;
      return RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: () async => onReload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('New mentor'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (mentors.isEmpty)
              const EmptyView(
                'No mentors yet.',
                message: 'Add a mentor before assigning one to a batch.',
                icon: Icons.person_outline,
              )
            else
              for (var i = 0; i < mentors.length; i++)
                Column(
                  children: [
                    if (i > 0) const SizedBox(height: 10),
                    _MentorTile(mentors[i], () => onOpen(mentors[i])),
                  ],
                ),
          ],
        ),
      );
    },
  );
}

class _MentorTile extends StatelessWidget {
  const _MentorTile(this.mentor, this.onOpen);

  final MentorRow mentor;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.all(14),
    onTap: onOpen,
    child: Row(
      children: [
        Avatar(mentor.name, radius: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                mentor.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyStrong.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                '${mentor.email} · ${mentor.department ?? 'Mentor'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(fontSize: 11.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        PillTag(
          '${mentor.batchCount ?? 0} batches',
          color: AppColors.chartPurple,
          tint: const Color(0xFFF3E9FE),
        ),
      ],
    ),
  );
}

class _CourseTile extends StatelessWidget {
  const _CourseTile(this.course);

  final CourseProgress course;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(
            icon: Icons.menu_book_outlined,
            color: AppColors.chartBlue,
            tint: AppColors.infoSoft,
            size: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  'Course in the catalog',
                  style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          Text(
            '${course.percent}%',
            style: AppTextStyles.bodyStrong.copyWith(
              fontSize: 12,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class _BatchFormDialog extends StatefulWidget {
  const _BatchFormDialog({
    required this.repo,
    required this.mentors,
    required this.courses,
    this.batch,
  });

  final AdminRepository repo;
  final List<MentorRow> mentors;
  final List<CourseProgress> courses;
  final BatchRow? batch;

  @override
  State<_BatchFormDialog> createState() => _BatchFormDialogState();
}

class _BatchFormDialogState extends State<_BatchFormDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _startDate = TextEditingController();
  final _endDate = TextEditingController();
  final _classTime = TextEditingController();
  final _capacity = TextEditingController(text: '30');
  final _description = TextEditingController();

  String? _courseId;
  String? _mentorId;
  String _status = 'ACTIVE';
  List<int> _classDays = <int>[];
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final batch = widget.batch;
    if (batch != null) {
      _name.text = batch.name;
      _code.text = batch.code;
      _startDate.text = batch.startDate == null
          ? ''
          : _isoDate(batch.startDate!);
      _endDate.text = batch.endDate == null ? '' : _isoDate(batch.endDate!);
      _classTime.text = batch.classTime ?? '';
      _capacity.text = '${batch.capacity ?? 30}';
      _description.text = batch.description ?? '';
      _courseId = batch.courseId.isEmpty ? null : batch.courseId;
      _mentorId = batch.mentorId;
      _status = _batchStatuses.contains(batch.status) ? batch.status : 'ACTIVE';
      _classDays = [...batch.classDays];
    } else if (widget.courses.isNotEmpty) {
      _courseId = widget.courses.first.courseId;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _startDate.dispose();
    _endDate.dispose();
    _classTime.dispose();
    _capacity.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final initial = DateTime.tryParse(controller.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) controller.text = _isoDate(picked);
  }

  Future<void> _pickTime() async {
    final parts = _classTime.text.split(':');
    final initial = parts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 9,
            minute: int.tryParse(parts[1]) ?? 0,
          )
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      _classTime.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'name': _name.text.trim(),
      if (_code.text.trim().isNotEmpty) 'code': _code.text.trim(),
      'courseId': _courseId,
      'mentorId': _mentorId,
      'startDate': _startDate.text.trim().isEmpty
          ? null
          : _startDate.text.trim(),
      'endDate': _endDate.text.trim().isEmpty ? null : _endDate.text.trim(),
      'capacity': int.tryParse(_capacity.text.trim()) ?? 30,
      'status': _status,
      'description': _description.text.trim(),
      'classDays': _classDays,
      'classTime': _classTime.text.trim().isEmpty
          ? null
          : _classTime.text.trim(),
    };
    try {
      if (widget.batch == null) {
        await widget.repo.createBatch(payload);
      } else {
        await widget.repo.updateBatch(widget.batch!.id, payload);
      }
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dateField(String label, TextEditingController controller) =>
      TextFormField(
        controller: controller,
        readOnly: true,
        onTap: () => _pickDate(controller),
        decoration: InputDecoration(
          labelText: label,
          hintText: 'YYYY-MM-DD',
          suffixIcon: const Icon(Icons.event_outlined),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) return null;
          return DateTime.tryParse(value.trim()) == null
              ? 'Enter a valid date'
              : null;
        },
      );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.batch == null ? 'Create batch' : 'Edit batch',
                      style: AppTextStyles.section.copyWith(fontSize: 18),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _form,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Batch name',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Batch name is required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _code,
                        decoration: const InputDecoration(
                          labelText: 'Batch code',
                          hintText: 'Generated if left empty',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _courseId,
                        decoration: const InputDecoration(labelText: 'Course'),
                        items: widget.courses
                            .map(
                              (course) => DropdownMenuItem(
                                value: course.courseId,
                                child: Text(course.title),
                              ),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _courseId = value),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Choose a course'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: _mentorId,
                        decoration: const InputDecoration(labelText: 'Mentor'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('No mentor yet'),
                          ),
                          ...widget.mentors.map(
                            (mentor) => DropdownMenuItem<String?>(
                              value: mentor.id,
                              child: Text('${mentor.name}, ${mentor.email}'),
                            ),
                          ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _mentorId = value),
                      ),
                      const SizedBox(height: 16),
                      _dateField('Start date', _startDate),
                      const SizedBox(height: 12),
                      _dateField('End date', _endDate),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _classTime,
                        readOnly: true,
                        onTap: _pickTime,
                        decoration: const InputDecoration(
                          labelText: 'Weekly class time',
                          hintText: '09:30',
                          suffixIcon: Icon(Icons.schedule_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          return RegExp(r'^([01]\d|2[0-3]):[0-5]\d$')
                                  .hasMatch(value.trim())
                              ? null
                              : 'Use 24-hour time such as 09:30';
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Class days', style: AppTextStyles.section),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (var day = 0; day < 7; day++)
                            FilterChip(
                              label: Text(_dayLabels[day]),
                              selected: _classDays.contains(day),
                              onSelected: _saving
                                  ? null
                                  : (selected) {
                                      setState(() {
                                        if (selected) {
                                          _classDays = [..._classDays, day]
                                            ..sort();
                                        } else {
                                          _classDays = _classDays
                                              .where((item) => item != day)
                                              .toList();
                                        }
                                      });
                                    },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _capacity,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Capacity',
                              ),
                              validator: (value) {
                                final capacity = int.tryParse(value ?? '');
                                if (capacity == null ||
                                    capacity < 1 ||
                                    capacity > 500) {
                                  return 'Use 1–500';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _status,
                              decoration: const InputDecoration(
                                labelText: 'Status',
                              ),
                              items: _batchStatuses
                                  .map(
                                    (status) => DropdownMenuItem(
                                      value: status,
                                      child: Text(status),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _saving
                                  ? null
                                  : (value) => setState(
                                      () => _status = value ?? 'ACTIVE',
                                    ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _description,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  PrimaryButton(
                    label: widget.batch == null
                        ? 'Create batch'
                        : 'Save changes',
                    busy: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AssignStudentsDialog extends StatefulWidget {
  const _AssignStudentsDialog({
    required this.repo,
    required this.batchId,
    required this.batchName,
    required this.existingIds,
  });

  final AdminRepository repo;
  final String batchId;
  final String batchName;
  final Set<String> existingIds;

  @override
  State<_AssignStudentsDialog> createState() => _AssignStudentsDialogState();
}

class _AssignStudentsDialogState extends State<_AssignStudentsDialog> {
  final _search = TextEditingController();
  final Set<String> _selected = <String>{};
  late final Future<Paged<StudentRow>> _studentsFuture;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _studentsFuture = widget.repo.allStudents();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selected.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repo.assignStudents(widget.batchId, _selected.toList());
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Assign to ${widget.batchName}',
                    style: AppTextStyles.section.copyWith(fontSize: 18),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search students',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<Paged<StudentRow>>(
              future: _studentsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    '${snapshot.error}',
                    onRetry: () {
                      setState(() {
                        _studentsFuture = widget.repo.allStudents();
                      });
                    },
                  );
                }
                final query = _search.text.trim().toLowerCase();
                final students = snapshot.data!.items.where((student) {
                  if (widget.existingIds.contains(student.id)) return false;
                  return query.isEmpty ||
                      student.name.toLowerCase().contains(query) ||
                      student.email.toLowerCase().contains(query) ||
                      student.admissionNumber.toLowerCase().contains(query);
                }).toList();
                if (students.isEmpty) {
                  return const EmptyView('No available students');
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: students.length,
                  itemBuilder: (context, index) {
                    final student = students[index];
                    return CheckboxListTile(
                      value: _selected.contains(student.id),
                      onChanged: _saving
                          ? null
                          : (checked) {
                              setState(() {
                                if (checked == true) {
                                  _selected.add(student.id);
                                } else {
                                  _selected.remove(student.id);
                                }
                              });
                            },
                      title: Text(student.name),
                      subtitle: Text(
                        '${student.admissionNumber} · ${student.email}',
                        style: AppTextStyles.caption,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _error!,
                style: AppTextStyles.caption.copyWith(color: AppColors.danger),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                PrimaryButton(
                  label: _selected.isEmpty
                      ? 'Assign students'
                      : 'Assign (${_selected.length})',
                  busy: _saving,
                  onPressed: _selected.isEmpty ? null : _save,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _MentorFormDialog extends StatefulWidget {
  const _MentorFormDialog({required this.repo, this.mentor});

  final AdminRepository repo;
  final MentorRow? mentor;

  @override
  State<_MentorFormDialog> createState() => _MentorFormDialogState();
}

class _MentorFormDialogState extends State<_MentorFormDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _department = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final mentor = widget.mentor;
    if (mentor != null) {
      _name.text = mentor.name;
      _email.text = mentor.email;
      _department.text = mentor.department ?? '';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _department.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.mentor == null) {
        await widget.repo.createMentor({
          'fullName': _name.text.trim(),
          'email': _email.text.trim(),
          'password': _password.text,
          if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
          if (_department.text.trim().isNotEmpty)
            'department': _department.text.trim(),
        });
      } else {
        await widget.repo.updateMentor(widget.mentor!.id, {
          'fullName': _name.text.trim(),
          if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
          if (_department.text.trim().isNotEmpty)
            'department': _department.text.trim(),
        });
        if (_password.text.isNotEmpty) {
          await widget.repo.resetMentorPassword(
            widget.mentor!.id,
            _password.text,
          );
        }
      }
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.mentor == null ? 'Create mentor' : 'Edit mentor',
                      style: AppTextStyles.section.copyWith(fontSize: 18),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _form,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                        ),
                        validator: (value) =>
                            value == null || value.trim().length < 2
                            ? 'Full name is required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _email,
                        enabled: widget.mentor == null,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (value) {
                          if (widget.mentor != null) return null;
                          if (value == null ||
                              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(value.trim())) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phone,
                        decoration: const InputDecoration(labelText: 'Phone'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _department,
                        decoration: const InputDecoration(
                          labelText: 'Department',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: widget.mentor == null
                              ? 'Initial password'
                              : 'New password (optional)',
                        ),
                        validator: (value) {
                          if (widget.mentor != null) return null;
                          if (value == null || value.length < 6) {
                            return 'At least 6 characters';
                          }
                          return null;
                        },
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  PrimaryButton(
                    label: widget.mentor == null
                        ? 'Create mentor'
                        : 'Save changes',
                    busy: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
