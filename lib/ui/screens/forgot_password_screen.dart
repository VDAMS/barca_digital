import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';
import 'package:crew_management/ui/screens/login_screen.dart'; // Import for GridPainter

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _runController = TextEditingController();
  bool _isLoading = false;

  Future<void> _sendRecoveryEmail() async {
    final run = _runController.text.trim();

    if (run.isEmpty) {
      AppFeedback.showError(context, 'Por favor ingrese su correo electrónico');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Intentar envío directo a correo
      String emailToUse = run;
      if (!run.contains('@')) {
        // Fallback para RUN antiguo
        emailToUse = '$run@barca.cl';
      }

      await SupabaseService().sendPasswordResetEmail(emailToUse);

      if (mounted) {
        AppFeedback.showSuccess(context,
            'Se ha enviado un enlace de recuperación a su correo asociado.');
        Navigator.pop(context); // Return to login
      }
    } on AuthException catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error: ${e.message}');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error de conexión: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded,
              color: isDark ? Colors.white : const Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Reusing similar layout logic but simpler since it's just one form
          if (constraints.maxWidth > 800) {
            return _buildDesktopLayout(context, isDark);
          } else {
            return _buildMobileLayout(context, isDark);
          }
        },
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context, bool isDark) {
    return Stack(
      children: [
        // Background Layer
        Positioned.fill(
          child: Container(
            color: const Color(0xFF0F172A),
            child: CustomPaint(
              painter: GridPainter(color: Colors.white.withValues(alpha: 0.05)),
            ),
          ),
        ),

        // Centered Card
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: _buildRecoveryForm(context, isDark, isDesktop: true),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context, bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Icon Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.neonBlue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_reset_rounded,
                  size: 48, color: AppTheme.neonBlue),
            ).animate().scale(duration: 500.ms, curve: Curves.easeOut),
            const SizedBox(height: 32),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: _buildRecoveryForm(context, isDark, isDesktop: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecoveryForm(BuildContext context, bool isDark,
      {required bool isDesktop}) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
        border: isDark
            ? Border.all(color: Colors.white.withValues(alpha: 0.05))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Recuperar Contraseña',
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Ingrese su correo para recibir un enlace de recuperación',
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: subtextColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          _buildInputLabel('Correo Electrónico', textColor),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _runController,
            hint: 'nombre@empresa.cl',
            icon: Icons.email_outlined,
            isDark: isDark,
            onSubmitted: (_) => _sendRecoveryEmail(),
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _sendRecoveryEmail,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neonBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      'ENVIAR LINK',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms).moveY(begin: 20);
  }

  Widget _buildInputLabel(String label, Color color) {
    return Text(
      label,
      style: GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool isDark,
    Function(String)? onSubmitted,
  }) {
    final fillColor =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final IconColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final TextColor = isDark ? Colors.white : const Color(0xFF0F172A);

    return Container(
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.transparent),
      ),
      child: TextField(
        controller: controller,
        onSubmitted: onSubmitted,
        style: GoogleFonts.outfit(
          color: TextColor,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              GoogleFonts.outfit(color: IconColor.withValues(alpha: 0.5)),
          prefixIcon: Icon(icon, color: IconColor),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}
