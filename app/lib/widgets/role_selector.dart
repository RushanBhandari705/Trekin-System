import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Reusable 3-option Role Selector for Trekker, Checkpoint Officer, and Admin
class RoleSelector extends StatelessWidget {
  final String selectedRole;
  final ValueChanged<String> onRoleChanged;
  final bool showAdmin;

  const RoleSelector({
    super.key,
    required this.selectedRole,
    required this.onRoleChanged,
    this.showAdmin = true,
  });

  @override
  Widget build(BuildContext context) {
    final roles = [
      {'key': 'trekker', 'label': 'Trekker', 'icon': Icons.terrain},
      {'key': 'officer', 'label': 'Officer', 'icon': Icons.shield_outlined},
      if (showAdmin) {'key': 'admin', 'label': 'Admin', 'icon': Icons.admin_panel_settings_outlined},
    ];

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.95),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: roles.map((role) {
          final isSelected = selectedRole.toLowerCase() == role['key'];
          return Expanded(
            child: GestureDetector(
              onTap: () => onRoleChanged(role['key'] as String),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.forestGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.forestGreen.withValues(alpha: 0.30),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      role['icon'] as IconData,
                      size: 16,
                      color: isSelected ? Colors.white : AppTheme.darkCharcoal,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        role['label'] as String,
                        style: GoogleFonts.nunito(
                          fontSize: 13.5,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                          color: isSelected ? Colors.white : AppTheme.darkCharcoal,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
