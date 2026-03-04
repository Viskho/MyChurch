import 'package:flutter/material.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Groups (Cell Groups / Youth / Choir / etc.)', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'MVP placeholder UI.\\n'
              'Next: create groups, assign leaders, add members to groups, and track group attendance.',
            ),
          ),
        ),
      ],
    );
  }
}
