import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/app_state.dart';
import '../../db/app_db.dart';

class SundayCheckInScreen extends StatefulWidget {
  const SundayCheckInScreen({super.key});

  @override
  State<SundayCheckInScreen> createState() => _SundayCheckInScreenState();
}

class _SundayCheckInScreenState extends State<SundayCheckInScreen> {
  DateTime date = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final db = context.read<AppDb>();

    if (!app.canCheckIn()) {
      return const Center(child: Text('You do not have permission to check-in.'));
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ListTile(
                  title: const Text('Sunday Service Date'),
                  subtitle: Text('\-\-\'),
                ),
              ),
              FilledButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(DateTime.now().year + 1),
                    initialDate: date,
                  );
                  if (picked != null) setState(() => date = picked);
                },
                icon: const Icon(Icons.date_range),
                label: const Text('Change'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder(
              stream: db.watchMembers(app.session.orgId, app.session.branchId),
              builder: (context, snap) {
                final members = snap.data ?? const [];
                if (members.isEmpty) return const Center(child: Text('Add members first.'));
                return ListView.builder(
                  itemCount: members.length,
                  itemBuilder: (context, i) {
                    final m = members[i];
                    return Card(
                      child: ListTile(
                        title: Text('\ \'),
                        subtitle: Text(m.phone ?? ''),
                        trailing: FilledButton(
                          onPressed: () async {
                            await db.checkInSunday(
                              orgId: app.session.orgId,
                              branchId: app.session.branchId,
                              date: DateTime(date.year, date.month, date.day),
                              memberId: m.id,
                              present: true,
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Checked in \')),
                              );
                            }
                          },
                          child: const Text('Check-in'),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
