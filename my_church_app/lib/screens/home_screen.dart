import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_state.dart';
import 'members/members_screen.dart';
import 'attendance/sunday_checkin_screen.dart';
import 'groups/groups_screen.dart';
import 'visitors/visitors_screen.dart';
import 'events/events_screen.dart';
import 'reports_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    final screens = <Widget>[
      const ReportsScreen(),
      const MembersScreen(),
      const SundayCheckInScreen(),
      const GroupsScreen(),
      const VisitorsScreen(),
      const EventsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Church'),
        actions: [
          PopupMenuButton<Role>(
            tooltip: 'Switch Role (MVP)',
            onSelected: (r) => app.switchRole(r),
            itemBuilder: (context) => const [
              PopupMenuItem(value: Role.admin, child: Text('Admin')),
              PopupMenuItem(value: Role.pastor, child: Text('Pastor')),
              PopupMenuItem(value: Role.leader, child: Text('Leader')),
              PopupMenuItem(value: Role.usher, child: Text('Usher')),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: screens[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Members'),
          NavigationDestination(icon: Icon(Icons.how_to_reg), label: 'Check-in'),
          NavigationDestination(icon: Icon(Icons.groups), label: 'Groups'),
          NavigationDestination(icon: Icon(Icons.person_add), label: 'Visitors'),
          NavigationDestination(icon: Icon(Icons.event), label: 'Events'),
        ],
      ),
    );
  }
}
