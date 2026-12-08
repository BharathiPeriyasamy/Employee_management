import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/employee.dart';

class EmployeeService {
  EmployeeService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? defaultBaseUrl;

  final http.Client _client;
  final String baseUrl;
  static const String defaultBaseUrl = 'https://employee-management-u4mg.onrender.com';

  Future<List<Employee>> fetchEmployees() async {
    final uri = Uri.parse('$baseUrl/api/employees.php');
    final employees = <Employee>[];
    var page = 1;
    var totalPages = 1;

    do {
      final response = await _client.post(
        uri,
        headers: {'Accept': 'application/json'},
        body: {'action': 'list', 'page': '$page', 'limit': '100'},
      ).timeout(const Duration(seconds: 60)); // Render free tier can take ~50s to wake up

      // If PHP crashes or the URL is wrong, the reply is HTML, not JSON.
      final Map<String, dynamic> body;
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } on FormatException {
        throw Exception('Server returned ${response.statusCode} (not JSON)');
      }
      if (body['status'] != 'success') {
        throw Exception(body['message'] ?? 'Server returned ${response.statusCode}');
      }

      for (final item in body['data'] as List<dynamic>) {
        employees.add(Employee.fromJson(item as Map<String, dynamic>));
      }

      totalPages = (body['meta'] as Map<String, dynamic>)['total_pages'] as int;
      page++;
    } while (page <= totalPages);

    // Show employees in alphabetical order.
    employees.sort((a, b) => a.name.compareTo(b.name));
    return employees;
  }
}
