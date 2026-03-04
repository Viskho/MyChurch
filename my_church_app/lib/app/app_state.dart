import 'package:flutter/foundation.dart';
import '../db/app_db.dart';

enum Role { admin, pastor, leader, usher }

class Session {
  final String displayName;
  final Role role;
  final int orgId;
  final int branchId;

  Session({
    required this.displayName,
    required this.role,
    required this.orgId,
    required this.branchId,
  });
}

class AppState extends ChangeNotifier {
  final AppDb db;

  // MVP local session (replace later with real auth)
  Session _session = Session(
    displayName: 'Admin User',
    role: Role.admin,
    orgId: 1,
    branchId: 1,
  );

  Session get session => _session;

  AppState(this.db) {
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Seed minimal org/branch if empty
    final orgCount = await db.countOrganizations();
    if (orgCount == 0) {
      final orgId = await db.createOrganization('My Church Organization');
      final branchId = await db.createBranch(orgId, 'Main Branch', 'Cape Town');
      await db.createPastor(branchId, 'Pastor John', '+27 00 000 0000');
      _session = Session(
        displayName: 'Admin User',
        role: Role.admin,
        orgId: orgId,
        branchId: branchId,
      );
      notifyListeners();
    }
  }

  void switchRole(Role role) {
    _session = Session(
      displayName: _session.displayName,
      role: role,
      orgId: _session.orgId,
      branchId: _session.branchId,
    );
    notifyListeners();
  }

  bool canEditMembers() =>
      _session.role == Role.admin || _session.role == Role.pastor;

  bool canCheckIn() =>
      _session.role == Role.admin ||
      _session.role == Role.pastor ||
      _session.role == Role.usher ||
      _session.role == Role.leader;
}
