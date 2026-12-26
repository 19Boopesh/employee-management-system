import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import 'dashboard_screen.dart';
import 'departments_screen.dart';
import 'employees_screen.dart';
import 'profile_screen.dart';
import 'hr_management_screen.dart';
import 'business_modules_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value!;
    final items = <(String, IconData, Widget)>[
      ('Dashboard', Icons.dashboard_outlined, const DashboardScreen()),
      if (user.isAdmin) ('Employees', Icons.people_outline, const EmployeesScreen()),
      if (user.isAdmin) ('Departments', Icons.apartment_outlined, const DepartmentsScreen()),
      if (user.role == 'admin' || user.role == 'hr_manager') ('HR Management', Icons.badge_outlined, const HrManagementScreen()),
      ('Business Modules', Icons.business_center_outlined, const BusinessModulesScreen()),
      ('Profile', Icons.person_outline, ProfileView(email: user.email, role: user.role, employee: user.employee)),
    ];
    if (_index >= items.length) _index = 0;

    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1000), child: items[_index].$3),
    );
    void select(int i) => setState(() => _index = i);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 800;
      return Scaffold(
        appBar: AppBar(
          title: Text(items[_index].$1),
          actions: [
            Center(child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(user.role.replaceAll('_', ' ').toUpperCase(), style: Theme.of(context).textTheme.labelLarge),
            )),
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: () => ref.read(authProvider.notifier).logout(),
            ),
          ],
        ),
        body: wide
            ? Row(children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: select,
                  extended: c.maxWidth >= 1100,
                  destinations: [
                    for (final i in items)
                      NavigationRailDestination(icon: Icon(i.$2), label: Text(i.$1)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ])
            : content,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: select,
                destinations: [
                  for (final i in items) NavigationDestination(icon: Icon(i.$2), label: i.$1),
                ],
              ),
      );
    });
  }
}
