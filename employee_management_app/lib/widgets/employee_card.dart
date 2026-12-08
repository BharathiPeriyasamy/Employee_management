import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../models/employee.dart';

class EmployeeCard extends StatelessWidget {
  const EmployeeCard({super.key, required this.employee});

  final Employee employee;

  // Green highlight: active AND more than 5 years of service.
  static const highlightColor = AppColors.mint;
  static const highlightBorder = AppColors.emerald;

  @override
  Widget build(BuildContext context) {
    final highlighted = employee.isHighlighted;

    final avatarColors = highlighted
        ? AppColors.avatarHighlight
        : AppColors.avatarGradients[
            employee.name.hashCode.abs() % AppColors.avatarGradients.length];

    return Opacity(
      opacity: employee.isActive ? 1 : 0.75,
      child: DecoratedBox(
        // Soft shadow under the card (green-tinted when highlighted).
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: highlighted
                  ? AppColors.emerald.withValues(alpha: 0.18)
                  : AppColors.shadow,
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Card(
          key: ValueKey('employee-${employee.id}'),
          margin: EdgeInsets.zero,
          elevation: 0,
          color: highlighted ? highlightColor : AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            // Same thin border for every card; highlighted cards differ by colour only.
            side: BorderSide(color: AppColors.border.withValues(alpha: 0.6)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Avatar(name: employee.name, colors: avatarColors),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name + Active/Inactive chip
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              employee.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(isActive: employee.isActive, onGreenCard: highlighted),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        employee.designation,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.purple,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Department and email use the full width
                      _InfoRow(icon: Icons.apartment_outlined, text: employee.department),
                      _InfoRow(icon: Icons.mail_outline, text: employee.email),
                      // Joined date on the left, experience badge on the right
                      Row(
                        children: [
                          Expanded(
                            child: _InfoRow(
                              icon: Icons.edit_calendar_outlined,
                              text: 'Joined ${DateFormat.yMMMd().format(employee.joiningDate)}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ExperienceBadge(
                            text: employee.experienceLabel(),
                            highlighted: highlighted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round avatar with a gradient and the employee's initials.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.colors});

  final String name;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.15),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        _initials(name),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.icon),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExperienceBadge extends StatelessWidget {
  const _ExperienceBadge({required this.text, required this.highlighted});

  final String text;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted ? Colors.white : AppColors.purple;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.emerald : AppColors.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted ? AppColors.emerald : AppColors.border,
        ),
        boxShadow: const [
          BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            highlighted ? Icons.workspace_premium : Icons.schedule,
            size: 12,
            color: foreground,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isActive, this.onGreenCard = false});

  final bool isActive;
  final bool onGreenCard;

  @override
  Widget build(BuildContext context) {
    final Color background;
    if (onGreenCard) {
      background = AppColors.card;
    } else if (isActive) {
      background = AppColors.activeBg;
    } else {
      background = AppColors.inactiveBg;
    }
    final foreground = isActive ? AppColors.activeText : AppColors.inactiveText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: foreground),
          const SizedBox(width: 4),
          Text(
            isActive ? 'Active' : 'Inactive',
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
