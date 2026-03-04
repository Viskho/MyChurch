import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_db.g.dart';

class Organizations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Branches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orgId => integer()();
  TextColumn get name => text()();
  TextColumn get location => text().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

class Pastors extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get branchId => integer()();
  TextColumn get fullName => text()();
  TextColumn get phone => text().nullable()();
}

class Members extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orgId => integer()();
  IntColumn get branchId => integer()();

  TextColumn get firstName => text()();
  TextColumn get lastName => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get nationalId => text().nullable()();

  TextColumn get address => text().nullable()();
  DateTimeColumn get birthday => dateTime().nullable()();
  TextColumn get maritalStatus => text().nullable()();
  DateTimeColumn get baptismDate => dateTime().nullable()();

  TextColumn get membershipStatus => text().withDefault(const Constant('Active'))();
  TextColumn get ministry => text().nullable()();
  TextColumn get cellGroup => text().nullable()();

  TextColumn get photoPath => text().nullable()();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Groups extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orgId => integer()();
  IntColumn get branchId => integer()();
  TextColumn get name => text()(); // e.g. Youth, Choir
  TextColumn get leaderName => text().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

class GroupMembers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get groupId => integer()();
  IntColumn get memberId => integer()();
}

class AttendanceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orgId => integer()();
  IntColumn get branchId => integer()();

  // serviceType: "SundayService" or "Group:<groupId>"
  TextColumn get serviceType => text()();
  DateTimeColumn get serviceDate => dateTime()();

  IntColumn get memberId => integer()();
  BoolColumn get present => boolean().withDefault(const Constant(true))();
}

class Visitors extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orgId => integer()();
  IntColumn get branchId => integer()();

  TextColumn get fullName => text()();
  TextColumn get phone => text().nullable()();
  DateTimeColumn get firstVisitDate => dateTime()();
  TextColumn get invitedBy => text().nullable()();

  // Not contacted  Called  Visited  Joined
  TextColumn get followUpStatus => text().withDefault(const Constant('Not contacted'))();
}

class Events extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orgId => integer()();
  IntColumn get branchId => integer()();

  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get startAt => dateTime()();
  DateTimeColumn get endAt => dateTime().nullable()();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DriftDatabase(tables: [
  Organizations, Branches, Pastors,
  Members, Groups, GroupMembers,
  AttendanceRecords, Visitors, Events
])
class AppDb extends _ {
  AppDb() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // Connection
  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'my_church_db',
      native: const DriftNativeOptions(),
      web: const DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  // Seed helpers
  Future<int> countOrganizations() async {
    final row = await customSelect('SELECT COUNT(*) as c FROM organizations').getSingle();
    return row.data['c'] as int;
  }

  Future<int> createOrganization(String name) {
    return into(organizations).insert(OrganizationsCompanion.insert(name: name));
  }

  Future<int> createBranch(int orgId, String name, String? location) {
    return into(branches).insert(BranchesCompanion.insert(orgId: orgId, name: name, location: Value(location)));
  }

  Future<int> createPastor(int branchId, String fullName, String? phone) {
    return into(pastors).insert(PastorsCompanion.insert(branchId: branchId, fullName: fullName, phone: Value(phone)));
  }

  // Members
  Stream<List<Member>> watchMembers(int orgId, int branchId, {String? query, bool includeArchived = false}) {
    final q = select(members)
      ..where((m) => m.orgId.equals(orgId) & m.branchId.equals(branchId));

    if (!includeArchived) {
      q.where((m) => m.archived.equals(false));
    }

    if (query != null && query.trim().isNotEmpty) {
      final like = '%%';
      q.where((m) =>
        m.firstName.like(like) |
        m.lastName.like(like) |
        m.phone.like(like) |
        m.nationalId.like(like) |
        m.cellGroup.like(like) |
        m.ministry.like(like) |
        m.membershipStatus.like(like)
      );
    }

    q.orderBy([(m) => OrderingTerm(expression: m.lastName)]);
    return q.watch();
  }

  Future<int> upsertMember(MembersCompanion data, {int? id}) async {
    if (id == null) return into(members).insert(data);
    return (update(members)..where((m) => m.id.equals(id))).write(data);
  }

  Future<int> archiveMember(int id, bool archived) {
    return (update(members)..where((m) => m.id.equals(id)))
        .write(MembersCompanion(archived: Value(archived)));
  }

  // Attendance
  Future<int> checkInSunday({
    required int orgId,
    required int branchId,
    required DateTime date,
    required int memberId,
    required bool present,
  }) {
    return into(attendanceRecords).insert(
      AttendanceRecordsCompanion.insert(
        orgId: orgId,
        branchId: branchId,
        serviceType: 'SundayService',
        serviceDate: date,
        memberId: memberId,
        present: Value(present),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Stream<List<AttendanceRecord>> watchSundayAttendance(int orgId, int branchId, DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final q = select(attendanceRecords)
      ..where((a) =>
          a.orgId.equals(orgId) &
          a.branchId.equals(branchId) &
          a.serviceType.equals('SundayService') &
          a.serviceDate.isBetweenValues(start, end));
    return q.watch();
  }

  // Visitors
  Stream<List<Visitor>> watchVisitors(int orgId, int branchId) {
    final q = select(visitors)
      ..where((v) => v.orgId.equals(orgId) & v.branchId.equals(branchId))
      ..orderBy([(v) => OrderingTerm(expression: v.firstVisitDate, mode: OrderingMode.desc)]);
    return q.watch();
  }

  Future<int> addVisitor({
    required int orgId,
    required int branchId,
    required String fullName,
    String? phone,
    required DateTime firstVisitDate,
    String? invitedBy,
  }) {
    return into(visitors).insert(VisitorsCompanion.insert(
      orgId: orgId,
      branchId: branchId,
      fullName: fullName,
      phone: Value(phone),
      firstVisitDate: firstVisitDate,
      invitedBy: Value(invitedBy),
    ));
  }

  Future<int> setVisitorStatus(int id, String status) {
    return (update(visitors)..where((v) => v.id.equals(id)))
        .write(VisitorsCompanion(followUpStatus: Value(status)));
  }

  // Events/Announcements MVP: stored as Events table
  Stream<List<Event>> watchEvents(int orgId, int branchId) {
    final q = select(events)
      ..where((e) => e.orgId.equals(orgId) & e.branchId.equals(branchId) & e.archived.equals(false))
      ..orderBy([(e) => OrderingTerm(expression: e.startAt, mode: OrderingMode.asc)]);
    return q.watch();
  }

  Future<int> addEvent({
    required int orgId,
    required int branchId,
    required String title,
    String? description,
    required DateTime startAt,
    DateTime? endAt,
  }) {
    return into(events).insert(EventsCompanion.insert(
      orgId: orgId,
      branchId: branchId,
      title: title,
      description: Value(description),
      startAt: startAt,
      endAt: Value(endAt),
    ));
  }
}
