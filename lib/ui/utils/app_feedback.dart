import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';

class AppFeedback {
  static void showSuccess(BuildContext context, String message) {
    _showSnackBar(
      context,
      message,
      backgroundColor: AppTheme.neonGreen.withValues(alpha: 0.1),
      borderColor: AppTheme.neonGreen,
      icon: Icons.check_circle_outline,
      textColor: AppTheme.neonGreen,
    );
  }

  static void showError(BuildContext context, String message) {
    _showSnackBar(
      context,
      message,
      backgroundColor: AppTheme.errorRed,
      borderColor: AppTheme.errorRed,
      icon: Icons.error_outline,
      textColor: Colors.white,
    );
  }

  static void showWarning(BuildContext context, String message) {
    _showSnackBar(
      context,
      message,
      backgroundColor: AppTheme.neonOrange.withValues(alpha: 0.1),
      borderColor: AppTheme.neonOrange,
      icon: Icons.warning_amber_rounded,
      textColor: AppTheme.neonOrange,
    );
  }

  static void showInfo(BuildContext context, String message) {
    _showSnackBar(
      context,
      message,
      backgroundColor: AppTheme.neonBlue.withValues(alpha: 0.1),
      borderColor: AppTheme.neonBlue,
      icon: Icons.info_outline,
      textColor: AppTheme.neonBlue,
    );
  }

  static void showLoading(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.textGrey.withValues(alpha: 0.1)),
          ),
          child: const CircularProgressIndicator(color: AppTheme.neonBlue),
        ),
      ),
    );
  }

  static void _showSnackBar(
    BuildContext context,
    String message, {
    required Color backgroundColor,
    required Color borderColor,
    required IconData icon,
    required Color textColor,
  }) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: textColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor),
        ),
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        elevation: 4,
      ),
    );
  }
}
