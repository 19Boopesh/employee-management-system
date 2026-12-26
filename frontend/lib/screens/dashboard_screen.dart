import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value!;
    if (!user.isAdmin) {
      final e = user.employee;
      return ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: ListTile(
          leading: const Icon(Icons.waving_hand_outlined),
          title: Text('Welcome, ${e?.firstName ?? user.email}'),
          subtitle: Text(e == null ? 'No employee profile is linked to this account.'
              : '${e.jobTitle.isEmpty ? 'Employee' : e.jobTitle} · ${e.departmentName ?? 'No department'}'),
        )),
        if (e != null) Card(child: ListTile(
          leading: const Icon(Icons.event_outlined),
          title: const Text('Joined'),
          subtitle: Text(e.hireDate),
        )),
      ]);
    }

    final data = ref.watch(dashboardProvider);
    return data.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(errMsg(e)))),
      data: (d) {
        final byDept = (d['by_department'] as List).cast<Map>();
        final recent = (d['recent'] as List).map((j) => Employee.fromJson(Map<String, dynamic>.from(j))).toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF087BEF), Color(0xFF19BBD8), Color(0xFF35D69A)])),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Welcome back!', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                const Text('Here is your workforce overview', style: TextStyle(color: Colors.white, fontSize: 12)),
              ])),
              const Icon(Icons.space_dashboard_rounded, color: Colors.white, size: 42),
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Stat('Employees', d['total_employees'], Icons.people_outline)),
            const SizedBox(width: 12),
            Expanded(child: _Stat('Departments', d['total_departments'], Icons.apartment_outlined)),
          ]),
          const SizedBox(height: 16),
          const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Headcount by department', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF18324B)))),
          Card(child: Column(children: [
            if (byDept.isEmpty) const ListTile(title: Text('No departments yet. Add one under Departments.')),
            for (final r in byDept) ListTile(dense: true, title: Text(r['name']), trailing: Text('${r['count']}')),
          ])),
          const SizedBox(height: 16),
          const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Recent hires', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF18324B)))),
          Card(child: Column(children: [
            if (recent.isEmpty) const ListTile(title: Text('No employees yet. Add one under Employees.')),
            for (final e in recent) ListTile(
              dense: true,
              title: Text(e.fullName),
              subtitle: Text(e.departmentName ?? 'No department'),
              trailing: Text(e.hireDate),
            ),
          ])),
        ]);
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  const _Stat(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF087BEF), Color(0xFF35D69A)]), borderRadius: BorderRadius.circular(15)), child: Icon(icon, size: 25, color: Colors.white),),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$value', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: Color(0xFF18324B))),
              Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF8297AA), fontWeight: FontWeight.w600)),
            ]),
          ]),
        ),
      );
}
