import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Avatar con gradiente según rol
/// Usado en todo el módulo de cuadrillas
class RoleAvatar extends StatelessWidget {
  const RoleAvatar({
    required this.initials,
    required this.role,
    super.key,
    this.size = 40,
    this.showBorder = false,
  });
  final String initials;
  final String role;
  final double size;
  final bool showBorder;

  LinearGradient _getGradient() {
    switch (role.toLowerCase()) {
      case 'supervisor':
        // Yellow to Orange gradient
        return const LinearGradient(
          colors: [Color(0xFFEAB308), Color(0xFFF97316)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'chofer':
      case 'conductor':
        // Teal gradient
        return const LinearGradient(
          colors: [Color(0xFF14B8A6), Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'operario':
        // Blue gradient
        return const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1E40AF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'ayudante':
        // Gray gradient
        return const LinearGradient(
          colors: [Color(0xFF9CA3AF), Color(0xFF6B7280)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default:
        // Default blue
        return const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1E40AF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: _getGradient(),
        shape: BoxShape.circle,
        border: showBorder ? Border.all(color: Colors.white, width: 2) : null,
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.outfit(
            fontSize: size * 0.4,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
