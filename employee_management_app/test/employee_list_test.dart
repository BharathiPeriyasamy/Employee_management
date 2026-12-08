import 'dart:async';
import 'dart:convert';

import 'package:employee_management_app/models/employee.dart';
import 'package:employee_management_app/screens/employee_list_screen.dart';
import 'package:employee_management_app/screens/splash_screen.dart';
import 'package:employee_management_app/services/employee_service.dart';
import 'package:employee_management_app/widgets/employee_card.dart';
import 'package:employee_management_app/widgets/employee_list_skeleton.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> _emp(int id, String name, bool active, int years, bool hl) => {
      'id': id,
      'name': name,
      'email': '$id@example.com',
      'designation': 'Engineer',
      'department': 'IT',
      'joining_date': '2015-01-01',
      'is_active': active,
      'years_of_service': years,
      'is_highlighted': hl,
    };

/// A reply in the same shape crud.php sends for action=list.
http.Response _listReply(List<Map<String, dynamic>> rows, {int page = 1, int totalPages = 1}) =>
    http.Response(
      jsonEncode({
        'status': 'success',
        'data': rows,
        'meta': {'page': page, 'limit': 100, 'total': rows.length, 'total_pages': totalPages},
      }),
      200,
    );

Future<void> _showScreen(WidgetTester tester, http.Client client) async {
  // A tall phone-sized screen so every card in the test is built.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final service = EmployeeService(client: client, baseUrl: 'http://test');
  await tester.pumpWidget(MaterialApp(home: EmployeeListScreen(service: service)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('splash shows the logo and title, then opens the list', (tester) async {
    final client = MockClient((_) async => _listReply([_emp(1, 'Senior Active', true, 8, true)]));
    final service = EmployeeService(client: client, baseUrl: 'http://test');

    await tester.pumpWidget(MaterialApp(home: SplashScreen(service: service)));
    await tester.pump(const Duration(milliseconds: 1000));

    expect(find.text('Zylu Employee Management'), findsOneWidget);
    expect(find.byType(EmployeeListScreen), findsNothing);

    // After the splash time, the list screen replaces it.
    await tester.pump(SplashScreen.duration);
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(EmployeeListScreen), findsOneWidget);
    expect(find.text('Senior Active'), findsOneWidget);
  });

  test('experience label shows years and/or months', () {
    Employee joined(String date) => Employee.fromJson(_emp(1, 'X', true, 0, false)
      ..['joining_date'] = date);
    final today = DateTime(2026, 12, 8);

    expect(joined('2017-10-07').experienceLabel(today), '9 yrs 2 mos');
    expect(joined('2021-12-08').experienceLabel(today), '5 years');
    expect(joined('2021-12-09').experienceLabel(today), '4 yrs 11 mos');
    expect(joined('2025-11-08').experienceLabel(today), '1 yr 1 mo');
    expect(joined('2026-09-07').experienceLabel(today), '3 months');
    expect(joined('2026-11-08').experienceLabel(today), '1 month');
    expect(joined('2026-12-01').experienceLabel(today), '< 1 month');
    expect(joined('2027-01-01').experienceLabel(today), '< 1 month'); // future date
  });

  testWidgets('highlights only flagged employees in green', (tester) async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/employees.php');
      expect(request.bodyFields['action'], 'list');
      return _listReply([
        _emp(1, 'Senior Active', true, 8, true),
        _emp(2, 'Junior Active', true, 2, false),
        _emp(3, 'Senior Inactive', false, 9, false),
      ]);
    });

    await _showScreen(tester, client);

    Color? cardColor(int id) =>
        tester.widget<Card>(find.byKey(ValueKey('employee-$id'))).color;

    expect(find.text('Senior Active'), findsOneWidget);
    expect(cardColor(1), EmployeeCard.highlightColor);
    expect(cardColor(2), isNot(EmployeeCard.highlightColor));
    expect(cardColor(3), isNot(EmployeeCard.highlightColor));

    // Header numbers: 3 total, 2 active, 1 with 5+ years.
    String stat(String key) => tester
        .widgetList<Text>(find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Text)))
        .first
        .data!;
    expect(stat('stat-total'), '3');
    expect(stat('stat-active'), '2');
    expect(stat('stat-highlighted'), '1');
  });

  testWidgets('filter chips and search narrow the list', (tester) async {
    final client = MockClient((_) async => _listReply([
          _emp(1, 'Senior Active', true, 8, true),
          _emp(2, 'Junior Active', true, 2, false),
          _emp(3, 'Senior Inactive', false, 9, false),
        ]));

    await _showScreen(tester, client);

    // "5+ years" chip shows only the highlighted employee.
    await tester.tap(find.byKey(const ValueKey('filter-highlighted')));
    await tester.pumpAndSettle();
    expect(find.text('Senior Active'), findsOneWidget);
    expect(find.text('Junior Active'), findsNothing);
    expect(find.text('Senior Inactive'), findsNothing);

    // "Inactive" chip.
    await tester.tap(find.byKey(const ValueKey('filter-inactive')));
    await tester.pumpAndSettle();
    expect(find.text('Senior Inactive'), findsOneWidget);
    expect(find.text('Senior Active'), findsNothing);

    // Back to "All", then search.
    await tester.tap(find.byKey(const ValueKey('filter-all')));
    await tester.enterText(find.byType(TextField), 'junior');
    await tester.pumpAndSettle();
    expect(find.text('Junior Active'), findsOneWidget);
    expect(find.text('Senior Active'), findsNothing);

    // Search with no match shows the empty message.
    await tester.enterText(find.byType(TextField), 'nobody');
    await tester.pumpAndSettle();
    expect(find.text('No employees match.'), findsOneWidget);
  });

  testWidgets('loads every page so all employees are shown', (tester) async {
    final client = MockClient((request) async {
      final page = int.parse(request.bodyFields['page']!);
      return page == 1
          ? _listReply([_emp(1, 'Page One', true, 8, true)], page: 1, totalPages: 2)
          : _listReply([_emp(2, 'Page Two', true, 1, false)], page: 2, totalPages: 2);
    });

    await _showScreen(tester, client);

    expect(find.text('Page One'), findsOneWidget);
    expect(find.text('Page Two'), findsOneWidget);
  });

  testWidgets('shows a friendly server error with a retry button', (tester) async {
    final client = MockClient((_) async => http.Response(
          jsonEncode({'status': 'error', 'message': 'Database service is temporarily unavailable.'}),
          200,
        ));

    await _showScreen(tester, client);

    expect(find.text('Could not load employees'), findsOneWidget);
    expect(find.textContaining('Something went wrong on the server'), findsOneWidget);
    expect(find.textContaining('temporarily unavailable'), findsNothing); // raw text hidden
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('shows an error when the server does not send JSON', (tester) async {
    final client = MockClient((_) async => http.Response('<h2>Error</h2>', 500));

    await _showScreen(tester, client);

    expect(find.text('Could not load employees'), findsOneWidget);
  });

  testWidgets('shows "No internet connection" when the phone is offline', (tester) async {
    final client = MockClient((_) async => throw http.ClientException(
          "SocketException: Failed host lookup: 'example.com'",
        ));

    await _showScreen(tester, client);

    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Retry loads the list once the internet is back', (tester) async {
    var online = false;
    final client = MockClient((_) async {
      if (!online) throw http.ClientException('SocketException: Failed host lookup');
      return _listReply([_emp(1, 'Senior Active', true, 8, true)]);
    });

    await _showScreen(tester, client);
    expect(find.text('No internet connection'), findsOneWidget);

    online = true;
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EmployeeListSkeleton), findsOneWidget); // visible feedback

    await tester.pumpAndSettle();
    expect(find.text('Senior Active'), findsOneWidget);
  });

  testWidgets('shows the skeleton while employees are loading', (tester) async {
    final reply = Completer<http.Response>();
    final client = MockClient((_) => reply.future);
    final service = EmployeeService(client: client, baseUrl: 'http://test');

    await tester.pumpWidget(MaterialApp(home: EmployeeListScreen(service: service)));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(EmployeeListSkeleton), findsOneWidget);
    expect(find.byType(EmployeeCard), findsNothing);

    reply.complete(_listReply([_emp(1, 'Senior Active', true, 8, true)]));
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeListSkeleton), findsNothing);
    expect(find.text('Senior Active'), findsOneWidget);
  });
}
