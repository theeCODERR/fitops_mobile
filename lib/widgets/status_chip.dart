import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      'active' => (AppColors.success.withValues(alpha: 0.15), AppColors.success, 'Active'),
      'pending' => (AppColors.warning.withValues(alpha: 0.15), AppColors.warning, 'Pending'),
      'expiring' => (AppColors.accent.withValues(alpha: 0.15), AppColors.accent, 'Expiring'),
      'expired' => (AppColors.error.withValues(alpha: 0.15), AppColors.error, 'Expired'),
      'frozen' => (AppColors.textMuted.withValues(alpha: 0.2), AppColors.textSecondary, 'Frozen'),
      'paid' => (AppColors.success.withValues(alpha: 0.15), AppColors.success, 'Paid'),
      'partial' => (AppColors.warning.withValues(alpha: 0.15), AppColors.warning, 'Partial'),
      'unpaid' => (AppColors.error.withValues(alpha: 0.15), AppColors.error, 'Unpaid'),
      'overdue' => (AppColors.error.withValues(alpha: 0.15), AppColors.error, 'Overdue'),
      _ => (AppColors.surfaceAlt, AppColors.textSecondary, status),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
