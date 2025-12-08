import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

class PlantDetailScreen extends StatefulWidget {
  const PlantDetailScreen({super.key});

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  String? _selectedPlantId;

  List<Map<String, dynamic>> _plants = [];
  bool _isLoading = true;
  List<Map<String, dynamic>> _accessControlList = [];
  List<Map<String, dynamic>> _activeServices = [];

  @override
  void initState() {
    super.initState();
    _loadPlants();
  }

  Future<void> _loadPlants() async {
    try {
      final plants = await SupabaseService().getPlants();
      if (mounted) {
        setState(() {
          _plants = plants;
          if (_plants.isNotEmpty) {
            // Verificar si hay argumentos de navegación
            final args = ModalRoute.of(context)?.settings.arguments
                as Map<String, dynamic>?;
            final initialPlantId = args?['plantId'];

            if (initialPlantId != null) {
              // Buscar la planta solicitada
              final requestedPlant = _plants.firstWhere(
                (p) => p['id_planta'].toString() == initialPlantId,
                orElse: () => _plants.first,
              );
              _selectedPlantId = requestedPlant['id_planta'].toString();
            } else {
              // Default: primera planta
              _selectedPlantId = _plants.first['id_planta'].toString();
            }

            _loadData();
          } else {
            _isLoading = false;
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading plants: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadData() async {
    if (_selectedPlantId == null) return;

    setState(() => _isLoading = true);
    try {
      final access =
          await SupabaseService().getPlantAccessControlList(_selectedPlantId!);
      final services =
          await SupabaseService().getPlantActiveServices(_selectedPlantId!);

      if (mounted) {
        setState(() {
          _accessControlList = access;
          _activeServices = services;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading plant details: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      selectedIndex: 5, // Highlight "Plantas"
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 32),
            _buildKPIs(),
            const SizedBox(height: 32),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Panel: Access Control (35%)
                  Expanded(
                    flex: 35,
                    child: _buildAccessControlPanel(),
                  ),
                  const SizedBox(width: 24),
                  // Right Panel: Active Services (65%)
                  Expanded(
                    flex: 65,
                    child: _buildActiveServicesPanel(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gestión de Planta',
              style: GoogleFonts.outfit(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: AppTheme.neonBlue,
                  size: 16,
                ),
                const SizedBox(width: 8),
                if (_plants.isEmpty)
                  Text(
                    'Cargando plantas...',
                    style: GoogleFonts.outfit(color: Colors.white54),
                  )
                else
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedPlantId,
                      dropdownColor: AppTheme.surfaceDark,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.8),
                      ),
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppTheme.neonBlue,
                      ),
                      items: _plants.map((plant) {
                        return DropdownMenuItem<String>(
                          value: plant['id_planta'].toString(),
                          child: Text(plant['nombre_planta']),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        if (newValue != null) {
                          setState(() {
                            _selectedPlantId = newValue;
                            _loadData();
                          });
                        }
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
        GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          borderRadius: 20,
          color: AppTheme.neonGreen.withValues(alpha: 0.1),
          border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: AppTheme.neonGreen,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Operación Normal',
                style: GoogleFonts.outfit(
                  color: AppTheme.neonGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKPIs() {
    return const Row(
      children: [
        _KPICard(
          title: 'Servicios Solicitados',
          value: '12',
          icon: Icons.assignment,
          color: AppTheme.neonBlue,
        ),
        SizedBox(width: 24),
        _KPICard(
          title: 'En Curso',
          value: '4',
          icon: Icons.directions_bus,
          color: AppTheme.neonGreen,
          isPulsing: true,
        ),
        SizedBox(width: 24),
        _KPICard(
          title: 'Completados',
          value: '8',
          icon: Icons.assignment_turned_in,
          color: Colors.white,
        ),
      ],
    );
  }

  Widget _buildAccessControlPanel() {
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.block, color: AppTheme.errorRed, size: 20),
              const SizedBox(width: 12),
              Text(
                'Prohibición de Ingreso',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.errorRed),
                  )
                : ListView.separated(
                    itemCount: _accessControlList.length,
                    separatorBuilder: (context, index) =>
                        const Divider(color: Colors.white10),
                    itemBuilder: (context, index) {
                      final item = _accessControlList[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor:
                              AppTheme.errorRed.withValues(alpha: 0.1),
                          child: Text(
                            item['name'].substring(0, 1),
                            style: GoogleFonts.outfit(
                              color: AppTheme.errorRed,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          item['name'],
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['role'],
                              style: GoogleFonts.outfit(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.errorRed.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color:
                                      AppTheme.errorRed.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                item['reason'],
                                style: GoogleFonts.outfit(
                                  color: AppTheme.errorRed,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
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
    );
  }

  Widget _buildActiveServicesPanel() {
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.timeline,
                    color: AppTheme.neonBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Servicios Activos',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.neonBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_activeServices.length} En Curso',
                  style: GoogleFonts.outfit(
                    color: AppTheme.neonBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.neonBlue),
                  )
                : ListView.separated(
                    itemCount: _activeServices.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final service = _activeServices[index];
                      return _ServiceCard(service: service);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _KPICard extends StatelessWidget {
  const _KPICard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.isPulsing = false,
  });
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isPulsing;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassContainer(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            )
                .animate(
                  onPlay: (controller) =>
                      isPulsing ? controller.repeat(reverse: true) : null,
                )
                .scale(
                  begin: const Offset(1, 1),
                  end: isPulsing ? const Offset(1.1, 1.1) : const Offset(1, 1),
                  duration: 1.seconds,
                ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 28,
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
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});
  final Map<String, dynamic> service;

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    switch (service['status']) {
      case 'En Ruta':
        statusColor = AppTheme.neonBlue;
      case 'En Planta':
        statusColor = AppTheme.neonGreen;
      case 'Retrasado':
        statusColor = AppTheme.accentOrange;
      default:
        statusColor = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          // Status Indicator
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withValues(alpha: 0.5),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      service['crew'],
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        service['status'],
                        style: GoogleFonts.outfit(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.person,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      service['driver'],
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      Icons.directions_car,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      service['vehicle'],
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: (service['progress'] as num).toDouble(),
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
