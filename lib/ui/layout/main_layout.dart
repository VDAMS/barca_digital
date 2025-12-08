import 'package:crew_management/providers/notification_provider.dart';
import 'package:crew_management/ui/delegates/global_search_delegate.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
import 'package:crew_management/ui/widgets/notification_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({
    required this.child,
    required this.selectedIndex,
    super.key,
  });
  final Widget child;
  final int selectedIndex;

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isSidebarCollapsed = false; // [NEW] Collapsed state

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          drawer: isMobile ? _buildDrawer() : null,
          appBar: isMobile
              ? AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.menu, color: AppTheme.neonBlue),
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  title: Text(
                    'Barca Digital',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  actions: const [
                    // Theme toggle removed
                    SizedBox(width: 16),
                  ],
                )
              : null,
          body: Stack(
            children: [
              // Background Gradient Mesh
              Positioned(
                top: -100,
                left: -100,
                child: Container(
                  width: 500,
                  height: 500,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.neonBlue.withValues(alpha: 0.15),
                        Colors.transparent,
                      ],
                      radius: 0.6,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -100,
                right: -100,
                child: Container(
                  width: 500,
                  height: 500,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.neonPurple.withValues(alpha: 0.15),
                        Colors.transparent,
                      ],
                      radius: 0.6,
                    ),
                  ),
                ),
              ),

              if (isMobile)
                widget.child
              else
                Row(
                  children: [
                    // Navegación Lateral (Desktop)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: _isSidebarCollapsed
                          ? 90
                          : 260, // [NEW] Width animation
                      curve: Curves.easeInOut,
                      child: GlassContainer(
                        width: double.infinity,
                        margin: const EdgeInsets.all(16),
                        padding: EdgeInsets.zero,
                        borderRadius: 24,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFF0F172A), // Slate 900
                            Color(0xFF1E3A8A), // Blue 900
                            Color(0xFF000000), // Black
                          ],
                          stops: [0.0, 0.5, 1.0],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: _SidebarContent(
                                selectedIndex: widget.selectedIndex,
                                onNavigate: _navigateTo,
                                isCollapsed:
                                    _isSidebarCollapsed, // [NEW] Pass state
                              ),
                            ),
                            // [NEW] Toggle Button
                            InkWell(
                              onTap: () => setState(
                                () =>
                                    _isSidebarCollapsed = !_isSidebarCollapsed,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.1),
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  _isSidebarCollapsed
                                      ? Icons.keyboard_double_arrow_right
                                      : Icons.keyboard_double_arrow_left,
                                  color: Colors.white54,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate().slideX(duration: 400.ms, curve: Curves.easeOut),

                    // Área de Contenido Principal
                    Expanded(
                      child: Column(
                        children: [
                          // Barra Superior (Desktop)
                          Container(
                            height: 80,
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const SizedBox.shrink(), // Title removed
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: () {
                                        showSearch(
                                          context: context,
                                          delegate: GlobalSearchDelegate(),
                                        );
                                      },
                                      child: GlassContainer(
                                        padding: const EdgeInsets.all(10),
                                        borderRadius: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surface
                                            .withValues(alpha: 0.5),
                                        child: Icon(
                                          Icons.search,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.6),
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    // Theme toggle removed as per user request
                                    const SizedBox(width: 16),
                                    InkWell(
                                      onTap: () {
                                        showDialog(
                                          context: context,
                                          barrierColor: Colors.transparent,
                                          builder: (context) => const Stack(
                                            children: [
                                              Positioned(
                                                top: 80,
                                                right: 80,
                                                child: NotificationPanel(),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                      child: GlassContainer(
                                        padding: const EdgeInsets.all(10),
                                        borderRadius: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surface
                                            .withValues(alpha: 0.5),
                                        child: Consumer<NotificationProvider>(
                                          builder: (context, provider, _) =>
                                              Stack(
                                            children: [
                                              Icon(
                                                Icons.notifications_outlined,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface
                                                    .withValues(
                                                      alpha: 0.6,
                                                    ),
                                                size: 20,
                                              ),
                                              if (provider.hasUnread)
                                                Positioned(
                                                  right: 0,
                                                  top: 0,
                                                  child: Container(
                                                    width: 8,
                                                    height: 8,
                                                    decoration:
                                                        const BoxDecoration(
                                                      color: AppTheme.errorRed,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppTheme.neonBlue,
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppTheme.neonBlue
                                                .withValues(alpha: 0.3),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: CircleAvatar(
                                        backgroundColor: Theme.of(context)
                                            .colorScheme
                                            .surface,
                                        child: Text(
                                          'AD',
                                          style: GoogleFonts.outfit(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(
                                right: 16,
                                bottom: 16,
                              ),
                              child: widget.child,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF0F172A), // Match sidebar dark theme
      child: _SidebarContent(
        selectedIndex: widget.selectedIndex,
        onNavigate: (index) {
          Navigator.pop(context); // Close drawer
          _navigateTo(index);
        },
      ),
    );
  }

  void _navigateTo(int index) {
    if (index == widget.selectedIndex) return;

    if (index == 0) {
      Navigator.pushReplacementNamed(context, '/');
    } else if (index == 1) {
      Navigator.pushReplacementNamed(context, '/planning');
    } else if (index == 2) {
      Navigator.pushReplacementNamed(context, '/crews');
    } else if (index == 3) {
      Navigator.pushReplacementNamed(context, '/workers');
    } else if (index == 4) {
      Navigator.pushReplacementNamed(context, '/milestones');
    } else if (index == 5) {
    } else if (index == 5) {
      Navigator.pushReplacementNamed(context, '/plant-detail');
    } else if (index == 6) {
      Navigator.pushReplacementNamed(context, '/replacements');
    }
  }
}

class _SidebarContent extends StatefulWidget {
  // [NEW]

  const _SidebarContent({
    required this.selectedIndex,
    required this.onNavigate,
    this.isCollapsed = false,
  });
  final int selectedIndex;
  final Function(int) onNavigate;
  final bool isCollapsed;

  @override
  State<_SidebarContent> createState() => _SidebarContentState();
}

class _SidebarContentState extends State<_SidebarContent> {
  bool _isPlanningExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 32),
        // Área del Logo
        // Área del Logo
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCollapsed ? 12.0 : 24.0,
          ),
          child: Row(
            mainAxisAlignment: widget.isCollapsed
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.neonBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.neonBlue.withValues(alpha: 0.3),
                  ),
                ),
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.bolt,
                    color: AppTheme.neonBlue,
                    size: 24,
                  ),
                ),
              ),
              if (!widget.isCollapsed) ...[
                const SizedBox(width: 12),
                Text(
                  'Barca Digital',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 48),
        // Elementos de Navegación
        // Elementos de Navegación
        _NavItem(
          icon: Icons.dashboard_rounded,
          label: 'Panel',
          isSelected: widget.selectedIndex == 0,
          onTap: () => widget.onNavigate(0),
          isCollapsed: widget.isCollapsed,
        ),

        // Planificación Expandable
        // Planificación Expandable
        _ExpandableNavItem(
          icon: Icons.calendar_month_rounded,
          label: 'Planificación',
          isExpanded: _isPlanningExpanded,
          isSelected: widget.selectedIndex == 1 ||
              widget.selectedIndex == 2 ||
              widget.selectedIndex == 6,
          onTap: () =>
              setState(() => _isPlanningExpanded = !_isPlanningExpanded),
          isCollapsed: widget.isCollapsed,
          children: [
            _SubNavItem(
              label: 'Vista Mensual',
              icon: Icons.calendar_view_month,
              isSelected: widget.selectedIndex == 1,
              onTap: () => widget.onNavigate(1),
              isCollapsed: widget.isCollapsed,
            ),
            _SubNavItem(
              label: 'Cuadrillas',
              icon: Icons.groups,
              isSelected: widget.selectedIndex == 2,
              onTap: () => widget.onNavigate(2),
              isCollapsed: widget.isCollapsed,
            ),
            _SubNavItem(
              label: 'Reemplazos',
              icon: Icons.swap_horiz,
              isSelected: widget.selectedIndex == 6,
              onTap: () => widget.onNavigate(6),
              isCollapsed: widget.isCollapsed,
            ),
          ],
        ),

        _NavItem(
          icon: Icons.engineering_rounded,
          label: 'Trabajadores',
          isSelected: widget.selectedIndex == 3,
          onTap: () => widget.onNavigate(3),
          isCollapsed: widget.isCollapsed,
        ),
        _NavItem(
          icon: Icons.timeline,
          label: 'Hitos',
          isSelected: widget.selectedIndex == 4,
          onTap: () => widget.onNavigate(4),
          isCollapsed: widget.isCollapsed,
        ),
        _NavItem(
          icon: Icons.factory,
          label: 'Plantas',
          isSelected: widget.selectedIndex == 5,
          onTap: () => widget.onNavigate(5),
          isCollapsed: widget.isCollapsed,
        ),
        const Spacer(),
        _NavItem(
          icon: Icons.logout_rounded,
          label: 'Cerrar Sesión',
          isSelected: false,
          onTap: () async {
            await SupabaseService().signOut();
            // El StreamBuilder en main.dart manejará la redirección
          },
          isCollapsed: widget.isCollapsed,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.isCollapsed = false,
  });
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isCollapsed;

  @override
  Widget build(BuildContext context) {
    if (isCollapsed) {
      return InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.neonBlue.withValues(alpha: 0.15)
                : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: isSelected ? AppTheme.neonBlue : Colors.white70,
          ),
        ),
      );
    }
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? AppTheme.neonBlue.withValues(alpha: 0.15)
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? AppTheme.neonBlue.withValues(alpha: 0.3)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppTheme.neonBlue
                  : Colors.white.withValues(alpha: 0.7),
              size: 22,
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.6),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 15,
              ),
            ),
            if (isSelected) ...[
              const Spacer(),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppTheme.neonBlue,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppTheme.neonBlue, blurRadius: 4),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExpandableNavItem extends StatelessWidget {
  const _ExpandableNavItem({
    required this.icon,
    required this.label,
    required this.isExpanded,
    required this.isSelected,
    required this.onTap,
    required this.children,
    this.isCollapsed = false,
  });
  final IconData icon;
  final String label;
  final bool isExpanded;
  final bool isSelected;
  final VoidCallback onTap;
  final List<Widget> children;
  final bool isCollapsed;

  @override
  Widget build(BuildContext context) {
    if (isCollapsed) {
      return InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.neonBlue.withValues(alpha: 0.15)
                : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: isSelected ? AppTheme.neonBlue : Colors.white70,
          ),
        ),
      );
    }

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: isSelected && !isExpanded
                  ? AppTheme.neonBlue.withValues(alpha: 0.15)
                  : Colors.transparent,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? AppTheme.neonBlue
                      : Colors.white.withValues(alpha: 0.7),
                  size: 22,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.outfit(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.6),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 15,
                    ),
                  ),
                ),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.white54,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) ...children,
      ],
    );
  }
}

class _SubNavItem extends StatelessWidget {
  const _SubNavItem({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.isCollapsed = false,
  });
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isCollapsed;

  @override
  Widget build(BuildContext context) {
    if (isCollapsed) return const SizedBox.shrink(); // Hide subs when collapsed

    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 32, right: 16, top: 2, bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? AppTheme.neonGreen.withValues(alpha: 0.1)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? AppTheme.neonGreen : Colors.white38,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: isSelected ? AppTheme.neonGreen : Colors.white54,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
