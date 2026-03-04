import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app/app_state.dart';
import '../db/app_db.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final db = context.read<AppDb>();

    return FutureBuilder(
      future: _load(db, app.session.orgId, app.session.branchId),
      builder: (context, snap) {
        final data = snap.data;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Branch Dashboard', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _stat(context, 'Total active members', data?.activeMembers?.toString() ?? '...'),
                _stat(context, 'New members this month', data?.newThisMonth?.toString() ?? '...'),
                _stat(context, 'Birthdays this month', data?.birthdaysThisMonth?.toString() ?? '...'),
                _stat(context, 'Visitors needing follow-up', data?.visitorsNeedingFollowUp?.toString() ?? '...'),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Attendance trends + consistent absences report will go here next (MVP placeholder).\\n'
                  'Offline check-in is already working in the Check-in tab.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    return SizedBox(
      width: 240,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              const SizedBox(height: 8),
              Text(value, style: Theme.of(context).textTheme.headlineMedium),
            ],
          ),
        ),
      ),
    );
  }

  Future<_ReportData> _load(AppDb db, int orgId, int branchId) async {
    final activeMembers = await db.customSelect(
      'SELECT COUNT(*) as c FROM members WHERE org_id = ? AND branch_id = ? AND archived = 0',
      variables: [Variable.withInt(orgId), Variable.withInt(branchId)],
    ).getSingle();

    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 1);

    final newThisMonth = await db.customSelect(
      'SELECT COUNT(*) as c FROM members WHERE org_id = ? AND branch_id = ? AND created_at >= ? AND created_at < ?',
      variables: [
        Variable.withInt(orgId),
        Variable.withInt(branchId),
        Variable.withDateTime(monthStart),
        Variable.withDateTime(monthEnd),
      ],
    ).getSingle();

    final birthdaysThisMonth = await db.customSelect(
      'SELECT COUNT(*) as c FROM members WHERE org_id = ? AND branch_id = ? AND birthday IS NOT NULL AND strftime("%m", birthday) = ?',
      variables: [
        Variable.withInt(orgId),
        Variable.withInt(branchId),
        Variable.withString(now.month.toString().padLeft(2, '0')),
      ],
    ).getSingle();

    final visitorsNeedFollowUp = await db.customSelect(
      'SELECT COUNT(*) as c FROM visitors WHERE org_id = ? AND branch_id = ? AND follow_up_status != "Joined"',
      variables: [Variable.withInt(orgId), Variable.withInt(branchId)],
    ).getSingle();

    return _ReportData(
      activeMembers: activeMembers.data['c'] as int,
      newThisMonth: newThisMonth.data['c'] as int,
      birthdaysThisMonth: birthdaysThisMonth.data['c'] as int,
      visitorsNeedingFollowUp: visitorsNeedFollowUp.data['c'] as int,
    );
  }
}

class _ReportData {
  final int activeMembers;
  final int newThisMonth;
  final int birthdaysThisMonth;
  final int visitorsNeedingFollowUp;

  _ReportData({
    required this.activeMembers,
    required this.newThisMonth,
    required this.birthdaysThisMonth,
    required this.visitorsNeedingFollowUp,
  });
}
