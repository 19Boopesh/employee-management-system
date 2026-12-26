class Employee {
  final int id;
  final String firstName, lastName, email, phone, jobTitle, hireDate;
  final String? employeeCode, employmentStatus;
  final double salary;
  final int? departmentId, designationId;
  final String? departmentName;

  const Employee({
    required this.id, required this.firstName, required this.lastName, required this.email,
    required this.phone, required this.jobTitle, required this.hireDate, required this.salary,
    this.departmentId, this.designationId, this.departmentName, this.employeeCode, this.employmentStatus,
  });

  String get fullName => '$firstName $lastName';

  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
        id: j['id'],
        firstName: j['first_name'],
        lastName: j['last_name'],
        email: j['email'],
        phone: j['phone'] ?? '',
        jobTitle: j['job_title'] ?? '',
        hireDate: j['hire_date'],
        salary: (j['salary'] as num).toDouble(),
        departmentId: j['department_id'],
        designationId: j['designation_id'],
        departmentName: j['department_name'],
        employeeCode: j['employee_code'],
        employmentStatus: j['employment_status'],
      );
}

class AppUser {
  final int id;
  final String email, role;
  final Employee? employee;
  const AppUser({required this.id, required this.email, required this.role, this.employee});

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'],
        email: j['email'],
        role: j['role'],
        employee: j['employee'] == null ? null : Employee.fromJson(j['employee']),
      );
}

class Department {
  final int id;
  final String name, description;
  final int employeeCount;
  final int? headEmployeeId;
  final String? headName;
  const Department({required this.id, required this.name, required this.description, required this.employeeCount, this.headEmployeeId, this.headName});

  factory Department.fromJson(Map<String, dynamic> j) => Department(
        id: j['id'],
        name: j['name'],
        description: j['description'] ?? '',
        employeeCount: j['employee_count'] ?? 0,
        headEmployeeId: j['head_employee_id'],
        headName: j['head_name'],
      );
}
