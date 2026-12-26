import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'employee_form_screen.dart';
import 'profile_screen.dart';

class EmployeesScreen extends ConsumerStatefulWidget {
  const EmployeesScreen({super.key});
  @override
  ConsumerState<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends ConsumerState<EmployeesScreen> {
  Timer? _debounce;
  late final TextEditingController _search = TextEditingController(text: ref.read(searchProvider));

  @override
  void dispose() { _debounce?.cancel(); _search.dispose(); super.dispose(); }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => ref.read(searchProvider.notifier).state = v.trim());
  }

  Future<void> _openForm([Employee? e]) async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => EmployeeFormScreen(employee: e)));
    if (saved == true) ref.invalidate(employeesProvider);
  }

  Future<void> _delete(Employee e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete employee?'),
        content: Text('${e.fullName} and their login will be permanently removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).dio.delete('/employees/${e.id}');
      ref.invalidate(employeesProvider);
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errMsg(err))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final employees = ref.watch(employeesProvider);
    final depts = ref.watch(departmentsProvider).value ?? [];
    final deptFilter = ref.watch(deptFilterProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add employee'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _search,
                onChanged: _onSearch,
                decoration: const InputDecoration(
                  hintText: 'Search name, email or title',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int?>(
                value: depts.any((d) => d.id == deptFilter) ? deptFilter : null,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All departments')),
                  for (final d in depts) DropdownMenuItem<int?>(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => ref.read(deptFilterProvider.notifier).state = v,
              ),
            ),
          ]),
        ),
        Expanded(
          child: employees.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(errMsg(e))),
            data: (list) => list.isEmpty
                ? const Center(child: Text('No employees found. Add one or change the filters.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final e = list[i];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(child: Text(e.firstName[0].toUpperCase())),
                          title: Text(e.fullName),
                          subtitle: Text([e.employeeCode, e.jobTitle, e.departmentName].where((s) => s != null && s.isNotEmpty).join(' · ')),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EmployeeDetailScreen(id: e.id))),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _openForm(e)),
                            IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(e)),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ]),
    );
  }
}
