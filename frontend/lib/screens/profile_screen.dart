import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';

/// Admin view of one employee (opened from the employee list).
class EmployeeDetailScreen extends ConsumerWidget {
  final int id;
  const EmployeeDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emp = ref.watch(employeeProvider(id));
    return Scaffold(
      appBar: AppBar(title: const Text('Employee profile')),
      body: emp.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(errMsg(e))),
        data: (e) => ProfileView(email: e.email, role: 'employee', employee: e),
      ),
    );
  }
}

class ProfileView extends StatelessWidget {
  final String email, role;
  final Employee? employee;
  const ProfileView({super.key, required this.email, required this.role, this.employee});

  @override
  Widget build(BuildContext context) {
    final e = employee;
    final theme = Theme.of(context);
    Widget row(IconData icon, String label, String value) => ListTile(
          leading: Icon(icon),
          title: Text(label, style: theme.textTheme.bodySmall),
          subtitle: Text(value.isEmpty ? '—' : value, style: theme.textTheme.bodyLarge),
        );

    return ListView(padding: const EdgeInsets.all(16), children: [
      Center(child: CircleAvatar(
        radius: 40,
        child: Text((e?.firstName ?? email)[0].toUpperCase(), style: theme.textTheme.headlineMedium),
      )),
      const SizedBox(height: 12),
      Center(child: Text(e?.fullName ?? 'Administrator', style: theme.textTheme.titleLarge)),
      Center(child: Text(e?.jobTitle ?? '')),
      const SizedBox(height: 16),
      Card(child: Column(children: [
        row(Icons.mail_outline, 'Email', email),
        row(Icons.shield_outlined, 'Role', role == 'admin' ? 'Admin' : 'Employee'),
        if (e != null) ...[
          row(Icons.badge_outlined, 'Employee ID', e.employeeCode ?? 'Not generated'),
          row(Icons.work_outline, 'Employment status', e.employmentStatus ?? 'Active'),
          row(Icons.phone_outlined, 'Phone', e.phone),
          row(Icons.apartment_outlined, 'Department', e.departmentName ?? ''),
          row(Icons.event_outlined, 'Hire date', e.hireDate),
          row(Icons.payments_outlined, 'Salary', e.salary.toStringAsFixed(2)),
        ],
      ])),
    ]);
  }
}
