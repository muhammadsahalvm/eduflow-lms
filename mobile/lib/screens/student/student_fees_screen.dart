import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

/// Student fee balance, access note and payment history.
///
/// Mirrors the React `StudentFeesPage`: a summary of total/paid/remaining,
/// the course-content access explanation and the recorded payments.
class StudentFeesScreen extends StatefulWidget {
  const StudentFeesScreen({super.key, required this.repo});

  final StudentRepository repo;

  @override
  State<StudentFeesScreen> createState() => _StudentFeesScreenState();
}

class _FeesData {
  const _FeesData({required this.summary, required this.payments});

  final FeeSummary? summary;
  final List<FeePayment> payments;
}

class _StudentFeesScreenState extends State<StudentFeesScreen> {
  Future<_FeesData>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
    _future = _load();
  });

  Future<_FeesData> _load() async {
    final summary = await widget.repo.myFees();
    final payments = await widget.repo.myPayments();
    return _FeesData(summary: summary, payments: payments);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_FeesData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading your fees…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }
        final data = snapshot.data!;
        final summary = data.summary;
        return ScreenPadding(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              children: [
                const PageHero(
                  eyebrow: 'Student finances',
                  title: 'My Fees',
                  subtitle: 'Your fee balance and payment history.',
                ),
                if (summary == null)
                  const EmptyView(
                    'No fee record yet',
                    message:
                        'Your administrator has not set up a fee for your account.',
                    icon: Icons.receipt_long_outlined,
                    compact: true,
                  )
                else ...[
                  _SummaryCard(summary: summary),
                  const SizedBox(height: AppSpacing.md),
                  const _AccessNote(),
                ],
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Payment history',
                  subtitle: data.payments.isEmpty
                      ? null
                      : '${data.payments.length} recorded',
                ),
                Card(
                  child: data.payments.isEmpty
                      ? const EmptyView(
                          'No payments recorded',
                          message:
                              'Payments appear here once your administrator records them.',
                          icon: Icons.payments_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < data.payments.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              _PaymentTile(payment: data.payments[i]),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final FeeSummary summary;

  @override
  Widget build(BuildContext context) {
    final total = summary.totalFee;
    final progress = total <= 0
        ? 1.0
        : (summary.totalPaid / total).clamp(0.0, 1.0) * 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Remaining balance', style: AppTextStyles.caption),
                ),
                _FeeStatusChip(summary.status),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              Fmt.money(summary.remaining),
              style: AppTextStyles.heading.copyWith(
                fontSize: 34,
                color: summary.remaining > 0
                    ? AppColors.ink
                    : AppColors.positive,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProgressLine(progress, height: 10),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MoneyPair(
                    label: 'Total fee',
                    value: Fmt.money(summary.totalFee),
                  ),
                ),
                Expanded(
                  child: _MoneyPair(
                    label: 'Total paid',
                    value: Fmt.money(summary.totalPaid),
                    hint: '${summary.paymentCount} '
                        '${summary.paymentCount == 1 ? 'payment' : 'payments'}',
                  ),
                ),
              ],
            ),
            if (summary.lastPaymentAt != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Last payment ${Fmt.date(summary.lastPaymentAt)}',
                style: AppTextStyles.caption,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MoneyPair extends StatelessWidget {
  const _MoneyPair({required this.label, required this.value, this.hint});

  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(hint!, style: AppTextStyles.caption),
          ),
      ],
    );
  }
}

class _AccessNote extends StatelessWidget {
  const _AccessNote();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline,
              size: 18,
              color: AppColors.muted,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Course content access',
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'Module titles stay visible. Lessons, videos and attachments '
                    'unlock automatically when your balance reaches zero. Your '
                    'administrator can also grant or lock specific modules for '
                    'your account.',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment});

  final FeePayment payment;

  @override
  Widget build(BuildContext context) {
    final reference = payment.reference;
    final note = payment.note;
    final details = <String>[
      _methodLabel(payment.method),
      Fmt.date(payment.paidAt),
      if (reference != null && reference.isNotEmpty) 'Ref $reference',
      if (note != null && note.isNotEmpty) note,
    ];

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.line),
        ),
        child: const Icon(
          Icons.payments_outlined,
          color: AppColors.ink2,
          size: 18,
        ),
      ),
      title: Text(
        Fmt.money(payment.amount),
        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(details.join(' · '), style: AppTextStyles.caption),
      ),
      isThreeLine: details.length > 2,
    );
  }

  static String _methodLabel(String method) {
    final cleaned = method.trim().replaceAll('_', ' ');
    if (cleaned.isEmpty) return 'Payment';
    return cleaned
        .split(' ')
        .map((part) {
          if (part.isEmpty) return part;
          // Keep short acronyms such as UPI; title-case everything else.
          if (part.length <= 3 && part == part.toUpperCase()) return part;
          return part[0].toUpperCase() + part.substring(1).toLowerCase();
        })
        .join(' ');
  }
}

class _FeeStatusChip extends StatelessWidget {
  const _FeeStatusChip(this.status);

  final String status;

  @override
  Widget build(BuildContext context) {
    switch (status.toUpperCase()) {
      case 'PAID':
        return const StatusChip(
          'Paid',
          color: AppColors.positive,
          tint: AppColors.positiveSoft,
        );
      case 'PARTIAL':
        return const StatusChip(
          'Partial',
          color: AppColors.caution,
          tint: AppColors.cautionSoft,
        );
      default:
        return const StatusChip(
          'Unpaid',
          color: AppColors.negative,
          tint: AppColors.negativeSoft,
        );
    }
  }
}
