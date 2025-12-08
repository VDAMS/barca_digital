import 'package:crew_management/services/pdf_service.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class CrewManagementScreen extends StatefulWidget {
  const CrewManagementScreen({super.key});

  @override
  State<CrewManagementScreen> createState() => _CrewManagementScreenState();
}

class _CrewManagementScreenState extends State<CrewManagementScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<Map<String, dynamic>> _crews = [];

  // Mapa<IdTipoServicio, Mapa<NombreCargo, CantidadRequerida>>
  Map<int, Map<String, int>> _configurations = {};

  bool _isLoading = true;

  // Estructura por Defecto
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
      // 1. Cargar Configuraciones
      final configData = await _supabaseService.getAllCrewCompositions();
      _processConfigurations(configData);

      // 2. Cargar Asignaciones
      final rawData = await _supabaseService.getAssignments();
      await _processData(rawData);
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error cargando cuadrillas: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _processConfigurations(List<Map<String, dynamic>> configData) {
    final newConfigs = <int, Map<String, int>>{};

    for (final rule in configData) {
      final serviceTypeId = rule['id_tipo_servicio'] as int;
      final roleName =
          rule['tb_cargo']?['nombre_cargo'] as String? ?? 'Unknown';
      final minCount = rule['minimo'] as int? ?? 0;

      if (!newConfigs.containsKey(serviceTypeId)) {
        newConfigs[serviceTypeId] = {};
      }

      // Usamos 'minimo' como la cantidad requerida para vacantes
      newConfigs[serviceTypeId]![roleName] = minCount;
    }

    setState(() {
      _configurations = newConfigs;
    });
  }

  Future<void> _processData(List<Map<String, dynamic>> rawData) async {
    final grouped = <String, Map<String, dynamic>>{};

    for (final item in rawData) {
      final crewId = item['id_cuadrilla'].toString();
      final serviceTypeId =
          item['id_tipo_servicio'] as int? ?? 1; // Por defecto 1 si falta

      if (!grouped.containsKey(crewId)) {
        grouped[crewId] = {
          'id': crewId,
          'serviceTypeId': serviceTypeId,
          'name': item['tb_cuadrillas']?['nombre_cuadrilla'] ??
              'Cuadrilla #$crewId',
          'plant': item['tb_planta']?['nombre_planta'] ?? 'Planta Desconocida',
          'plantId': item['tb_planta']?['id_planta'] ?? 0,
          'date': item['fecha_ejecucion'],
          'isSpot':
              item['tb_cuadrillas']?['es_spot'] ?? false, // Extract SPOT flag
          'workers': <Map<String, dynamic>>[],
        };

        // Acceder a trabajadores vía tb_cuadrillas
        final crewData = item['tb_cuadrillas'];
        if (crewData != null && crewData['tb_trabajadores'] != null) {
          final workersList = crewData['tb_trabajadores'] as List;
          for (final worker in workersList) {
            final role =
                (worker['tb_cargo']?['nombre_cargo'] as String?) ?? 'Sin Cargo';

            grouped[crewId]!['workers'].add({
              'id': worker['run_trabajador'].toString(),
              'name':
                  '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}',
              'role': role,
              'commune': (worker['tb_comunas']?['nombre_comuna'] as String?) ??
                  'Desconocida',
              'avatar': _getAvatarForRole(role),
              'vehicle': null, // Marcador de posición
            });

            // Si es conductor, obtener vehículo
            if (role.toLowerCase() == 'conductor') {
              final vehicleData = await _supabaseService
                  .getVehicleForWorker(worker['run_trabajador'].toString());
              if (vehicleData != null && vehicleData['tb_vehiculos'] != null) {
                grouped[crewId]!['workers'].last['vehicle'] =
                    vehicleData['tb_vehiculos'];
              }
            }
          }
        }
      }
    }

    setState(() {
      _crews = grouped.values.toList();
    });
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

  Future<void> _removeWorker(String crewId, String workerId) async {
    try {
      await _supabaseService.removeWorkerFromCrew(crewId, workerId);
      _loadData(); // Recargar para actualizar UI
      if (mounted) {
        AppFeedback.showSuccess(context, 'Trabajador removido exitosamente');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error al remover trabajador: $e');
      }
    }
  }

  Future<void> _assignReplacement(String crewId, String role) async {
    try {
      final allWorkers = await _supabaseService.getWorkers();
      final candidates = allWorkers.where((w) {
        final wRole = w['tb_cargo']?['nombre_cargo'] ?? '';
        return wRole.toString().toLowerCase() == role.toLowerCase();
      }).toList();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Asignar Reemplazo: $role',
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
                      'No hay trabajadores disponibles para este rol.',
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
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor:
                              _getColorForRole(role).withValues(alpha: 0.2),
                          child: Icon(
                            _getAvatarForRole(role),
                            size: 20,
                            color: _getColorForRole(role),
                          ),
                        ),
                        title: Text(
                          name,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textWhite,
                          ),
                        ),
                        subtitle: Text(
                          (worker['tb_comunas']?['nombre_comuna'] as String?) ??
                              '',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: AppTheme.textGrey,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: AppTheme.neonBlue,
                        ),
                        onTap: () async {
                          Navigator.pop(context); // Cerrar diálogo
                          final messenger = ScaffoldMessenger.of(context);

                          await _supabaseService.addWorkerToCrew(
                            crewId,
                            worker['run_trabajador'].toString(),
                          );
                          _loadData(); // Recargar UI para obtener info del vehículo automáticamente

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('$name asignado exitosamente.'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppTheme.neonGreen,
                            ),
                          );
                        },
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

  @override
  Widget build(BuildContext context) {
    // Calcular Estadísticas de Resumen
    final totalCrews = _crews.length;
    var totalVacancies = 0;

    for (final crew in _crews) {
      final serviceTypeId = crew['serviceTypeId'] as int;
      final requiredStructure =
          _configurations[serviceTypeId] ?? _fallbackStructure;

      final workers = crew['workers'] as List<Map<String, dynamic>>;
      final currentCounts = <String, int>{};
      for (final w in workers) {
        final role = w['role'].toString();
        currentCounts[role] = (currentCounts[role] ?? 0) + 1;
      }

      requiredStructure.forEach((role, requiredCount) {
        final current = currentCounts[role] ?? 0;
        if (current < requiredCount) {
          totalVacancies += requiredCount - current;
        }
      });
    }

    return MainLayout(
      selectedIndex: 2,
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.neonBlue),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Text(
                    'Gestión de Cuadrillas',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Summary Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Cuadrillas Activas',
                          totalCrews.toString(),
                          Icons.groups_rounded,
                          AppTheme.neonBlue,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildSummaryCard(
                          'Vacantes Totales',
                          totalVacancies.toString(),
                          Icons.warning_amber_rounded,
                          AppTheme.errorRed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Crews List
                  if (_crews.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          children: [
                            Icon(
                              Icons.assignment_late_outlined,
                              size: 64,
                              color: AppTheme.textGrey.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No hay cuadrillas registradas',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                color: AppTheme.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._crews.map(_buildCrewCard),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 12,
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
    );
  }

  Future<void> _confirmDeleteCrew(String crewId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '¿Eliminar Cuadrilla?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'Esta acción no se puede deshacer. Se eliminarán todas las asignaciones asociadas.',
          style: GoogleFonts.outfit(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancelar',
              style: GoogleFonts.outfit(color: AppTheme.textGrey),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Eliminar',
              style: GoogleFonts.outfit(
                color: AppTheme.errorRed,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      setState(() => _isLoading = true);
      try {
        await _supabaseService.deleteCrew(crewId);
        await _loadData(); // Recargar lista
        if (mounted) {
          AppFeedback.showSuccess(context, 'Cuadrilla eliminada exitosamente');
        }
      } catch (e) {
        if (mounted) {
          AppFeedback.showError(context, 'Error al eliminar cuadrilla: $e');
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _exportTct(Map<String, dynamic> crew) async {
    // Need to reconstruct the full crew object structure expected by PdfService
    // CrewManagementScreen uses a simplified structure, so we might need to fetch full details or map it.
    // PdfService expects:
    // {
    //   'fecha_programada': String (ISO),
    //   'nombre_cuadrilla': String,
    //   'tb_planta': {'nombre_planta': String},
    //   'tb_cuadrilla_trabajador': [
    //      {'rol_en_cuadrilla': String, 'tb_trabajadores': {'nombres_trabajador': String, 'apellidos_trabajador': String, 'run_trabajador': String}}
    //   ]
    // }

    // Let's try to map the existing _crews data to this format first to avoid extra fetch.
    try {
      final mappedCrew = {
        'fecha_programada': crew['date'], // Assuming ISO string
        'nombre_cuadrilla': crew['name'],
        'tb_planta': {'nombre_planta': crew['plant']},
        'tb_cuadrilla_trabajador': (crew['workers'] as List)
            .map(
              (w) => {
                'rol_en_cuadrilla': w['role'],
                'tb_trabajadores': {
                  'nombres_trabajador': w['name']
                      .split(' ')
                      .first, // Rough split, but okay for display
                  'apellidos_trabajador':
                      w['name'].split(' ').skip(1).join(' '),
                  'run_trabajador': w['id'],
                },
              },
            )
            .toList(),
      };

      await PdfService.generateTctPdf(mappedCrew);
      if (mounted) {
        AppFeedback.showSuccess(context, 'PDF generado exitosamente');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error generando PDF: $e');
      }
    }
  }

  void _editCrew(Map<String, dynamic> crew) {
    _showQuickEditDialog(crew);
  }

  void _showQuickEditDialog(Map<String, dynamic> crew) {
    showDialog(
      context: context,
      builder: (context) {
        final serviceTypeId = crew['serviceTypeId'] as int;
        final requiredStructure =
            _configurations[serviceTypeId] ?? _fallbackStructure;
        final workers = crew['workers'] as List<Map<String, dynamic>>;
        final crewId = crew['id'];

        // Agrupar trabajadores actuales por rol
        final currentWorkersByRole = <String, List<Map<String, dynamic>>>{};
        for (final w in workers) {
          final role = w['role'].toString();
          if (!currentWorkersByRole.containsKey(role)) {
            currentWorkersByRole[role] = [];
          }
          currentWorkersByRole[role]!.add(w);
        }

        return AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
                      crew['name'] as String,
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
          content: SizedBox(
            width: 500,
            height: 500,
            child: ListView(
              children: requiredStructure.entries.map((entry) {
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
                    // Listar trabajadores actuales en este rol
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
                              backgroundColor:
                                  _getColorForRole(role).withValues(alpha: 0.2),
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
                                    worker['commune'],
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
                                // Cambiar = Remover + Asignar
                                // Primero confirmamos si quiere cambiar
                                final navigator = Navigator.of(context);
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
                                        onPressed: () => Navigator.pop(c, true),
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
                                  await _removeWorker(crewId, worker['id']);
                                  if (mounted) {
                                    navigator
                                        .pop(); // Cerrar diálogo principal para refrescar o reabrir
                                    // Idealmente deberíamos refrescar el diálogo, pero por simplicidad cerramos y el usuario puede reabrir o asignamos directamente.
                                    // Mejor: Asignar inmediatamente después de borrar.
                                    await _assignReplacement(crewId, role);
                                    // Nota: _assignReplacement cierra su propio diálogo, pero el diálogo de edición ya se cerró.
                                    // Podríamos reabrir el diálogo de edición al final, pero es complejo manejar el estado.
                                    // Dejemos que el usuario vea el resultado en la lista o reabra si necesita más cambios.
                                  }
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

                    // Listar vacantes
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
                                onPressed: () {
                                  Navigator.pop(
                                    context,
                                  ); // Cerrar diálogo de edición para mostrar el de asignación
                                  _assignReplacement(crewId, role);
                                },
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
      },
    );
  }

  Widget _buildCrewCard(Map<String, dynamic> crew) {
    final workers = crew['workers'] as List<Map<String, dynamic>>;
    final date = DateTime.tryParse(crew['date'] ?? '');
    final formattedDate = date != null
        ? DateFormat('EEEE d MMMM', 'es_ES').format(date)
        : 'Fecha desconocida';
    final serviceTypeId = crew['serviceTypeId'] as int;
    final isSpot = crew['isSpot'] as bool? ?? false;

    // Obtener Configuración para este Tipo de Servicio
    final requiredStructure =
        _configurations[serviceTypeId] ?? _fallbackStructure;

    // Calcular Vacantes
    final currentCounts = <String, int>{};
    for (final w in workers) {
      final role = w['role'].toString();
      currentCounts[role] = (currentCounts[role] ?? 0) + 1;
    }

    final vacancies = <String>[];
    requiredStructure.forEach((role, requiredCount) {
      final current = currentCounts[role] ?? 0;
      if (current < requiredCount) {
        for (var i = 0; i < (requiredCount - current); i++) {
          vacancies.add(role);
        }
      }
    });

    return GlassContainer(
      margin: const EdgeInsets.only(bottom: 24),
      padding: EdgeInsets.zero,
      border: Border.all(
        color: isSpot
            ? AppTheme.errorRed.withValues(alpha: 0.5)
            : AppTheme.textGrey.withValues(alpha: 0.1),
        width: isSpot ? 2 : 1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado de Tarjeta
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSpot
                            ? AppTheme.errorRed.withValues(alpha: 0.1)
                            : AppTheme.neonBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isSpot ? Icons.warning_rounded : Icons.business_rounded,
                        color: isSpot ? AppTheme.errorRed : AppTheme.neonBlue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              crew['plant'],
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            if (isSpot) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.errorRed,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'SPOT',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              formattedDate,
                              style: GoogleFonts.outfit(
                                fontSize: 12,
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
                  ],
                ),
                Row(
                  children: [
                    if (vacancies.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.errorRed.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.errorRed.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_rounded,
                              color: AppTheme.errorRed,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${vacancies.length} Vacantes',
                              style: GoogleFonts.outfit(
                                color: AppTheme.errorRed,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.neonGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.neonGreen.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppTheme.neonGreen,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Completa',
                              style: GoogleFonts.outfit(
                                color: AppTheme.neonGreen,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon:
                          const Icon(Icons.picture_as_pdf, color: Colors.white),
                      tooltip: 'Exportar TCT',
                      onPressed: () => _exportTct(crew),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.edit_rounded,
                        color: AppTheme.neonBlue,
                      ),
                      tooltip: 'Editar Cuadrilla',
                      onPressed: () => _editCrew(crew),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.errorRed,
                      ),
                      tooltip: 'Eliminar Cuadrilla',
                      onPressed: () => _confirmDeleteCrew(crew['id']),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppTheme.textGrey.withValues(alpha: 0.1)),

          // Cuadrícula de Trabajadores
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    // Trabajadores Existentes
                    ...workers.map((w) => _buildWorkerChip(w, crew['id'])),

                    // Vacantes
                    ...vacancies
                        .map((role) => _buildVacancyChip(role, crew['id'])),
                  ],
                ),

                // Sección de Vehículos (Bloque de Recursos)
                if (workers.any((w) => w['vehicle'] != null)) ...[
                  const SizedBox(height: 24),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  const SizedBox(height: 16),
                  Text(
                    'Recursos Asignados',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...workers.where((w) => w['vehicle'] != null).map((w) {
                    final vehicle = w['vehicle'];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.1),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Theme.of(context)
                                    .dividerColor
                                    .withValues(alpha: 0.1),
                              ),
                            ),
                            child: const Icon(
                              Icons.local_shipping_rounded,
                              color: AppTheme.neonBlue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${vehicle['modelo']} ${vehicle['patente']}',
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.person_outline_rounded,
                                      size: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Asignado a: ${w['name']}',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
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
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.neonGreen.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Operativo',
                              style: GoogleFonts.outfit(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.neonGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkerChip(Map<String, dynamic> worker, String crewId) {
    final roleColor = _getColorForRole(worker['role']);

    return Tooltip(
      message: 'RUT: ${worker['id']}\nComuna: ${worker['commune']}',
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
        ],
      ),
      textStyle: GoogleFonts.outfit(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 12,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: roleColor.withValues(alpha: 0.1),
              child: Icon(worker['avatar'], size: 16, color: roleColor),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  worker['name'],
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  worker['role'],
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _removeWorker(crewId, worker['id']),
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppTheme.textGrey,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildVacancyChip(String role, String crewId) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _assignReplacement(crewId, role),
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.errorRed.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: AppTheme.errorRed.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.add_circle_outline_rounded,
                size: 18,
                color: AppTheme.errorRed,
              ),
              const SizedBox(width: 8),
              Text(
                'VACANTE: $role',
                style: GoogleFonts.outfit(
                  color: AppTheme.errorRed,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
