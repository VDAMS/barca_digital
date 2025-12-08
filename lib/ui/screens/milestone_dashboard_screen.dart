import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class MilestoneDashboardScreen extends StatefulWidget {
  const MilestoneDashboardScreen({super.key});

  @override
  State<MilestoneDashboardScreen> createState() =>
      _MilestoneDashboardScreenState();
}

class _MilestoneDashboardScreenState extends State<MilestoneDashboardScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _plants = [];
  final Map<String, List<Map<String, dynamic>>> _milestonesByPlant = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final plants = await SupabaseService().getPlants();

      // Cargar hitos para cada planta
      for (final plant in plants) {
        final milestones = await SupabaseService()
            .getPlantMilestones(plant['id_planta'].toString());
        _milestonesByPlant[plant['id_planta'].toString()] = milestones;
      }

      if (mounted) {
        setState(() {
          _plants = plants;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error cargando dashboard de hitos: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      selectedIndex: 4, // Índice para Hitos
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.neonBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.timeline,
                    color: AppTheme.neonBlue,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Avance de Hitos - Operaciones',
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'Monitoreo en tiempo real por planta',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Grid de Plantas
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppTheme.neonBlue),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 500,
                        childAspectRatio: 1.4,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: _plants.length,
                      itemBuilder: (context, index) {
                        final plant = _plants[index];
                        final milestones =
                            _milestonesByPlant[plant['id_planta'].toString()] ??
                                [];
                        return _PlantMilestoneCard(
                          plant: plant,
                          milestones: milestones,
                        );
                      },
                    ).animate().fadeIn(duration: 500.ms),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlantMilestoneCard extends StatelessWidget {
  const _PlantMilestoneCard({required this.plant, required this.milestones});
  final Map<String, dynamic> plant;
  final List<Map<String, dynamic>> milestones;

  @override
  Widget build(BuildContext context) {
    // Calcular progreso
    final completed = milestones.where((m) => m['estado'] == 2).length;
    final total = milestones.length;
    final progress = total > 0 ? completed / total : 0.0;

    // Detectar alertas
    final hasCriticalDelay =
        milestones.any((m) => m['es_critico'] == true && m['estado'] == 3);

    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plant['nombre_planta'],
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      plant['tb_locacion'] != null
                          ? plant['tb_locacion']['direccion']
                          : 'Ubicación desconocida',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
// ... (skip lines)
                  ],
                ),
              ),
              if (hasCriticalDelay)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.errorRed.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.errorRed),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.errorRed,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'CRÍTICO',
                        style: GoogleFonts.outfit(
                          color: AppTheme.errorRed,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.neonGreen.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.neonGreen),
                  ),
                  child: Text(
                    '${(progress * 100).toInt()}%',
                    style: GoogleFonts.outfit(
                      color: AppTheme.neonGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Timeline
          Expanded(
            child: ListView.builder(
              itemCount: milestones.length,
              itemBuilder: (context, index) {
                final milestone = milestones[index];
                return _MilestoneItem(
                  milestone: milestone,
                  isLast: index == milestones.length - 1,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneItem extends StatelessWidget {
  const _MilestoneItem({required this.milestone, required this.isLast});
  final Map<String, dynamic> milestone;
  final bool isLast;

  Color _getStatusColor(int status) {
    switch (status) {
      case 2:
        return AppTheme.neonGreen; // Completado
      case 1:
        return AppTheme.neonBlue; // En Progreso
      case 3:
        return AppTheme.errorRed; // Atrasado
      default:
        return AppTheme.textGrey; // Pendiente
    }
  }

  IconData _getStatusIcon(int status) {
    switch (status) {
      case 2:
        return Icons.check_circle;
      case 1:
        return Icons.sync;
      case 3:
        return Icons.error_outline;
      default:
        return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = milestone['estado'] as int;
    final color = _getStatusColor(status);
    final isCritical = milestone['es_critico'] == true;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Línea y Punto
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: status == 1
                      ? color.withValues(alpha: 0.2)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: Center(
                  child: Icon(_getStatusIcon(status), size: 12, color: color),
                ),
              ).animate(target: status == 1 ? 1 : 0).scale(
                    duration: 1.seconds,
                    curve: Curves.easeInOut,
                    begin: const Offset(1, 1),
                    end: const Offset(1.2, 1.2),
                  ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: AppTheme.textGrey.withValues(alpha: 0.2),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),

          // Contenido
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          milestone['nombre'],
                          style: GoogleFonts.outfit(
                            color:
                                status == 0 ? AppTheme.textGrey : Colors.white,
                            fontWeight: status == 1
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (isCritical)
                        const Icon(
                          Icons.star,
                          color: AppTheme.accentOrange,
                          size: 12,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('HH:mm')
                        .format(DateTime.parse(milestone['fecha_estimada'])),
                    style: GoogleFonts.outfit(
                      color: AppTheme.textGrey,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
