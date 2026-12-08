import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../models/employee.dart';
import '../services/employee_service.dart';
import '../widgets/employee_card.dart';
import '../widgets/employee_list_skeleton.dart';

/// Which employees to show.
enum EmployeeFilter { all, highlighted, active, inactive }

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key, this.service});

  final EmployeeService? service;

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  late final EmployeeService _service = widget.service ?? EmployeeService();
  late Future<List<Employee>> _future = _service.fetchEmployees();

  String _search = '';
  EmployeeFilter _filter = EmployeeFilter.all;

  Future<void> _reload() async {
    // Keep the skeleton up for at least a moment so a quick failure doesn't
    // look like the button did nothing.
    final fetch = _service.fetchEmployees();
    final future = Future.wait<Object?>([
      fetch,
      Future<void>.delayed(const Duration(milliseconds: 700)),
    ]).then((_) => fetch);
    // Block body on purpose: `() => _future = future` would return the Future,
    // which setState rejects, and the screen would not rebuild.
    setState(() {
      _future = future;
    });
    await future.catchError((_) => <Employee>[]);
  }

  /// Applies the search text and the selected filter tab.
  List<Employee> _visible(List<Employee> employees) {
    final query = _search.trim().toLowerCase();

    return employees.where((employee) {
      final matchesFilter = switch (_filter) {
        EmployeeFilter.all => true,
        EmployeeFilter.highlighted => employee.isHighlighted,
        EmployeeFilter.active => employee.isActive,
        EmployeeFilter.inactive => !employee.isActive,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;

      return employee.name.toLowerCase().contains(query) ||
          employee.designation.toLowerCase().contains(query) ||
          employee.department.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    // Dark status-bar icons (clock, battery) so they show on the light background.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            const Positioned.fill(child: _Background()),
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TopBar(onRefresh: _reload),
                  Expanded(child: _buildBody()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return FutureBuilder<List<Employee>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const EmployeeListSkeleton();
        }
        if (snapshot.hasError) {
          debugPrint('Load failed (${_service.baseUrl}): ${snapshot.error}');
          return _ErrorView(
            error: snapshot.error!,
            onRetry: _reload,
          );
        }

        final employees = snapshot.data ?? const <Employee>[];
        final visible = _visible(employees);

        return RefreshIndicator(
          color: AppColors.purple,
          onRefresh: _reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _StatsRow(employees: employees)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: _SearchField(
                    onChanged: (value) => setState(() => _search = value),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _FilterTabs(
                  employees: employees,
                  selected: _filter,
                  onSelected: (filter) => setState(() => _filter = filter),
                ),
              ),
              // Gap between the filter tabs and the first card.
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              if (visible.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyView(noEmployeesAtAll: employees.isEmpty),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        EmployeeCard(employee: visible[index]),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Background image (assets/images/bg.jpeg), stretched to fill the screen.
/// The lavender colour behind it shows while the image loads.
class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.backgroundTop,
      child: Image.asset(
        'assets/images/bg.jpeg',
        fit: BoxFit.cover,
        alignment: Alignment.topRight, // keep the purple wave in the corner
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Icon(Icons.people_alt_rounded, size: 26, color: AppColors.text),
                    // SizedBox(width: 8),
                    Text(
                      'Employees',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2),
                Text(
                  'Manage and view all employee details in one place.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.sync, size: 22, color: AppColors.text),
          ),
        ],
      ),
    );
  }
}

/// Total / Active / 5+ years cards.
class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.employees});

  final List<Employee> employees;

  @override
  Widget build(BuildContext context) {
    final activeCount = employees.where((e) => e.isActive).length;
    final highlightedCount = employees.where((e) => e.isHighlighted).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          _StatTile(
            key: const ValueKey('stat-total'),
            label: 'Total',
            value: employees.length,
            icon: Icons.people_outline,
            iconColor: AppColors.statBlue,
          ),
          const SizedBox(width: 10),
          _StatTile(
            key: const ValueKey('stat-active'),
            label: 'Active',
            value: activeCount,
            icon: Icons.work_outline,
            iconColor: AppColors.statGreen,
          ),
          const SizedBox(width: 10),
          _StatTile(
            key: const ValueKey('stat-highlighted'),
            label: '5+ years',
            value: highlightedCount,
            icon: Icons.workspace_premium_outlined,
            iconColor: AppColors.statOrange,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: _whiteCard(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 0),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _whiteCard(radius: 12),
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: const TextStyle(color: AppColors.text, fontSize: 13.5),
        decoration: const InputDecoration(
          hintText: 'Search by name, role, or department...',
          hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13.5),
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 12, right: 4),
            child: Icon(Icons.search, color: AppColors.textMuted, size: 20),
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }
}

/// Pill tabs; the selected one has purple text and a purple underline.
class _FilterTabs extends StatelessWidget {
  const _FilterTabs({
    required this.employees,
    required this.selected,
    required this.onSelected,
  });

  final List<Employee> employees;
  final EmployeeFilter selected;
  final ValueChanged<EmployeeFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final counts = {
      EmployeeFilter.all: employees.length,
      EmployeeFilter.highlighted: employees.where((e) => e.isHighlighted).length,
      EmployeeFilter.active: employees.where((e) => e.isActive).length,
      EmployeeFilter.inactive: employees.where((e) => !e.isActive).length,
    };
    const labels = {
      EmployeeFilter.all: 'All',
      EmployeeFilter.highlighted: '5+ years',
      EmployeeFilter.active: 'Active',
      EmployeeFilter.inactive: 'Inactive',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final filter in EmployeeFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _FilterTab(
                key: ValueKey('filter-${filter.name}'),
                label: '${labels[filter]} (${counts[filter]})',
                selected: selected == filter,
                onTap: () => onSelected(filter),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  color: selected ? AppColors.purple : AppColors.text,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              const SizedBox(height: 5),
              // Purple underline on the selected tab.
              Container(
                height: 2.5,
                width: 36,
                decoration: BoxDecoration(
                  color: selected ? AppColors.purple : Colors.transparent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.noEmployeesAtAll});

  final bool noEmployeesAtAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.person_search_outlined, size: 56, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            noEmployeesAtAll ? 'No employees yet.' : 'No employees match.',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          if (!noEmployeesAtAll) ...[
            const SizedBox(height: 4),
            const Text(
              'Try a different search or filter.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  /// Turns the raw error into an icon, title and hint the user can act on.
  (IconData, String, String) _describe() {
    if (error is SocketException ||
        (error is http.ClientException && error.toString().contains('SocketException'))) {
      return (
        Icons.wifi_off,
        'No internet connection',
        'Please check your Wi-Fi or mobile data and try again.',
      );
    }
    if (error is TimeoutException) {
      return (
        Icons.hourglass_empty,
        'Server is taking too long',
        'The server may be starting up. Please wait a moment and try again.',
      );
    }
    return (
      Icons.cloud_off,
      'Could not load employees',
      'Something went wrong on the server. Please try again later.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final (icon, title, hint) = _describe();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.purpleLight,
              child: Icon(icon, size: 36, color: AppColors.purple),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.text),
            ),
            const SizedBox(height: 8),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// White rounded box with a soft purple-tinted shadow (used by tiles and search).
BoxDecoration _whiteCard({required double radius}) {
  return BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
    boxShadow: const [
      BoxShadow(color: AppColors.shadow, blurRadius: 12, offset: Offset(0, 4)),
    ],
  );
}
