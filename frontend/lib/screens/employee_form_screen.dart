import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';

class EmployeeFormScreen extends ConsumerStatefulWidget {
  final Employee? employee;
  const EmployeeFormScreen({super.key, this.employee});
  @override
  ConsumerState<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends ConsumerState<EmployeeFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Employee? e = widget.employee;
  late final _first = TextEditingController(text: e?.firstName);
  late final _last = TextEditingController(text: e?.lastName);
  late final _email = TextEditingController(text: e?.email);
  late final _password = TextEditingController();
  late final _phone = TextEditingController(text: e?.phone);
  late final _title = TextEditingController(text: e?.jobTitle);
  late final _salary = TextEditingController(text: e == null ? '' : e!.salary.toStringAsFixed(2));
  late DateTime _hire = e == null ? DateTime.now() : DateTime.parse(e!.hireDate);
  late int? _dept = e?.departmentId;
  late int? _designation = e?.designationId;
  bool _saving = false;

  String _fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String? _required(String? v, String label) => (v == null || v.trim().isEmpty) ? '$label is required' : null;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context, initialDate: _hire, firstDate: DateTime(1980), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (d != null) setState(() => _hire = d);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final body = {
      'first_name': _first.text.trim(),
      'last_name': _last.text.trim(),
      'email': _email.text.trim(),
      'phone': _phone.text.trim(),
      'job_title': _title.text.trim(),
      'salary': double.tryParse(_salary.text.trim()) ?? 0,
      'hire_date': _fmt(_hire),
      'department_id': _dept,
      'designation_id': _designation,
      if (_password.text.isNotEmpty) 'password': _password.text,
    };
    try {
      final dio = ref.read(apiProvider).dio;
      e == null ? await dio.post('/employees', data: body) : await dio.put('/employees/${e!.id}', data: body);
      ref.invalidate(departmentsProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (err) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errMsg(err))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final depts = ref.watch(departmentsProvider).value ?? [];
    final designations = ref.watch(designationsProvider).value ?? [];
    Widget gap() => const SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(title: Text(e == null ? 'Add employee' : 'Edit employee')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Row(children: [
                Expanded(child: TextFormField(controller: _first, decoration: const InputDecoration(labelText: 'First name'),
                    validator: (v) => _required(v, 'First name'))),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(controller: _last, decoration: const InputDecoration(labelText: 'Last name'),
                    validator: (v) => _required(v, 'Last name'))),
              ]),
              gap(),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email (used to sign in)'),
                validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email',
              ),
              gap(),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(labelText: e == null ? 'Password' : 'New password (leave blank to keep)'),
                validator: (v) {
                  if (e == null && (v == null || v.length < 6)) return 'Password must be at least 6 characters';
                  if (e != null && v!.isNotEmpty && v.length < 6) return 'Password must be at least 6 characters';
                  return null;
                },
              ),
              gap(),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
                validator: (v) => (v != null && v.length > 20) ? 'Phone is too long' : null,
              ),
              gap(),
              TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Job title')),
              gap(),
              TextFormField(
                controller: _salary,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Salary'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = double.tryParse(v.trim());
                  return (n == null || n < 0) ? 'Enter a valid amount' : null;
                },
              ),
              gap(),
              DropdownButtonFormField<int?>(
                value: depts.any((d) => d.id == _dept) ? _dept : null,
                decoration: const InputDecoration(labelText: 'Department'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('None')),
                  for (final d in depts) DropdownMenuItem<int?>(value: d.id, child: Text(d.name)),
                ],
                onChanged: (v) => setState(() => _dept = v),
              ),
              gap(),
              DropdownButtonFormField<int?>(
                value: designations.any((d) => d['id'] == _designation) ? _designation : null,
                decoration: const InputDecoration(labelText: 'Designation'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Select designation')),
                  for (final d in designations)
                    DropdownMenuItem<int?>(value: d['id'] as int, child: Text(d['title'] as String)),
                ],
                onChanged: (v) => setState(() => _designation = v),
              ),
              gap(),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Hire date', suffixIcon: Icon(Icons.calendar_today_outlined)),
                  child: Text(_fmt(_hire)),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(e == null ? 'Add employee' : 'Save changes'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
