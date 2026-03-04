import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../db/app_db.dart';

class VisitorsScreen extends StatefulWidget {
  const VisitorsScreen({super.key});

  @override
  State<VisitorsScreen> createState() => _VisitorsScreenState();
}

class _VisitorsScreenState extends State<VisitorsScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final invitedBy = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    invitedBy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final db = context.read<AppDb>();

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Text('Visitor Capture Form', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: invitedBy, decoration: const InputDecoration(labelText: 'Invited by', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () async {
                        if (name.text.trim().isEmpty) return;
                        await db.addVisitor(
                          orgId: app.session.orgId,
                          branchId: app.session.branchId,
                          fullName: name.text.trim(),
                          phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
                          firstVisitDate: DateTime.now(),
                          invitedBy: invitedBy.text.trim().isEmpty ? null : invitedBy.text.trim(),
                        );
                        name.clear(); phone.clear(); invitedBy.clear();
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Save Visitor'),
                    ),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder(
              stream: db.watchVisitors(app.session.orgId, app.session.branchId),
              builder: (context, snap) {
                final visitors = snap.data ?? const [];
                if (visitors.isEmpty) return const Center(child: Text('No visitors yet.'));
                return ListView.builder(
                  itemCount: visitors.length,
                  itemBuilder: (context, i) {
                    final v = visitors[i];
                    return ListTile(
                      title: Text(v.fullName),
                      subtitle: Text('Status: \  First visit: \'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (s) => db.setVisitorStatus(v.id, s),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'Not contacted', child: Text('Not contacted')),
                          PopupMenuItem(value: 'Called', child: Text('Called')),
                          PopupMenuItem(value: 'Visited', child: Text('Visited')),
                          PopupMenuItem(value: 'Joined', child: Text('Joined')),
                        ],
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
