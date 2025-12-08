import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CrewEditDialog extends StatefulWidget {
  // Optional: Pass workers directly

  const CrewEditDialog({
    required this.crewId,
    required this.turnId,
    required this.crewName,
    super.key,
    this.serviceTypeId = 1, // Default to 1 (Transporte) if unknown
    this.currentWorkers, // Optional workers list
  });
  final String crewId;
  final int turnId; // New: Turn ID for editing tb_turno_trabajador
  final String crewName;
  final int serviceTypeId;
  final List<Map<String, dynamic>>? currentWorkers;

  @override
  State<CrewEditDialog> createState() => _CrewEditDialogState();
}

class _CrewEditDialogState extends State<CrewEditDialog> {
  final SupabaseService _supabaseService = SupabaseService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _currentWorkers = [];
  Map<String, int> _requiredStructure = {};

  // Fallback structure
  final Map<String, int> _fallbackStructure = {
    'Supervisor': 1,
    'Conductor': 1,
    'Operario': 3,
    'Ayudante': 1,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Load Configuration
      final configData = await _supabaseService.getAllCrewCompositions();
      final structure = <String, int>{};

      for (final rule in configData) {
        if (rule['id_tipo_servicio'] == widget.serviceTypeId) {
          final roleName =
              (rule['tb_cargo']?['nombre_cargo'] as String?) ?? 'Unknown';
          final minCount = (rule['minimo'] as int?) ?? 0;
          structure[roleName] = minCount;
        }
      }

      _requiredStructure =
          structure.isNotEmpty ? structure : _fallbackStructure;

      // 2. Load Current Workers (from Turn)
      await _refreshWorkers();
    } catch (e) {
      debugPrint('Error loading crew data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshWorkers() async {
    // Use passed workers if available, otherwise fetch from database
    if (widget.currentWorkers != null) {
      setState(() {
        _currentWorkers = _transformWorkers(widget.currentWorkers!);
      });
      return;
    }

    // Fallback: Use getTurnMembers
    final workers = await _supabaseService.getTurnMembers(widget.turnId);
    if (mounted) {
      setState(() {
        _currentWorkers = workers;
      });
    }
  }

  // Transform workers from crew format to expected format
  List<Map<String, dynamic>> _transformWorkers(
    List<Map<String, dynamic>> workers,
  ) {
    return workers.map((w) {
      // crew format: {id, name, role, commune}
      // dialog format: same as getTurnMembers
      return {
        'run_trabajador': w['id'],
        'nombres_trabajador': w['name']?.split(' ').first ?? '',
        'apellidos_trabajador': w['name']?.split(' ').skip(1).join(' ') ?? '',
        'tb_cargo': {'nombre_cargo': w['role']},
        'tb_comunas': {'nombre_comuna': w['commune']},
        'id': w['id'], // Also keep id for compatibility
        'name': w['name'],
        'role': w['role'],
        'commune': w['commune'],
      };
    }).toList();
  }

  Future<void> _removeWorker(String workerId) async {
    try {
      // Remove from Turn AND Crew to keep sync (optional but good for consistency)
      await _supabaseService.removeWorkerFromTurn(widget.turnId, workerId);
      // Also try to remove from crew if possible, but turn is priority
      try {
        await _supabaseService.removeWorkerFromCrew(widget.crewId, workerId);
      } catch (_) {}

      await _refreshWorkers();
      if (mounted) AppFeedback.showSuccess(context, 'Trabajador removido');
    } catch (e) {
      if (mounted) AppFeedback.showError(context, 'Error al remover: $e');
    }
  }

  Future<void> _assignReplacement(String role) async {
    try {
      final allWorkers = await _supabaseService.getWorkers();

      // Filter candidates by role and exclude those already in the crew
      final currentIds = _currentWorkers.map((w) => w['id'].toString()).toSet();

      final candidates = <Map<String, dynamic>>[];

      // Determine the date of the crew/turn for validation
      // Assuming today for now, but ideally pass the date to the dialog
      // If turnId is available, we could fetch turn date, but let's assume "Assignment for NOW/Future"
      // Wait, 'CrewEditDialog' is used in context of a crew which has a specific date.
      // But we don't have the date passed in constructor easily except implicitly via crew logic.
      // Let's assume we need to fetch the turn date or use Today if real-time.
      // Better: Fetch turn date from turnId first to be precise.

      Map<String, dynamic>? turnData;
      try {
        turnData = await _supabaseService.client
            .from('tb_turnos')
            .select('fecha_inicio')
            .eq('id_turno', widget.turnId)
            .single();
      } catch (_) {}

      final targetDate = turnData != null
          ? DateTime.parse(turnData['fecha_inicio'] as String)
          : DateTime.now();

      // Filter loop with async validation
      for (final w in allWorkers) {
        final wRole = (w['tb_cargo']?['nombre_cargo'] as String?) ?? '';
        final wId = w['run_trabajador'].toString();

        if (wRole.toLowerCase() == role.toLowerCase() &&
            !currentIds.contains(wId)) {
          // HU001, HU002, HU011 Validation
          final eligibility =
              await _supabaseService.validateWorkerEligibility(wId, targetDate);
          if (eligibility['isEligible'] == true) {
            candidates.add(w);
          }
        }
      }

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Asignar $role',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: AppTheme.textWhite,
            ),
          ),
          content: SizedBox(
            width: 400,
            height: 400,
            child: candidates.isEmpty
                ? Center(
                    child: Text(
                      'No hay trabajadores disponibles.',
                      style: GoogleFonts.outfit(color: AppTheme.textGrey),
                    ),
                  )
                : ListView.separated(
                    itemCount: candidates.length,
                    separatorBuilder: (c, i) => Divider(
                      height: 1,
                      color: AppTheme.textGrey.withValues(alpha: 0.1),
                    ),
                    itemBuilder: (context, index) {
                      final worker = candidates[index];
                      final name =
                          '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}';
                      final rut = worker['run_trabajador'].toString();
                      final commune =
                          (worker['tb_comunas']?['nombre_comuna'] as String?) ??
                              'Sin Comuna';
                      final status = (worker['tb_estado_trabajador']
                              ?['nombre_estado'] as String?) ??
                          'Activo';

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  _getColorForRole(role).withValues(alpha: 0.2),
                              child: Icon(
                                _getAvatarForRole(role),
                                size: 20,
                                color: _getColorForRole(role),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textWhite,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.badge_outlined,
                                        size: 12,
                                        color: AppTheme.textGrey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        rut,
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          color: AppTheme.textGrey,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 12,
                                        color: AppTheme.textGrey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        commune,
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          color: AppTheme.textGrey,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.neonGreen
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      status,
                                      style: GoogleFonts.outfit(
                                        fontSize: 10,
                                        color: AppTheme.neonGreen,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                                color: AppTheme.neonBlue,
                              ),
                              onPressed: () async {
                                Navigator.pop(context);
                                // Add to Turn AND Crew
                                await _supabaseService.addWorkerToTurn(
                                  widget.turnId,
                                  worker['run_trabajador'].toString(),
                                );
                                try {
                                  await _supabaseService.addWorkerToCrew(
                                    widget.crewId,
                                    worker['run_trabajador'].toString(),
                                  );
                                } catch (_) {}

                                await _refreshWorkers();
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancelar',
                style: GoogleFonts.outfit(color: AppTheme.textGrey),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      AppFeedback.showError(context, 'Error buscando candidatos: $e');
    }
  }

  Future<void> _notifyWorker(String workerId, String workerName) async {
    try {
      AppFeedback.showLoading(context);
      await _supabaseService.notifyWorker(
        workerId,
        'Has sido asignado a la cuadrilla ${widget.crewName}.',
      );
      if (mounted) {
        Navigator.pop(context); // Close loading
        AppFeedback.showSuccess(context, 'Notificación enviada a $workerName');
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        AppFeedback.showError(context, 'Error enviando notificación: $e');
      }
    }
  }

  IconData _getAvatarForRole(String role) {
    switch (role.toLowerCase()) {
      case 'conductor':
        return Icons.directions_bus_filled_rounded;
      case 'supervisor':
        return Icons.assignment_ind_rounded;
      case 'operario':
        return Icons.engineering_rounded;
      case 'ayudante':
        return Icons.handyman_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  Color _getColorForRole(String role) {
    switch (role.toLowerCase()) {
      case 'supervisor':
        return AppTheme.neonPurple;
      case 'conductor':
        return AppTheme.neonBlue;
      case 'operario':
        return AppTheme.neonOrange;
      case 'ayudante':
        return AppTheme.neonGreen;
      default:
        return AppTheme.textGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Group current workers by role
    final currentWorkersByRole = <String, List<Map<String, dynamic>>>{};
    for (final w in _currentWorkers) {
      final role = w['role'].toString();
      if (!currentWorkersByRole.containsKey(role)) {
        currentWorkersByRole[role] = [];
      }
      currentWorkersByRole[role]!.add(w);
    }

    return AlertDialog(
      backgroundColor: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.neonBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.edit_rounded, color: AppTheme.neonBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Editar Cuadrilla',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textWhite,
                  ),
                ),
                Text(
                  widget.crewName,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: AppTheme.textGrey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: AppTheme.textGrey),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      content: _isLoading
          ? const SizedBox(
              height: 300,
              width: 500,
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.neonBlue),
              ),
            )
          : SizedBox(
              width: 500,
              height: 500,
              child: ListView(
                children: _requiredStructure.entries.map((entry) {
                  final role = entry.key;
                  final requiredCount = entry.value;
                  final currentWorkers = currentWorkersByRole[role] ?? [];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          role,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textWhite,
                          ),
                        ),
                      ),
                      // Current Workers
                      ...currentWorkers.map(
                        (worker) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Theme.of(context)
                                  .dividerColor
                                  .withValues(alpha: 0.1),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: _getColorForRole(role)
                                    .withValues(alpha: 0.2),
                                child: Icon(
                                  _getAvatarForRole(role),
                                  size: 16,
                                  color: _getColorForRole(role),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      worker['name'],
                                      style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.textWhite,
                                      ),
                                    ),
                                    Text(
                                      worker['commune'] ?? '',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: AppTheme.textGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (c) => AlertDialog(
                                      backgroundColor: AppTheme.surfaceDark,
                                      title: Text(
                                        '¿Cambiar trabajador?',
                                        style: GoogleFonts.outfit(
                                          color: AppTheme.textWhite,
                                        ),
                                      ),
                                      content: Text(
                                        'Se removerá a ${worker['name']} y podrás seleccionar uno nuevo.',
                                        style: GoogleFonts.outfit(
                                          color: AppTheme.textGrey,
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, false),
                                          child: const Text('Cancelar'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, true),
                                          child: const Text(
                                            'Cambiar',
                                            style: TextStyle(
                                              color: AppTheme.neonBlue,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirm ?? false) {
                                    await _removeWorker(
                                      worker['id'].toString(),
                                    );
                                    await _assignReplacement(role);
                                  }
                                },
                                icon: const Icon(
                                  Icons.cached_rounded,
                                  size: 16,
                                  color: AppTheme.neonBlue,
                                ),
                                label: Text(
                                  'Cambiar',
                                  style: GoogleFonts.outfit(
                                    color: AppTheme.neonBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Vacancies
                      if (currentWorkers.length < requiredCount)
                        ...List.generate(
                          requiredCount - currentWorkers.length,
                          (index) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.errorRed.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.errorRed.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.person_outline_rounded,
                                  color: AppTheme.errorRed,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Vacante Disponible',
                                    style: GoogleFonts.outfit(
                                      color: AppTheme.errorRed,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => _assignReplacement(role),
                                  icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                    size: 16,
                                    color: AppTheme.errorRed,
                                  ),
                                  label: Text(
                                    'Asignar',
                                    style: GoogleFonts.outfit(
                                      color: AppTheme.errorRed,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Divider(color: AppTheme.textGrey.withValues(alpha: 0.1)),
                    ],
                  );
                }).toList(),
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Listo',
            style: GoogleFonts.outfit(
              color: AppTheme.neonBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
