import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../db/app_db.dart';
import 'member_editor_screen.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final db = context.read<AppDb>();
    final canEdit = app.canEditMembers();

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search: name, phone, ID, cell group, ministry, status',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: canEdit
                    ? () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const MemberEditorScreen()),
                        )
                    : null,
                icon: const Icon(Icons.person_add),
                label: const Text('Add Member'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder(
              stream: db.watchMembers(app.session.orgId, app.session.branchId, query: query),
              builder: (context, snap) {
                final items = snap.data ?? const [];
                if (items.isEmpty) {
                  return const Center(child: Text('No members found.'));
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final m = items[i];
                    return ListTile(
                      leading: CircleAvatar(child: Text(m.firstName.isNotEmpty ? m.firstName[0] : '?')),
                      title: Text('\ \'),
                      subtitle: Text([
                        if (m.phone != null) m.phone!,
                        if (m.membershipStatus.isNotEmpty) m.membershipStatus,
                        if (m.cellGroup != null && m.cellGroup!.isNotEmpty) 'Cell: \'
                      ].join('  ')),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => MemberEditorScreen(member: m)),
                            );
                          } else if (v == 'archive') {
                            await db.archiveMember(m.id, true);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          const PopupMenuItem(value: 'archive', child: Text('Archive')),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => MemberEditorScreen(member: m, readOnly: !canEdit)),
                        );
                      },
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
