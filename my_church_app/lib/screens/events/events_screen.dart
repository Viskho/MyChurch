import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../db/app_db.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final title = TextEditingController();
  final description = TextEditingController();
  DateTime startAt = DateTime.now().add(const Duration(days: 1));

  @override
  void dispose() {
    title.dispose();
    description.dispose();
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
                  Text('Post announcement / event (per branch)', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: description, maxLines: 2, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: Text('Starts: \')),
                      FilledButton(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            firstDate: DateTime.now().subtract(const Duration(days: 1)),
                            lastDate: DateTime(DateTime.now().year + 2),
                            initialDate: startAt,
                          );
                          if (d != null) {
                            setState(() => startAt = DateTime(d.year, d.month, d.day, startAt.hour, startAt.minute));
                          }
                        },
                        child: const Text('Pick date'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () async {
                        if (title.text.trim().isEmpty) return;
                        await db.addEvent(
                          orgId: app.session.orgId,
                          branchId: app.session.branchId,
                          title: title.text.trim(),
                          description: description.text.trim().isEmpty ? null : description.text.trim(),
                          startAt: startAt,
                        );
                        title.clear();
                        description.clear();
                      },
                      icon: const Icon(Icons.campaign),
                      label: const Text('Post'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder(
              stream: db.watchEvents(app.session.orgId, app.session.branchId),
              builder: (context, snap) {
                final events = snap.data ?? const [];
                if (events.isEmpty) return const Center(child: Text('No events yet.'));
                return ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, i) {
                    final e = events[i];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.event),
                        title: Text(e.title),
                        subtitle: Text([
                          e.startAt.toLocal().toString(),
                          if (e.description != null) e.description!,
                        ].join('\\n')),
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
