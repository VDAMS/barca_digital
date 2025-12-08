import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _runController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  Future<void> _login() async {
    final run = _runController.text.trim();
    final password = _passwordController.text.trim();

    if (run.isEmpty || password.isEmpty) {
      AppFeedback.showError(context, 'Por favor ingrese RUN y contraseña');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Intentar login directo primero (asumiendo que es correo)
      String emailToUse = run;
      if (!run.contains('@')) {
        // Fallback para RUN antiguo si es necesario
        emailToUse = '$run@barca.cl';
      }

      await SupabaseService().signIn(emailToUse, password);
    } on AuthException catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Credenciales inválidas: ${e.message}');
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
      body: LayoutBuilder(
        builder: (context, constraints) {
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
        // Background Layer (Full Screen)
        Positioned.fill(
          child: Container(
            color: const Color(0xFF0F172A), // Dark corporate blue
            child: CustomPaint(
              painter: GridPainter(color: Colors.white.withValues(alpha: 0.05)),
            ),
          ),
        ),

        // Copyright (Bottom Center)
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Center(
            child: Text(
              '© 2025 Barca Digital, Cabrero, Chile',
              style: GoogleFonts.outfit(color: Colors.white24),
            ),
          ),
        ),

        // Centered Login Card
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: _buildLoginForm(context, isDark, isDesktop: true),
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
            // Mobile Branding
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.neonBlue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.business_center_rounded,
                      size: 48, color: AppTheme.neonBlue),
                ).animate().scale(duration: 500.ms, curve: Curves.easeOut),
                const SizedBox(height: 24),
                Text(
                  'BARCA DIGITAL',
                  style: GoogleFonts.outfit(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    letterSpacing: -0.5,
                  ),
                ).animate().fadeIn().moveY(begin: 10),
                const SizedBox(height: 8),
                Text(
                  'Plataforma de Gestión Operativa',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ).animate().fadeIn(delay: 200.ms),
              ],
            ),
            const SizedBox(height: 48),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: _buildLoginForm(context, isDark, isDesktop: false),
            ),
            const SizedBox(height: 32),
            Text(
              'v1.0.0 Stable',
              style: GoogleFonts.outfit(
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                  fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginForm(BuildContext context, bool isDark,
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
            isDesktop ? 'Portal de Acceso' : 'Bienvenido',
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Ingrese sus credenciales para continuar',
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
            onSubmitted: (_) => _passwordController.text.isNotEmpty
                ? _login()
                : FocusScope.of(context).nextFocus(),
          ),
          const SizedBox(height: 24),
          _buildInputLabel('Contraseña', textColor),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _passwordController,
            hint: '••••••••',
            icon: Icons.lock_outline_rounded,
            isPassword: true,
            isDark: isDark,
            onSubmitted: (_) => _login(),
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _login,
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
                      'Iniciar Sesión',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: () {
              Navigator.pushNamed(context, '/forgot-password');
            },
            child: Text(
              '¿Olvidaste tu contraseña?',
              style: GoogleFonts.outfit(
                color: subtextColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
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
    bool isPassword = false,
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
        obscureText: isPassword && !_isPasswordVisible,
        style: GoogleFonts.outfit(
          color: TextColor,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              GoogleFonts.outfit(color: IconColor.withValues(alpha: 0.5)),
          prefixIcon: Icon(icon, color: IconColor),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: IconColor,
                  ),
                  onPressed: () =>
                      setState(() => _isPasswordVisible = !_isPasswordVisible),
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}

// Simple Grid Painter for Background
class GridPainter extends CustomPainter {
  final Color color;
  GridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    const step = 40.0;

    for (double i = 0; i < size.width; i += step) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }

    for (double i = 0; i < size.height; i += step) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
