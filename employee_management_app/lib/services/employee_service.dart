import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/employee.dart';

class EmployeeService {
  EmployeeService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _ownsClient = client == null,
        baseUrl = baseUrl ?? defaultBaseUrl;

  http.Client _client;
  final bool _ownsClient; // true when we created the client ourselves (not in tests)
  final String baseUrl;
  static const String defaultBaseUrl = 'https://employee-management-u4mg.onrender.com';

  Future<List<Employee>> fetchEmployees() async {
    final uri = Uri.parse('$baseUrl/api/employees.php');
    final employees = <Employee>[];
    var page = 1;
    var totalPages = 1;

    do {
      final response = await _postWithRetry(
        uri,
        {'action': 'list', 'page': '$page', 'limit': '100'},
      );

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

  /// Sends the request. On a network error (e.g. internet just switched back on),
  /// starts a fresh connection and tries once more after a short wait.
  Future<http.Response> _postWithRetry(Uri uri, Map<String, String> body) async {
    Future<http.Response> send() => _client
        .post(uri, headers: {'Accept': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 60)); // Render free tier can take ~50s to wake up

    try {
      return await send();
    } on http.ClientException {
      // Old connections may be dead after the network changed: start a new client.
      if (_ownsClient) {
        _client.close();
        _client = http.Client();
      }
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      return send();
    }
  }
}
