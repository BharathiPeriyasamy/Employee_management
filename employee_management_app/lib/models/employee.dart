class Employee {
  final int id;
  final String name;
  final String email;
  final String designation;
  final String department;
  final DateTime joiningDate;
  final bool isActive;
  final int yearsOfService;
  final bool isHighlighted;

  const Employee({
    required this.id,
    required this.name,
    required this.email,
    required this.designation,
    required this.department,
    required this.joiningDate,
    required this.isActive,
    required this.yearsOfService,
    required this.isHighlighted,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      designation: json['designation'] as String,
      department: json['department'] as String,
      joiningDate: DateTime.parse(json['joining_date'] as String),
      isActive: json['is_active'] as bool,
      yearsOfService: json['years_of_service'] as int,
      isHighlighted: json['is_highlighted'] as bool,
    );
  }


  String experienceLabel([DateTime? today]) {
    final now = today ?? DateTime.now();

    // Full months between joining date and today.
    var months = (now.year - joiningDate.year) * 12 + (now.month - joiningDate.month);
    if (now.day < joiningDate.day) months--;
    if (months < 0) months = 0; // joining date in the future

    final years = months ~/ 12;
    final extraMonths = months % 12;

    if (years == 0) {
      if (months == 0) return '< 1 month';
      return months == 1 ? '1 month' : '$months months';
    }
    if (extraMonths == 0) {
      return years == 1 ? '1 year' : '$years years';
    }
    final yearText = years == 1 ? '1 yr' : '$years yrs';
    final monthText = extraMonths == 1 ? '1 mo' : '$extraMonths mos';
    return '$yearText $monthText';
  }
}
