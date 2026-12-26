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
      ('Dashboard', Icons.dashboard_rounded, const DashboardScreen()),
      if (user.isAdmin) ('Employees', Icons.people_alt_rounded, const EmployeesScreen()),
      if (user.isAdmin) ('Departments', Icons.apartment_rounded, const DepartmentsScreen()),
      if (user.role == 'admin' || user.role == 'hr_manager') ('HR Management', Icons.badge_rounded, const HrManagementScreen()),
      ('Business Modules', Icons.grid_view_rounded, const BusinessModulesScreen()),
      ('Profile', Icons.person_rounded, ProfileView(email: user.email, role: user.role, employee: user.employee)),
    ];
    if (_index >= items.length) _index = 0;
    void select(int i) => setState(() => _index = i);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 800;
      return Scaffold(
        appBar: AppBar(
          title: Row(children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF087BEF), Color(0xFF35D69A)]),
              borderRadius: BorderRadius.circular(11),
            ), child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 19)),
            const SizedBox(width: 11),
            Text(items[_index].$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ]),
          actions: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10), padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(color: const Color(0xFFEAF5FF), borderRadius: BorderRadius.circular(20)),
              alignment: Alignment.center,
              child: Text(user.role.replaceAll('_', ' ').toUpperCase(), style: const TextStyle(fontSize: 9, letterSpacing: .5, fontWeight: FontWeight.w800, color: Color(0xFF087BEF))),
            ),
            IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout_rounded), onPressed: () => ref.read(authProvider.notifier).logout()),
            const SizedBox(width: 5),
          ],
        ),
        body: Row(children: [
          if (wide) ...[
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: _index,
              onDestinationSelected: select,
              extended: c.maxWidth >= 1100,
              labelType: c.maxWidth >= 1100 ? null : NavigationRailLabelType.all,
              destinations: [for (final i in items) NavigationRailDestination(icon: Icon(i.$2), label: Text(i.$1))],
            ),
            const VerticalDivider(width: 1),
          ],
          Expanded(child: Container(
            decoration: const BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFF0F8FF), Color(0xFFF8FCFF), Color(0xFFF0FBF7)],
            )),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1180), child: items[_index].$3),
            ),
          )),
        ]),
        bottomNavigationBar: wide ? null : Container(
          height: 72,
          decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x120B4D78), blurRadius: 16, offset: Offset(0, -4))]),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                InkWell(
                  onTap: () => select(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 86, height: 58, margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                    decoration: BoxDecoration(color: _index == i ? const Color(0xFFEAF5FF) : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(items[i].$2, size: 21, color: _index == i ? const Color(0xFF087BEF) : const Color(0xFF8BA3B8)),
                      const SizedBox(height: 4),
                      Text(items[i].$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, fontWeight: _index == i ? FontWeight.w800 : FontWeight.w500, color: _index == i ? const Color(0xFF087BEF) : const Color(0xFF8297AA))),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
    });
  }
}
