import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'models.dart';

// ---------- Auth ----------
class AuthNotifier extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return null;
    final api = ref.read(apiProvider);
    api.token = token;
    try {
      return await _me();
    } catch (_) {
      api.token = null;
      await prefs.remove('token');
      return null;
    }
  }

  Future<AppUser> _me() async {
    final r = await ref.read(apiProvider).dio.get('/auth/me');
    return AppUser.fromJson(r.data);
  }

  /// Throws on failure so the login form can show the message.
  Future<void> login(String email, String password) async {
    final api = ref.read(apiProvider);
    final r = await api.dio.post('/auth/login', data: {'email': email, 'password': password});
    api.token = r.data['token'];
    (await SharedPreferences.getInstance()).setString('token', api.token!);
    state = AsyncData(await _me());
  }

  Future<void> logout() async {
    ref.read(apiProvider).token = null;
    await (await SharedPreferences.getInstance()).remove('token');
    state = const AsyncData(null);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AppUser?>(AuthNotifier.new);

// ---------- Data ----------
final departmentsProvider = FutureProvider.autoDispose<List<Department>>((ref) async {
  final r = await ref.read(apiProvider).dio.get('/departments');
  return (r.data as List).map((j) => Department.fromJson(j)).toList();
});

final searchProvider = StateProvider<String>((ref) => '');
final deptFilterProvider = StateProvider<int?>((ref) => null);

final employeesProvider = FutureProvider.autoDispose<List<Employee>>((ref) async {
  final search = ref.watch(searchProvider);
  final dept = ref.watch(deptFilterProvider);
  final r = await ref.read(apiProvider).dio.get('/employees', queryParameters: {
    if (search.isNotEmpty) 'search': search,
    if (dept != null) 'department_id': dept,
  });
  return (r.data as List).map((j) => Employee.fromJson(j)).toList();
});

final employeeProvider = FutureProvider.autoDispose.family<Employee, int>((ref, id) async {
  final r = await ref.read(apiProvider).dio.get('/employees/$id');
  return Employee.fromJson(r.data);
});

final dashboardProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final r = await ref.read(apiProvider).dio.get('/dashboard');
  return Map<String, dynamic>.from(r.data);
});

final designationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await ref.read(apiProvider).dio.get('/hr/designations');
  return (r.data as List).map((j) => Map<String, dynamic>.from(j)).toList();
});
