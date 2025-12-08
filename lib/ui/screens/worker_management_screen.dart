import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
import 'package:crew_management/ui/widgets/worker_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

class WorkerManagementScreen extends StatefulWidget {
  const WorkerManagementScreen({super.key});

  @override
  State<WorkerManagementScreen> createState() => _WorkerManagementScreenState();
}

class _WorkerManagementScreenState extends State<WorkerManagementScreen> {
  List<Map<String, dynamic>> _workers = [];
  List<Map<String, dynamic>> _filteredWorkers = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadWorkers();
    _searchController.addListener(_filterWorkers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWorkers() async {
    setState(() => _isLoading = true);
    try {
      final workers = await SupabaseService().getWorkers();
      if (mounted) {
        setState(() {
          _workers = workers;
          _filteredWorkers = workers;
          _isLoading = false;
        });
        _filterWorkers(); // Re-aplicar filtro si existe
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error cargando trabajadores: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  void _filterWorkers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredWorkers = _workers.where((worker) {
        final name =
            '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}'
                .toLowerCase();
        final role = (worker['tb_cargo']?['nombre_cargo'] ?? '')
            .toString()
            .toLowerCase();
        return name.contains(query) || role.contains(query);
      }).toList();
    });
  }

  Future<void> _showWorkerForm({Map<String, dynamic>? worker}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => WorkerFormDialog(worker: worker),
    );

    if (result ?? false) {
      _loadWorkers(); // Recargar si hubo cambios
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      selectedIndex: 3,
      child: Padding(
        padding: const EdgeInsets.all(32),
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
                      'Gestión de Trabajadores',
                      style: GoogleFonts.outfit(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Administra el personal y sus estados',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _showWorkerForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.neonBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                    shadowColor: AppTheme.neonBlue.withValues(alpha: 0.5),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(
                    'Nuevo Trabajador',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Barra de Búsqueda
            GlassContainer(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              borderRadius: 12,
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.outfit(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre o cargo...',
                  hintStyle: GoogleFonts.outfit(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppTheme.neonBlue),
                    )
                  : _filteredWorkers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person_off_rounded,
                                size: 64,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No se encontraron trabajadores',
                                style: GoogleFonts.outfit(
                                  fontSize: 18,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _filteredWorkers.length,
                          padding: const EdgeInsets.only(bottom: 20),
                          itemBuilder: (context, index) {
                            final worker = _filteredWorkers[index];
                            final fullName =
                                '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}';
                            final role = worker['tb_cargo']?['nombre_cargo'] ??
                                'Sin Cargo';
                            final comuna = worker['tb_comunas']
                                    ?['nombre_comuna'] ??
                                'Sin Ubicación';
                            final status = worker['id_estado_trabajador'] == 1
                                ? 'Activo'
                                : 'Inactivo';
                            final isActivo = status == 'Activo';

                            return GlassContainer(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: AppTheme.neonBlue
                                        .withValues(alpha: 0.1),
                                    child: Text(
                                      (worker['nombres_trabajador'] as String)
                                          .substring(0, 1),
                                      style: GoogleFonts.outfit(
                                        color: AppTheme.neonBlue,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          fullName,
                                          style: GoogleFonts.outfit(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textWhite,
                                          ),
                                        ),
                                        Text(
                                          '$role • $comuna',
                                          style: GoogleFonts.outfit(
                                            fontSize: 14,
                                            color: AppTheme.textGrey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isActivo
                                          ? AppTheme.neonGreen
                                              .withValues(alpha: 0.1)
                                          : AppTheme.textGrey
                                              .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isActivo
                                            ? AppTheme.neonGreen
                                                .withValues(alpha: 0.3)
                                            : AppTheme.textGrey
                                                .withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Text(
                                      status,
                                      style: GoogleFonts.outfit(
                                        color: isActivo
                                            ? AppTheme.neonGreen
                                            : AppTheme.textGrey,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_rounded,
                                      color: AppTheme.textGrey,
                                    ),
                                    onPressed: () =>
                                        _showWorkerForm(worker: worker),
                                  ),
                                ],
                              ),
                            )
                                .animate()
                                .fadeIn(
                                  duration: 400.ms,
                                  delay: (50 * index).ms,
                                )
                                .slideY(begin: 0.1, end: 0);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
