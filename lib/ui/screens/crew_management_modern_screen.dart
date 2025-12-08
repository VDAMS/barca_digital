import 'dart:convert';

import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/screens/shift_configuration_screen.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/theme/barca_shadows.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';
import 'package:crew_management/ui/widgets/crew_edit_dialog.dart';
import 'package:crew_management/ui/widgets/role_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

/// Complete Crew Management Module - React Design Match
/// 3 Views: Vista General, Mapa en Vivo, Lista de Servicios
class CrewManagementModernScreen extends StatefulWidget {
  const CrewManagementModernScreen({super.key});

  @override
  State<CrewManagementModernScreen> createState() =>
      _CrewManagementModernScreenState();
}

enum ViewMode { overview, map, services }

class _CrewManagementModernScreenState
    extends State<CrewManagementModernScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<Map<String, dynamic>> _crews = [];
  List<Map<String, dynamic>> _availableWorkers = [];
  List<Map<String, dynamic>> _services = [];
  Map<int, Map<String, int>> _configurations = {};
  bool _isLoading = true;

  // UI State
  ViewMode _viewMode = ViewMode.overview;
  String _serviceFilter = 'all'; // 'all', 'planned', 'spot', 'pending'
  int _crewsToShow = 6; // Pagination: show 6 crews at a time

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
      final configData = await _supabaseService.getAllCrewCompositions();
      _processConfigurations(configData);

      final rawData = await _supabaseService.getAssignments();
      await _processData(rawData);

      // Load available workers
      final workers = await _supabaseService.getAvailableWorkers();
      setState(() => _availableWorkers = workers);

      // Load services
      final services = await _supabaseService.getServices();
      setState(() => _services = services);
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
      newConfigs[serviceTypeId]![roleName] = minCount;
    }
    setState(() => _configurations = newConfigs);
  }

  Future<void> _processData(List<Map<String, dynamic>> rawData) async {
    final grouped = <String, Map<String, dynamic>>{};

    for (final item in rawData) {
      final crewId = item['id_cuadrilla'].toString();
      final serviceTypeId = item['id_tipo_servicio'] as int? ?? 1;

      if (!grouped.containsKey(crewId)) {
        grouped[crewId] = {
          'id': crewId,
          'serviceTypeId': serviceTypeId,
          'name': item['tb_cuadrillas']?['nombre_cuadrilla'] ??
              'Cuadrilla #$crewId',
          'plant': item['tb_planta']?['nombre_planta'] ?? 'Planta Desconocida',
          'plantId': item['tb_planta']?['id_planta'] ?? 0,
          'date': item['fecha_ejecucion'],
          'isSpot': item['tb_cuadrillas']?['es_spot'] ?? false,
          'turnId': item['id_turno'] ?? 0, // Add turn ID
          'routeData': item['tb_cuadrillas']
              ?['ruta_optimizada'], // Saved route from DB
          'workers': <Map<String, dynamic>>[],
          'status': 'active', // TODO: Calculate from real data
          'shift': 'dia', // TODO: Get from real data
          'completedToday': 0,
          'hoursWorked': 0.0,
        };

        final crewData = item['tb_cuadrillas'];
        if (crewData != null && crewData['tb_trabajadores'] != null) {
          final workersList = crewData['tb_trabajadores'] as List;
          for (final worker in workersList) {
            final role = worker['tb_cargo']?['nombre_cargo'] ?? 'Sin Cargo';
            grouped[crewId]!['workers'].add({
              'id': worker['run_trabajador'].toString(),
              'name':
                  '${worker['nombres_trabajador'] ?? ''} ${worker['apellidos_trabajador'] ?? ''}',
              'role': role,
              'commune':
                  worker['tb_comunas']?['nombre_comuna'] ?? 'Desconocida',
            });
          }
        }
      }
    }

    setState(() => _crews = grouped.values.toList());
  }

  @override
  Widget build(BuildContext context) {
    // Calculate statistics
    final totalCrews = _crews.length;

    var totalWorkers = 0;
    var pendingServices = 0;
    var spotServices = 0;
    var completedToday = 0;

    for (final crew in _crews) {
      final serviceTypeId = crew['serviceTypeId'] as int;
      final requiredStructure =
          _configurations[serviceTypeId] ?? _fallbackStructure;
      final workers = crew['workers'] as List<Map<String, dynamic>>;
      totalWorkers += workers.length;

      final currentCounts = <String, int>{};
      for (final w in workers) {
        final role = w['role'].toString();
        currentCounts[role] = (currentCounts[role] ?? 0) + 1;
      }

      var hasVacancy = false;
      requiredStructure.forEach((role, requiredCount) {
        final current = currentCounts[role] ?? 0;
        if (current < requiredCount) {
          hasVacancy = true;
        }
      });

      if (hasVacancy) pendingServices++;
      if (crew['isSpot'] == true) spotServices++;

      completedToday += crew['completedToday'] as int? ?? 0;
    }

    var totalRequired = 0;
    for (final crew in _crews) {
      final serviceTypeId = crew['serviceTypeId'] as int;
      final requiredStructure =
          _configurations[serviceTypeId] ?? _fallbackStructure;
      requiredStructure.forEach((role, count) => totalRequired += count);
    }
    final coverage =
        totalRequired > 0 ? ((totalWorkers / totalRequired) * 100).round() : 0;

    return MainLayout(
      selectedIndex: 2,
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.neonBlue),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Planificación de Cuadrillas',
                            style: GoogleFonts.outfit(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textWhite,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'De Excel y WhatsApp a un control total de tus cuadrillas',
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              color: AppTheme.textGrey,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ShiftConfigurationScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add, size: 20),
                        label: Text(
                          'Nueva Cuadrilla',
                          style: GoogleFonts.outfit(),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Stats Cards (6 cards with gradients)
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.3,
                    children: [
                      _buildGradientStatCard(
                        'Cuadrillas Activas',
                        totalCrews.toString(),
                        'En terreno',
                        Icons.groups_rounded,
                        const Color(0xFF14B8A6),
                        const Color(0xFF0F766E),
                      ),
                      _buildGradientStatCard(
                        'Personal Asignado',
                        totalWorkers.toString(),
                        'Trabajadores',
                        Icons.people,
                        const Color(0xFF2563EB),
                        const Color(0xFF1E40AF),
                      ),
                      _buildGradientStatCard(
                        'Servicios Pendientes',
                        pendingServices.toString(),
                        'Sin asignar',
                        Icons.schedule,
                        const Color(0xFFF97316),
                        const Color(0xFFEA580C),
                      ),
                      _buildGradientStatCard(
                        'Servicios SPOT',
                        spotServices.toString(),
                        'Urgentes',
                        Icons.flash_on,
                        const Color(0xFFEF4444),
                        const Color(0xFFDC2626),
                      ),
                      _buildGradientStatCard(
                        'Completados Hoy',
                        completedToday.toString(),
                        'Servicios',
                        Icons.check_circle,
                        const Color(0xFFA855F7),
                        const Color(0xFF9333EA),
                      ),
                      _buildGradientStatCard(
                        'Cobertura',
                        '$coverage%',
                        'Meta: >95%',
                        Icons.trending_up,
                        const Color(0xFF22C55E),
                        const Color(0xFF16A34A),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // View Mode Tabs
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF334155)),
                      boxShadow: BarcaShadows.shadow1,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTabButton(
                          'Vista General',
                          Icons.people,
                          ViewMode.overview,
                        ),
                        const SizedBox(width: 4),
                        _buildTabButton(
                          'Mapa en Vivo',
                          Icons.map_outlined,
                          ViewMode.map,
                        ),
                        const SizedBox(width: 4),
                        _buildTabButton(
                          'Servicios',
                          Icons.list_alt_rounded,
                          ViewMode.services,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Content based on view mode
                  if (_viewMode == ViewMode.overview) _buildOverviewView(),
                  if (_viewMode == ViewMode.map) _buildMapView(),
                  if (_viewMode == ViewMode.services) _buildServicesView(),
                ],
              ),
            ),
    );
  }

  Widget _buildGradientStatCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color fromColor,
    Color toColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [fromColor, toColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: BarcaShadows.shadow1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.outfit(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, IconData icon, ViewMode mode) {
    final isActive = _viewMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _viewMode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF2563EB) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive ? BarcaShadows.shadow2 : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? Colors.white : AppTheme.textGrey,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: isActive ? Colors.white : AppTheme.textGrey,
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===== VISTA GENERAL =====
  Widget _buildOverviewView() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main content
        Expanded(
          flex: 2,
          child: Column(
            children: _crews.isEmpty
                ? [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(64),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceDark,
                                shape: BoxShape.circle,
                                boxShadow: BarcaShadows.shadow2,
                              ),
                              child: Icon(
                                Icons.groups_outlined,
                                size: 48,
                                color: AppTheme.textGrey.withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'No hay cuadrillas activas',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textWhite,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Crea tu primera cuadrilla para comenzar',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                color: AppTheme.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ]
                : [
                    // Show limited crews
                    ..._crews.take(_crewsToShow).map(_buildCrewCard),

                    // Show more button if there are more crews
                    if (_crews.length > _crewsToShow)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: TextButton.icon(
                          onPressed: () => setState(() => _crewsToShow += 6),
                          icon: const Icon(Icons.expand_more, size: 20),
                          label: Text(
                            'Mostrar más cuadrillas (${_crews.length - _crewsToShow} restantes)',
                            style: GoogleFonts.outfit(fontSize: 14),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF2563EB),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            backgroundColor:
                                const Color(0xFF2563EB).withValues(alpha: 0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),

                    // Collapse button if showing more than default
                    if (_crewsToShow > 6 && _crews.length <= _crewsToShow)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: TextButton.icon(
                          onPressed: () => setState(() => _crewsToShow = 6),
                          icon: const Icon(Icons.expand_less, size: 20),
                          label: Text(
                            'Mostrar menos',
                            style: GoogleFonts.outfit(fontSize: 14),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.textGrey,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                  ],
          ),
        ),
        const SizedBox(width: 24),
        // Sidebar
        SizedBox(
          width: 320,
          child: Column(
            children: [
              _buildQuickActionsCard(),
              const SizedBox(height: 16),
              _buildAvailableWorkersCard(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCrewCard(Map<String, dynamic> crew) {
    final workers = crew['workers'] as List<Map<String, dynamic>>;
    final status = crew['status'] as String;
    final shift = crew['shift'] as String;
    final completedToday = crew['completedToday'] as int? ?? 0;
    final hoursWorked = crew['hoursWorked'] as double? ?? 0.0;

    // Get first worker of each role for display
    final supervisor = workers
        .where((w) => w['role'].toString().toLowerCase() == 'supervisor')
        .firstOrNull;
    final conductor = workers
        .where((w) => w['role'].toString().toLowerCase().contains('conduct'))
        .firstOrNull;
    final operarios = workers
        .where((w) => w['role'].toString().toLowerCase() == 'operario')
        .toList();

    final crewColor = crew['id'].hashCode % 3 == 0
        ? const Color(0xFF2563EB)
        : crew['id'].hashCode % 3 == 1
            ? const Color(0xFF14B8A6)
            : const Color(0xFFA855F7);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.surfaceDark,
            AppTheme.surfaceDark.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: crewColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: crewColor.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          ...BarcaShadows.shadow2,
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 48,
                      decoration: BoxDecoration(
                        color: crewColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            crew['name'],
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textWhite,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              _buildStatusBadge(status),
                              _buildShiftBadge(shift),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18),
                      color: AppTheme.textGrey,
                      tooltip: 'Editar cuadrilla',
                      onPressed: () {
                        // Get current workers from crew data
                        final workers =
                            crew['workers'] as List<Map<String, dynamic>>;

                        // Open edit dialog without reload
                        showDialog(
                          context: context,
                          builder: (context) => CrewEditDialog(
                            crewId: crew['id'].toString(),
                            turnId: crew['turnId'] as int? ?? 0,
                            crewName: crew['name'],
                            serviceTypeId: crew['serviceTypeId'],
                            currentWorkers: workers, // Pass current workers
                          ),
                        ); // Removed .then() to avoid reload
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.navigation, size: 18),
                      color: const Color(0xFF2563EB),
                      tooltip: 'Ver ruta',
                      onPressed: () {
                        _showRouteDialog(context, crew);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Location
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Color(0xFFEF4444),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          crew['plant'],
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Team Members
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Equipo (${workers.length} personas)',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: AppTheme.textGrey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (supervisor != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: RoleAvatar(
                              initials: _getInitials(supervisor['name']),
                              role: 'supervisor',
                              size: 32,
                              showBorder: true,
                            ),
                          ),
                        if (conductor != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: RoleAvatar(
                              initials: _getInitials(conductor['name']),
                              role: 'chofer',
                              size: 32,
                              showBorder: true,
                            ),
                          ),
                        ...operarios.take(3).map(
                              (op) => Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: RoleAvatar(
                                  initials: _getInitials(op['name']),
                                  role: 'operario',
                                  size: 32,
                                  showBorder: true,
                                ),
                              ),
                            ),
                        if (workers.length > 5)
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundDark,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Center(
                              child: Text(
                                '+${workers.length - 5}',
                                style: GoogleFonts.outfit(
                                  fontSize: 10,
                                  color: AppTheme.textWhite,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Stats
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E3A8A), Color(0xFF312E81)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              'Completados',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              completedToday.toString(),
                              style: GoogleFonts.outfit(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 40, color: Colors.white24),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              'Horas',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${hoursWorked.toStringAsFixed(1)}h',
                              style: GoogleFonts.outfit(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 40, color: Colors.white24),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              'Eficiencia',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '95%',
                              style: GoogleFonts.outfit(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF14B8A6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    String emoji;
    String text;

    switch (status) {
      case 'active':
        bgColor = const Color(0xFF22C55E);
        emoji = '🟢';
        text = 'Activa';
      case 'on-route':
        bgColor = const Color(0xFFA855F7);
        emoji = '🚗';
        text = 'En ruta';
      case 'scheduled':
        bgColor = const Color(0xFF3B82F6);
        emoji = '📅';
        text = 'Programada';
      default:
        bgColor = const Color(0xFF6B7280);
        emoji = '';
        text = 'Inactiva';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$emoji $text',
        style: GoogleFonts.outfit(
          fontSize: 12,
          color: bgColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildShiftBadge(String shift) {
    final emoji = shift == 'dia' ? '☀️' : '🌙';
    final text = shift == 'dia' ? 'Turno Día' : 'Turno Noche';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.backgroundDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$emoji $text',
        style: GoogleFonts.outfit(
          fontSize: 12,
          color: AppTheme.textGrey,
        ),
      ),
    );
  }

  Widget _buildQuickActionsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: BarcaShadows.shadow1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Acciones Rápidas',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textWhite,
            ),
          ),
          const SizedBox(height: 16),
          _buildQuickActionButton(
            'Nuevo servicio',
            'Crear servicio planificado',
            Icons.add,
            const Color(0xFF2563EB),
            const Color(0xFF1E40AF),
          ),
          const SizedBox(height: 8),
          _buildQuickActionButton(
            'Servicio SPOT',
            'Urgente / último minuto',
            Icons.flash_on,
            const Color(0xFFEF4444),
            const Color(0xFFDC2626),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ShiftConfigurationScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton(
    String title,
    String subtitle,
    IconData icon,
    Color fromColor,
    Color toColor, {
    VoidCallback? onPressed,
  }) {
    return InkWell(
      onTap: onPressed ??
          () {
            // Default: open shift configuration
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ShiftConfigurationScreen(),
              ),
            );
          },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fromColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [fromColor, toColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textWhite,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: AppTheme.textGrey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableWorkersCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: BarcaShadows.shadow1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Personal Disponible',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textWhite,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_availableWorkers.length}',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: const Color(0xFF22C55E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_availableWorkers.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'No hay personal disponible',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: AppTheme.textGrey,
                  ),
                ),
              ),
            )
          else
            ...List.generate(
              _availableWorkers.length.clamp(0, 5),
              (index) {
                final worker = _availableWorkers[index];
                final workerName =
                    '${worker['nombres_trabajador'] ?? ''} ${worker['apellidos_trabajador'] ?? ''}'
                        .trim();
                final workerRole =
                    worker['tb_cargo']?['nombre_cargo']?.toString() ??
                        'Sin cargo';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        RoleAvatar(
                          initials: _getInitials(workerName),
                          role: workerRole,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                workerName.isNotEmpty
                                    ? workerName
                                    : 'Sin nombre',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: AppTheme.textWhite,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                workerRole,
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  color: AppTheme.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ===== VISTA MAPA =====
  Widget _buildMapView() {
    // Centro de la Región del Biobío (Concepción)
    const centerBiobio = LatLng(-36.8201, -73.0444);

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: BarcaShadows.shadow2,
      ),
      child: Column(
        children: [
          // Map Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.map_outlined,
                        color: Color(0xFF2563EB),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ubicación en Tiempo Real',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textWhite,
                          ),
                        ),
                        Text(
                          'Región del Biobío - ${_crews.length} cuadrillas activas',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        // TODO: Refresh GPS positions
                      },
                      icon: const Icon(Icons.refresh, color: Color(0xFF2563EB)),
                      tooltip: 'Actualizar ubicaciones',
                    ),
                    IconButton(
                      onPressed: () {
                        // TODO: Center map
                      },
                      icon: const Icon(
                        Icons.my_location,
                        color: AppTheme.textGrey,
                      ),
                      tooltip: 'Centrar mapa',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFF334155), height: 1),

          // Real Map with fixed height
          SizedBox(
            height: 600,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              child: FlutterMap(
                options: const MapOptions(
                  initialCenter: centerBiobio,
                  initialZoom: 10,
                  minZoom: 8,
                  maxZoom: 18,
                ),
                children: [
                  // Map tiles
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.crew_management',
                    tileBuilder: (context, widget, tile) {
                      return ColorFiltered(
                        colorFilter: const ColorFilter.matrix([
                          0.38,
                          0,
                          0,
                          0,
                          0,
                          0,
                          0.38,
                          0,
                          0,
                          0,
                          0,
                          0,
                          0.48,
                          0,
                          0,
                          0,
                          0,
                          0,
                          1,
                          0,
                        ]),
                        child: widget,
                      );
                    },
                  ),

                  // Markers layer
                  MarkerLayer(
                    markers: [
                      // Plant markers (green)
                      Marker(
                        point: const LatLng(-37.2400, -72.8600), // CMPC Laja
                        width: 50,
                        height: 50,
                        child: _buildRealMapMarker(
                          icon: Icons.factory,
                          color: const Color(0xFF22C55E),
                          label: 'LAJA',
                        ),
                      ),
                      Marker(
                        point:
                            const LatLng(-37.5000, -72.6800), // CMPC Nacimiento
                        width: 50,
                        height: 50,
                        child: _buildRealMapMarker(
                          icon: Icons.factory,
                          color: const Color(0xFF22C55E),
                          label: 'NAC',
                        ),
                      ),

                      // Crew markers (dynamic based on real crews)
                      ..._crews.asMap().entries.map((entry) {
                        final index = entry.key;
                        final crew = entry.value;

                        // Generate positions around the region
                        final lat = -36.8 - (index * 0.3) - (index % 2 * 0.2);
                        final lng = -73.0 + (index * 0.2) - (index % 3 * 0.15);

                        final isSpot = crew['isSpot'] == true;
                        final color = isSpot
                            ? const Color(0xFFEF4444)
                            : index % 3 == 0
                                ? const Color(0xFF2563EB)
                                : index % 3 == 1
                                    ? const Color(0xFF14B8A6)
                                    : const Color(0xFFA855F7);

                        return Marker(
                          point: LatLng(lat, lng),
                          width: 60,
                          height: 60,
                          child: _buildRealCrewMarker(
                            crewName: crew['name'],
                            color: color,
                            isSpot: isSpot,
                            workerCount: (crew['workers'] as List).length,
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Map Legend
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border(top: BorderSide(color: Color(0xFF334155))),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Wrap(
              spacing: 32,
              runSpacing: 16,
              children: [
                _buildLegendItem('Cuadrilla activa', const Color(0xFF2563EB)),
                _buildLegendItem('En base', const Color(0xFFA855F7)),
                _buildLegendItem('Planta industrial', const Color(0xFF22C55E)),
                _buildLegendItem('Servicio SPOT', const Color(0xFFEF4444)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Real map marker for plants/locations
  Widget _buildRealMapMarker({
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 4,
              ),
            ],
          ),
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  // Real map marker for crews
  Widget _buildRealCrewMarker({
    required String crewName,
    required Color color,
    required bool isSpot,
    required int workerCount,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.5),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSpot ? Icons.flash_on : Icons.groups,
                color: Colors.white,
                size: 16,
              ),
              if (workerCount > 0)
                Text(
                  workerCount.toString(),
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.textGrey),
        ),
      ],
    );
  }

  // ===== VISTA SERVICIOS =====
  Widget _buildServicesView() {
    // Calculate counts (usando cuadrillas directamente)
    final plannedCount = _services.where((s) => s['es_spot'] != true).length;
    final spotCount = _services.where((s) => s['es_spot'] == true).length;

    // Filter services
    var filteredServices = _services;
    if (_serviceFilter == 'planned') {
      filteredServices = _services.where((s) => s['es_spot'] != true).toList();
    } else if (_serviceFilter == 'spot') {
      filteredServices = _services.where((s) => s['es_spot'] == true).toList();
    } else if (_serviceFilter == 'pending') {
      filteredServices = [];
    }

    return Column(
      children: [
        // Filters
        Row(
          children: [
            _buildServiceFilterButton(
              'Todos (${_services.length})',
              _serviceFilter == 'all',
              'all',
            ),
            const SizedBox(width: 8),
            _buildServiceFilterButton(
              'Planificados ($plannedCount)',
              _serviceFilter == 'planned',
              'planned',
            ),
            const SizedBox(width: 8),
            _buildServiceFilterButton(
              'SPOT ($spotCount)',
              _serviceFilter == 'spot',
              'spot',
            ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ShiftConfigurationScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add, size: 16),
              label: Text(
                'Nuevo Servicio',
                style: GoogleFonts.outfit(fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Services grid
        if (filteredServices.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(64),
              child: Column(
                children: [
                  Icon(
                    Icons.list_alt,
                    size: 64,
                    color: AppTheme.textGrey.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No hay servicios ${_serviceFilter != 'all' ? 'en esta categoría' : 'registrados'}',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      color: AppTheme.textGrey,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
            ),
            itemCount: filteredServices.length,
            itemBuilder: (context, index) =>
                _buildServiceCard(filteredServices[index]),
          ),
      ],
    );
  }

  Widget _buildServiceCard(Map<String, dynamic> service) {
    final isSpot = service['es_spot'] == true;
    final crewName = (service['nombre_cuadrilla'] as String?) ?? 'Cuadrilla';
    final date = service['fecha_creacion'] as String?;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: BarcaShadows.shadow1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Type badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSpot
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isSpot ? '⚡ SPOT' : '📅 Planificado',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Service info
          Text(
            crewName,
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textWhite,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),

          // Date
          Row(
            children: [
              const Icon(
                Icons.calendar_today,
                size: 14,
                color: Color(0xFF9CA3AF),
              ),
              const SizedBox(width: 6),
              Text(
                date != null
                    ? DateFormat('dd/MM/yyyy').format(DateTime.parse(date))
                    : 'Sin fecha',
                style:
                    GoogleFonts.outfit(fontSize: 12, color: AppTheme.textGrey),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildServiceFilterButton(
    String label,
    bool isActive,
    String filterValue,
  ) {
    return OutlinedButton(
      onPressed: () => setState(() => _serviceFilter = filterValue),
      style: OutlinedButton.styleFrom(
        backgroundColor: isActive
            ? const Color(0xFF2563EB).withValues(alpha: 0.2)
            : Colors.transparent,
        foregroundColor: isActive ? const Color(0xFF2563EB) : AppTheme.textGrey,
        side: BorderSide(
          color: isActive ? const Color(0xFF2563EB) : const Color(0xFF334155),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label, style: GoogleFonts.outfit(fontSize: 13)),
    );
  }

  // Fetch real route from OSRM
  Future<List<LatLng>> _getRoutePoints(List<LatLng> waypoints) async {
    try {
      // Build OSRM request URL
      final coordinates =
          waypoints.map((p) => '${p.longitude},${p.latitude}').join(';');
      final url =
          'https://router.project-osrm.org/route/v1/driving/$coordinates?overview=full&geometries=geojson';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final route = data['routes'][0];
        final geometry = route['geometry']['coordinates'] as List;

        // Convert to LatLng
        return geometry
            .map((coord) => LatLng(coord[1] as double, coord[0] as double))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching route: $e');
    }

    // Fallback to straight lines if API fails
    return waypoints;
  }

  void _showRouteDialog(BuildContext context, Map<String, dynamic> crew) {
    final workers = crew['workers'] as List<Map<String, dynamic>>;

    showDialog(
      context: context,
      builder: (context) => _RouteDialogContent(
        crew: crew,
        workers: workers,
        getRoutePoints: _getRoutePoints,
      ),
    );
  }
}

// Separate widget for route dialog to handle async route loading
class _RouteDialogContent extends StatefulWidget {
  const _RouteDialogContent({
    required this.crew,
    required this.workers,
    required this.getRoutePoints,
  });
  final Map<String, dynamic> crew;
  final List<Map<String, dynamic>> workers;
  final Future<List<LatLng>> Function(List<LatLng>) getRoutePoints;

  @override
  State<_RouteDialogContent> createState() => _RouteDialogContentState();
}

class _RouteDialogContentState extends State<_RouteDialogContent> {
  bool _loadingRoute = true;
  List<LatLng> _routePoints = [];

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  Future<void> _loadRoute() async {
    // Check if crew has saved route data
    final savedRoute = widget.crew['routeData'] as List<dynamic>?;

    if (savedRoute != null && savedRoute.isNotEmpty) {
      if (mounted) {
        setState(() {
          _routePoints = savedRoute.map((point) {
            return LatLng(point['lat'] as double, point['lng'] as double);
          }).toList();
          _loadingRoute = false;
        });
      }
      return;
    }

    // Fallback: Generate new route if no saved route exists
    final waypoints = <LatLng>[
      ...widget.workers.asMap().entries.map((entry) {
        final index = entry.key;
        return LatLng(-36.8 - (index * 0.15), -73.0 + (index * 0.12));
      }),
      const LatLng(-37.2400, -72.8600), // Plant destination
    ];

    try {
      final route = await widget.getRoutePoints(waypoints);
      if (mounted) {
        setState(() {
          _routePoints = route;
          _loadingRoute = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading route: $e');
      if (mounted) {
        setState(() {
          _routePoints = waypoints;
          _loadingRoute = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0F172A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: EdgeInsets.zero,
      content: SizedBox(
        width: 600,
        height: 600,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFF1E293B),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.map,
                      color: Color(0xFF2563EB),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ruta de Recogida',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          widget.crew['name'] as String,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textGrey),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Map
                    Expanded(
                      flex: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          children: [
                            FlutterMap(
                              options: const MapOptions(
                                initialCenter: LatLng(-36.8201, -73.0444),
                                initialZoom: 11,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName:
                                      'com.example.crew_management',
                                  tileBuilder: (context, widget, tile) {
                                    // Dark mode filter
                                    return ColorFiltered(
                                      colorFilter: const ColorFilter.matrix([
                                        0.2126,
                                        0.7152,
                                        0.0722,
                                        0,
                                        0,
                                        0.2126,
                                        0.7152,
                                        0.0722,
                                        0,
                                        0,
                                        0.2126,
                                        0.7152,
                                        0.0722,
                                        0,
                                        0,
                                        0,
                                        0,
                                        0,
                                        1,
                                        0,
                                      ]),
                                      child: ColorFiltered(
                                        colorFilter: const ColorFilter.mode(
                                          Color(0xFF1E293B),
                                          BlendMode.modulate,
                                        ),
                                        child: widget,
                                      ),
                                    );
                                  },
                                ),
                                if (_routePoints.isNotEmpty)
                                  PolylineLayer(
                                    polylines: [
                                      Polyline(
                                        points: _routePoints,
                                        strokeWidth: 4,
                                        color: const Color(0xFF2563EB),
                                      ),
                                    ],
                                  ),
                                MarkerLayer(
                                  markers: [
                                    ...widget.workers
                                        .asMap()
                                        .entries
                                        .map((entry) {
                                      final index = entry.key;
                                      // worker unused here, just index
                                      return Marker(
                                        point: LatLng(
                                          -36.8 - (index * 0.15),
                                          -73.0 + (index * 0.12),
                                        ),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF2563EB),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFF2563EB)
                                                    .withValues(alpha: 0.5),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              '${index + 1}',
                                              style: GoogleFonts.outfit(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                    const Marker(
                                      point: LatLng(-37.2400, -72.8600),
                                      width: 40,
                                      height: 40,
                                      child: Icon(
                                        Icons.factory,
                                        color: Colors.green,
                                        size: 30,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (_loadingRoute)
                              const ColoredBox(
                                color: Colors.black45,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // List
                    Text(
                      'Puntos de Recogida',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      flex: 2,
                      child: ListView.separated(
                        itemCount: widget.workers.length,
                        separatorBuilder: (c, i) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final worker = widget.workers[index];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFF334155)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF2563EB),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${index + 1}',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                RoleAvatar(
                                  initials:
                                      _getInitials(worker['name'] as String),
                                  role: worker['role'] as String,
                                  size: 32,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        worker['name'] as String,
                                        style: GoogleFonts.outfit(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on,
                                            size: 12,
                                            color: Color(0xFF9CA3AF),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            (worker['commune'] as String?) ??
                                                'N/A',
                                            style: GoogleFonts.outfit(
                                              fontSize: 11,
                                              color: AppTheme.textGrey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${(index + 1) * 8} min',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF14B8A6),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Helper method for initials (file-private, accessible to all classes)
String _getInitials(String name) {
  final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';

  final first = parts[0];
  if (first.isEmpty) return '?';

  if (parts.length == 1) {
    return first.substring(0, 1).toUpperCase();
  }

  final second = parts[1];
  if (second.isEmpty) return first.substring(0, 1).toUpperCase();

  return '${first.substring(0, 1)}${second.substring(0, 1)}'.toUpperCase();
}
