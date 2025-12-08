import 'package:crew_management/providers/notification_provider.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  // Estado de Datos
  Map<String, dynamic> _stats = {
    'activeCrews': 0,
    'availableWorkers': 0,
    'shiftsToday': 0,
    'spotToday': 0,
  };

  List<Marker> _mapMarkers = [];

  // Filtros de Mapa
  String _mapFilter = 'Todos'; // Todos, Dia, Noche, SPOT

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    // setState(() => _isLoading = true);
    try {
      final stats = await SupabaseService().getDashboardStats();
      final assignments = await SupabaseService().getAssignments();

      final spotCount = assignments
          .where((a) => a['tb_cuadrillas']?['es_spot'] == true)
          .length;
      stats['spotToday'] = spotCount;

      _processMapMarkers(assignments);

      if (mounted) {
        Provider.of<NotificationProvider>(context, listen: false).loadAlerts();
      }

      if (mounted) {
        setState(() {
          _stats = stats;
          // _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
      // if (mounted) setState(() => _isLoading = false);
    }
  }

  void _processMapMarkers(List<Map<String, dynamic>> assignments) {
    final plantStatus = <String, Map<String, dynamic>>{};

    for (final item in assignments) {
      final plant = item['tb_planta'];
      if (plant == null) continue;

      final plantId = plant['id_planta'].toString();
      final isSpot = item['tb_cuadrillas']?['es_spot'] ?? false;
      final locacion = plant['tb_locacion'];

      if (locacion != null) {
        if (!plantStatus.containsKey(plantId)) {
          plantStatus[plantId] = {
            'lat': (locacion['latitud'] as num).toDouble(),
            'lng': (locacion['longitud'] as num).toDouble(),
            'name': plant['nombre_planta'],
            'hasSpot': false,
            'activeCrews': 0,
            'assignments': <Map<String, dynamic>>[],
            'plant': plant,
          };
        }

        plantStatus[plantId]!['activeCrews']++;
        (plantStatus[plantId]!['assignments'] as List).add(item);

        if (isSpot) {
          plantStatus[plantId]!['hasSpot'] = true;
        }
      }
    }

    final markers = plantStatus.values
        .map((data) {
          final isSpot = data['hasSpot'] as bool;
          if (_mapFilter == 'SPOT' && !isSpot) return null;

          return Marker(
            point: LatLng(data['lat'], data['lng']),
            width: 60,
            height: 60,
            child: GestureDetector(
              onTap: () {
                if (isSpot) {
                  // Si hay alerta SPOT, buscamos la asignación SPOT específica para mostrar la alerta
                  final spotAssignment =
                      (data['assignments'] as List).firstWhere(
                    (a) => a['tb_cuadrillas']?['es_spot'] == true,
                    orElse: () => null,
                  );
                  if (spotAssignment != null) {
                    _showSpotDetails(context, spotAssignment);
                  } else {
                    _showPlantDetails(context, data);
                  }
                } else {
                  _showPlantDetails(context, data);
                }
              },
              child: Tooltip(
                message: '${data['name']}\n${data['activeCrews']} Cuadrillas',
                child: _AnimatedMapMarker(
                  isSpot: isSpot,
                  count: data['activeCrews'],
                  status: isSpot ? 'incident' : 'running',
                ),
              ),
            ),
          );
        })
        .whereType<Marker>()
        .toList();

    setState(() => _mapMarkers = markers);
  }

  void _showPlantDetails(BuildContext context, Map<String, dynamic> data) {
    final assignments = data['assignments'] as List<dynamic>;
    final plantName = data['name'];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: GlassContainer(
          width: 600,
          height: 500,
          padding: const EdgeInsets.all(0),
          borderRadius: 24,
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.neonBlue.withValues(alpha: 0.1),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.neonBlue.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.business_rounded,
                        color: AppTheme.neonBlue,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ESTADO DE PLANTA',
                            style: TextStyle(
                              color: AppTheme.neonBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            plantName,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Lista de Cuadrillas
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: assignments.length,
                  itemBuilder: (context, index) {
                    final assignment = assignments[index];
                    final crew = assignment['tb_cuadrillas'];
                    final workers =
                        crew['tb_cuadrilla_trabajador'] as List<dynamic>? ?? [];
                    final serviceType = assignment['tb_tipos_servicio']
                            ?['nombre_servicio'] ??
                        'Servicio General';
                    final date = DateTime.parse(assignment['fecha_ejecucion']);
                    final time = DateFormat('HH:mm').format(date);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surface
                            .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    serviceType,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: AppTheme.neonBlue,
                                    ),
                                  ),
                                  Text(
                                    'Hora: $time',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.neonGreen.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppTheme.neonGreen
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                child: const Text(
                                  'En Ejecución',
                                  style: TextStyle(
                                    color: AppTheme.neonGreen,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Personal Asignado:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: workers.map((w) {
                              final worker = w['tb_trabajadores'];
                              final role =
                                  w['rol_en_cuadrilla'] ?? 'Trabajador';
                              return Chip(
                                avatar: CircleAvatar(
                                  backgroundColor:
                                      AppTheme.neonBlue.withValues(alpha: 0.2),
                                  child: Text(
                                    worker['nombres_trabajador'][0],
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.neonBlue,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                label: Text(
                                  '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']} ($role)',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                backgroundColor:
                                    Theme.of(context).colorScheme.surface,
                                side: BorderSide(
                                  color: Theme.of(context)
                                      .dividerColor
                                      .withValues(alpha: 0.2),
                                ),
                              );
                            }).toList(),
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
    );
  }

  void _showSpotDetails(BuildContext context, Map<String, dynamic> data) {
    final crew = data['tb_cuadrillas'];
    final plant = data['tb_planta'];
    final workers = crew['tb_cuadrilla_trabajador'] as List<dynamic>? ?? [];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: GlassContainer(
          width: 400,
          padding: const EdgeInsets.all(0),
          borderRadius: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header de Alerta
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withValues(alpha: 0.1),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_rounded,
                        color: AppTheme.errorRed,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ALERTA SPOT DETECTADA',
                            style: TextStyle(
                              color: AppTheme.errorRed,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            plant['nombre_planta'],
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Contenido
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surface
                            .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.errorRed.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.engineering,
                                size: 20,
                                color: AppTheme.textGrey,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Cuadrilla Asignada',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: workers.map((w) {
                              final worker = w['tb_trabajadores'];
                              return Chip(
                                avatar: CircleAvatar(
                                  backgroundColor:
                                      AppTheme.errorRed.withValues(alpha: 0.2),
                                  child: Text(
                                    worker['nombres_trabajador'][0],
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.errorRed,
                                    ),
                                  ),
                                ),
                                label: Text(
                                  '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}',
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                backgroundColor:
                                    Theme.of(context).colorScheme.surface,
                                side: BorderSide.none,
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Acciones
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Cerrar',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(
                            context,
                            '/crew_creation',
                            arguments: {'isSpot': true},
                          );
                        },
                        icon: const Icon(
                          Icons.flash_on_rounded,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Atender Alerta',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppTheme.errorRed,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 4,
                          shadowColor: AppTheme.errorRed.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr =
        DateFormat('EEEE d/MM/yyyy', 'es_ES').format(DateTime.now());
    final timeStr = DateFormat('HH:mm').format(DateTime.now());

    return MainLayout(
      selectedIndex: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Futurista
            _buildContextHeader(dateStr, timeStr),
            const SizedBox(height: 16),

            // Métricas con Glow
            SizedBox(
              height: 110,
              child: Row(
                children: _buildMetricsCards(),
              ),
            ),
            const SizedBox(height: 16),

            // Área Principal (Mapa + Alertas)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mapa (100%)
                  Expanded(
                    child: _buildOperationalMap(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContextHeader(String date, String time) {
    final hasSpot = _stats['spotToday'] > 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard Operativo',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '$date  •  $time',
                  style: TextStyle(
                    fontSize: 16,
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
        GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          borderRadius: 12,
          child: Row(
            children: [
              Icon(
                hasSpot
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_outline,
                color: hasSpot ? AppTheme.errorRed : AppTheme.neonGreen,
                size: 24,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasSpot ? 'ALERTA SPOT' : 'SISTEMA NOMINAL',
                    style: TextStyle(
                      color: hasSpot ? AppTheme.errorRed : AppTheme.neonGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    hasSpot
                        ? '${_stats['spotToday']} Servicios Activos'
                        : 'Todo Operativo',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildMetricsCards() {
    return [
      _MetricCard(
        title: 'Cuadrillas Activas',
        value: _stats['activeCrews'].toString(),
        icon: Icons.groups_outlined,
        color: AppTheme.neonBlue,
        gradient: AppTheme.primaryGradient,
      ),
      const SizedBox(width: 24),
      _MetricCard(
        title: 'Trabajadores Disp.',
        value: _stats['availableWorkers'].toString(),
        icon: Icons.engineering_outlined,
        color: AppTheme.neonGreen,
      ),
      const SizedBox(width: 24),
      _MetricCard(
        title: 'Turnos Hoy',
        value: _stats['shiftsToday'].toString(),
        icon: Icons.calendar_today_outlined,
        color: AppTheme.neonPurple,
        gradient: AppTheme.purpleGradient,
      ),
      const SizedBox(width: 24),
      _MetricCard(
        title: 'Servicios SPOT',
        value: _stats['spotToday'].toString(),
        icon: Icons.warning_amber_rounded,
        color: AppTheme.errorRed,
        isAlert: _stats['spotToday'] > 0,
      ),
    ];
  }

  Widget _buildOperationalMap() {
    return GlassContainer(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(-36.820133, -73.044390),
              initialZoom: 9.5,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://services.arcgisonline.com/arcgis/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}',
              ),
              TileLayer(
                urlTemplate:
                    'https://services.arcgisonline.com/arcgis/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
              ),
              MarkerLayer(markers: _mapMarkers),
            ],
          ),
          // Header del Mapa con Filtros
          Positioned(
            top: 32,
            left: 24,
            right: 24,
            child: GlassContainer(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              color: Colors.black.withValues(alpha: 0.6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Mapa Operativo en Tiempo Real',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.textWhite,
                    ),
                  ),
                  Row(
                    children: [
                      _MapFilterChip(
                        label: 'Todas',
                        isSelected: _mapFilter == 'Todos',
                        onTap: () => setState(() {
                          _mapFilter = 'Todos';
                          _loadDashboardData();
                        }),
                      ),
                      const SizedBox(width: 12),
                      _MapFilterChip(
                        label: 'SPOT',
                        isSelected: _mapFilter == 'SPOT',
                        onTap: () => setState(() {
                          _mapFilter = 'SPOT';
                          _loadDashboardData();
                        }),
                      ),
                    ],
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

class _AnimatedMapMarker extends StatefulWidget {
  const _AnimatedMapMarker({
    required this.isSpot,
    required this.count,
    required this.status,
  });
  final bool isSpot;
  final int count;
  final String status;

  @override
  State<_AnimatedMapMarker> createState() => _AnimatedMapMarkerState();
}

class _AnimatedMapMarkerState extends State<_AnimatedMapMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (widget.status) {
      case 'incident':
        color = AppTheme.errorRed;
      case 'pending':
        color = AppTheme.neonOrange;
      default:
        color = AppTheme.neonGreen;
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        if (widget.isSpot)
          ScaleTransition(
            scale: Tween(begin: 0.8, end: 1.4).animate(
              CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
            ),
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
            ),
          ),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.backgroundDark,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 12),
            ],
          ),
          child: Center(
            child: widget.isSpot
                ? Icon(Icons.warning_rounded, color: color, size: 20)
                : Text(
                    widget.count.toString(),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
        Positioned(
          bottom: 0,
          child: Icon(Icons.arrow_drop_down, color: color, size: 24),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.gradient,
    this.isAlert = false,
  });
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final LinearGradient? gradient;
  final bool isAlert;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ), // Padding vertical reducido a 8
        border:
            isAlert ? Border.all(color: AppTheme.errorRed, width: 1.5) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(4), // Reducido a 4
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: isAlert ? 26 : 18,
                  ), // Icono más grande si es alerta
                ),
                if (isAlert)
                  const Icon(Icons.circle, color: AppTheme.errorRed, size: 6)
                      .animate(
                        onPlay: (controller) =>
                            controller.repeat(reverse: true),
                      )
                      .scale(
                        end: const Offset(1.5, 1.5),
                        duration: const Duration(seconds: 1),
                      ),
              ],
            ),
            const SizedBox(height: 4), // Reducido a 4
            Text(
              value,
              style: TextStyle(
                fontSize: 26, // Reducido a 26
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 12, // Fuente reducida de 13
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ).animate().scale(duration: 300.ms, curve: Curves.easeOut),
    );
  }
}

class _MapFilterChip extends StatelessWidget {
  const _MapFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.neonBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.neonBlue
                : Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.3),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.neonBlue.withValues(alpha: 0.4),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
