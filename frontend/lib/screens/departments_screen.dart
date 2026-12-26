import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';

class DepartmentsScreen extends ConsumerWidget {
  const DepartmentsScreen({super.key});

  void _snack(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _edit(BuildContext context, WidgetRef ref, [Department? d]) async {
    final form = GlobalKey<FormState>();
    final name = TextEditingController(text: d?.name);
    final desc = TextEditingController(text: d?.description);
    String? error;
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
        title: Text(d == null ? 'Add department' : 'Edit department'),
        content: SizedBox(
          width: 400,
          child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Name must be at least 2 characters' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: desc, decoration: const InputDecoration(labelText: 'Description (optional)')),
            if (error != null) Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
            ),
          ])),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: saving ? null : () async {
              if (!form.currentState!.validate()) return;
              setS(() { saving = true; error = null; });
              try {
                final dio = ref.read(apiProvider).dio;
                final body = {'name': name.text.trim(), 'description': desc.text.trim()};
                d == null ? await dio.post('/departments', data: body) : await dio.put('/departments/${d.id}', data: body);
                ref.invalidate(departmentsProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                setS(() { saving = false; error = errMsg(e); });
              }
            },
            child: const Text('Save'),
          ),
        ],
      )),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Department d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete department?'),
        content: Text(d.employeeCount == 0
            ? '"${d.name}" will be removed.'
            : '"${d.name}" will be removed. Its ${d.employeeCount} employee(s) will have no department.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).dio.delete('/departments/${d.id}');
      ref.invalidate(departmentsProvider);
    } catch (e) {
      if (context.mounted) _snack(context, errMsg(e));
    }
  }

  Future<void> _assignHead(BuildContext context, WidgetRef ref, Department d) async {
    final employees = await ref.read(apiProvider).dio.get('/employees', queryParameters: {'department_id': d.id});
    final list = (employees.data as List).cast<Map<String,dynamic>>();
    int? selected = d.headEmployeeId;
    if (!context.mounted) return;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
      title: Text('Department head · ${d.name}'),
      content: DropdownButtonFormField<int?>(
        value: selected,
        decoration: const InputDecoration(labelText: 'Select department head'),
        items: [
          const DropdownMenuItem<int?>(value: null, child: Text('No department head')),
          for (final e in list) DropdownMenuItem<int?>(value: e['id'] as int, child: Text('${e['first_name']} ${e['last_name']}')),
        ],
        onChanged: (v) => setS(() => selected = v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () async {
          try {
            await ref.read(apiProvider).dio.patch('/hr/departments/${d.id}/head', data: {'employee_id': selected});
            ref.invalidate(departmentsProvider);
            if (ctx.mounted) Navigator.pop(ctx);
          } catch (e) { _snack(context, errMsg(e)); }
        }, child: const Text('Save')),
      ],
    )));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final depts = ref.watch(departmentsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add department'),
      ),
      body: depts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(errMsg(e))),
        data: (list) => list.isEmpty
            ? const Center(child: Text('No departments yet. Add your first one.'))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final d = list[i];
                  return Card(
                    child: ListTile(
                      title: Text(d.name),
                      subtitle: Text('${d.employeeCount} employee(s) · Head: ${d.headName ?? 'Not assigned'}${d.description.isEmpty ? '' : ' · ${d.description}'}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(tooltip: 'Assign department head', icon: const Icon(Icons.manage_accounts_outlined), onPressed: () => _assignHead(context, ref, d)),
                        IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, ref, d)),
                        IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref, d)),
                      ]),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
