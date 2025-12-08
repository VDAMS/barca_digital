import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/screens/smart_crew_creator_screen.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

class ShiftConfigurationScreen extends StatefulWidget {
  const ShiftConfigurationScreen({super.key, this.initialDate});
  final DateTime? initialDate;

  @override
  State<ShiftConfigurationScreen> createState() =>
      _ShiftConfigurationScreenState();
}

class _ShiftConfigurationScreenState extends State<ShiftConfigurationScreen> {
  late DateTime _selectedDate;
  TimeOfDay? _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  bool _isNightShift = false;
  String? _selectedPlantId;
  List<Map<String, dynamic>> _plants = [];
  // bool _isLoadingPlants = true;

  // Contadores de Recursos
  int _driverCount = 1;
  int _supervisorCount = 1;
  int _operatorCount = 2;
  int _helperCount = 1;

  @override
  void initState() {
    super.initState();
    _initializeDefaultShift();
    _loadPlants();
  }

  void _initializeDefaultShift() {
    final now = DateTime.now();

    // Si la hora actual es después de las 20:00, sugerir mañana 08:00
    if (now.hour >= 20) {
      _selectedDate = now.add(const Duration(days: 1));
      _selectedTime = const TimeOfDay(hour: 8, minute: 0);
      _isNightShift = false;
    }
    // Si la hora actual es antes de las 08:00, sugerir hoy 08:00
    else if (now.hour < 8) {
      _selectedDate = now;
      _selectedTime = const TimeOfDay(hour: 8, minute: 0);
      _isNightShift = false;
    }
    // Si estamos en horario laboral (08:00 - 20:00), sugerir próximo turno (20:00 hoy)
    else {
      _selectedDate = now;
      _selectedTime = const TimeOfDay(hour: 20, minute: 0);
      _isNightShift = true;
    }

    // Override si viene fecha inicial externa
    if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!;
    }
  }

  Future<void> _loadPlants() async {
    try {
      final plants = await SupabaseService().getPlants();
      if (mounted) {
        setState(() {
          _plants = plants;
          // _isLoadingPlants = false;
        });
      }
    } catch (e) {
      // Manejar error
      // if (mounted) setState(() => _isLoadingPlants = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      selectedIndex: 1, // Pestaña de Planificación
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 500;

                return GlassContainer(
                  padding: EdgeInsets.all(isMobile ? 20 : 32),
                  borderRadius: 24,
                  color: Theme.of(context).cardColor.withValues(alpha: 0.8),
                  border: Border.all(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.neonBlue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.neonBlue.withValues(alpha: 0.3),
                              ),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              color: AppTheme.neonBlue,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Configuración del Turno',
                                  style: GoogleFonts.outfit(
                                    fontSize: isMobile ? 20 : 24,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                Text(
                                  'Paso 1 de 2: Define los requerimientos',
                                  style: GoogleFonts.outfit(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.6),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // 1. Fecha y Hora (Simplificado con Chips)
                      if (isMobile)
                        Column(
                          children: [
                            _buildDateField(context),
                            const SizedBox(height: 16),
                            _buildTimeField(context),
                          ],
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildDateField(context)),
                            const SizedBox(width: 16),
                            Expanded(child: _buildTimeField(context)),
                          ],
                        ),
                      const SizedBox(height: 32),

                      // 2. Selección de Planta
                      Text(
                        'Planta / Ubicación',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedPlantId,
                        items: _plants.map((plant) {
                          return DropdownMenuItem(
                            value: plant['id_planta'].toString(),
                            child: Text(
                              plant['nombre_planta'] ?? 'Sin Nombre',
                              style: GoogleFonts.outfit(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _selectedPlantId = val),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.factory,
                            color: AppTheme.textGrey,
                          ),
                          hintText: 'Selecciona una planta',
                          hintStyle:
                              GoogleFonts.outfit(color: AppTheme.textGrey),
                          filled: true,
                          fillColor: Theme.of(context)
                              .colorScheme
                              .surface
                              .withValues(alpha: 0.5),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppTheme.textGrey.withValues(alpha: 0.2),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppTheme.textGrey.withValues(alpha: 0.2),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppTheme.neonBlue,
                              width: 2,
                            ),
                          ),
                        ),
                        dropdownColor: Theme.of(context).colorScheme.surface,
                        style: GoogleFonts.outfit(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // 3. Recursos
                      Text(
                        'Recursos Necesarios',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (isMobile)
                        Column(
                          children: [
                            _ResourceCounter(
                              label: 'Conductores',
                              count: _driverCount,
                              min: 1,
                              max: 1,
                              onChanged: (val) =>
                                  setState(() => _driverCount = val),
                            ),
                            const SizedBox(height: 16),
                            _ResourceCounter(
                              label: 'Supervisores',
                              count: _supervisorCount,
                              min: 1,
                              max: 1,
                              onChanged: (val) =>
                                  setState(() => _supervisorCount = val),
                            ),
                            const SizedBox(height: 16),
                            _ResourceCounter(
                              label: 'Operarios',
                              count: _operatorCount,
                              min: 1,
                              max: 12,
                              onChanged: (val) =>
                                  setState(() => _operatorCount = val),
                            ),
                            const SizedBox(height: 16),
                            _ResourceCounter(
                              label: 'Ayudantes',
                              count: _helperCount,
                              min: 1,
                              max: 3,
                              onChanged: (val) =>
                                  setState(() => _helperCount = val),
                            ),
                          ],
                        )
                      else
                        Column(
                          children: [
                            Row(
                              children: [
                                _ResourceCounter(
                                  label: 'Conductores',
                                  count: _driverCount,
                                  min: 1,
                                  max: 1,
                                  onChanged: (val) =>
                                      setState(() => _driverCount = val),
                                ),
                                const SizedBox(width: 16),
                                _ResourceCounter(
                                  label: 'Supervisores',
                                  count: _supervisorCount,
                                  min: 1,
                                  max: 1,
                                  onChanged: (val) => setState(
                                    () => _supervisorCount = val,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _ResourceCounter(
                                  label: 'Operarios',
                                  count: _operatorCount,
                                  min: 1,
                                  max: 12,
                                  onChanged: (val) =>
                                      setState(() => _operatorCount = val),
                                ),
                                const SizedBox(width: 16),
                                _ResourceCounter(
                                  label: 'Ayudantes',
                                  count: _helperCount,
                                  min: 1,
                                  max: 3,
                                  onChanged: (val) =>
                                      setState(() => _helperCount = val),
                                ),
                              ],
                            ),
                          ],
                        ),

                      const SizedBox(height: 40),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _selectedPlantId == null ||
                                  _selectedTime == null
                              ? null
                              : () {
                                  // Validar que la fecha/hora no sea en el pasado
                                  final now = DateTime.now();
                                  final shiftStart = DateTime(
                                    _selectedDate.year,
                                    _selectedDate.month,
                                    _selectedDate.day,
                                    _selectedTime!.hour,
                                    _selectedTime!.minute,
                                  );

                                  if (shiftStart.isBefore(now)) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          '🚫 Error: No puedes crear cuadrillas con fecha u hora en el pasado.',
                                        ),
                                        backgroundColor: AppTheme.errorRed,
                                        duration: Duration(seconds: 3),
                                      ),
                                    );
                                    return;
                                  }

                                  // Detectar SPOT (< 24h)
                                  final diff = shiftStart.difference(now);
                                  final isSpot = diff.inHours < 24;

                                  if (isSpot) {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        backgroundColor: AppTheme.surfaceDark,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          side: const BorderSide(
                                            color: AppTheme.errorRed,
                                            width: 2,
                                          ),
                                        ), // Borde rojo de alerta
                                        title: Column(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(16),
                                              decoration: BoxDecoration(
                                                color: AppTheme.errorRed
                                                    .withValues(alpha: 0.1),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.warning_amber_rounded,
                                                color: AppTheme.errorRed,
                                                size: 48,
                                              ), // Icono más grande
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              '¡Atención! Turno SPOT',
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.outfit(
                                                fontSize: 22,
                                                color: AppTheme.errorRed,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Estás programando un servicio con menos de 24 horas de anticipación.',
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.outfit(
                                                fontSize: 16,
                                                color: AppTheme.textWhite,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: AppTheme.backgroundDark,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: AppTheme.textGrey
                                                      .withValues(
                                                    alpha: 0.2,
                                                  ),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons.info_outline_rounded,
                                                    color: AppTheme.neonBlue,
                                                    size: 20,
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Text(
                                                      'El sistema activará la búsqueda prioritaria de personal cercano.',
                                                      style: GoogleFonts.outfit(
                                                        color:
                                                            AppTheme.textGrey,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: Text(
                                              'Corregir Hora',
                                              style: GoogleFonts.outfit(
                                                color: AppTheme.textGrey,
                                              ),
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () {
                                              Navigator.pop(
                                                context,
                                              ); // Cerrar diálogo
                                              _navigateToCrewCreator(
                                                isSpot: true,
                                              );
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppTheme.errorRed,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 24,
                                                vertical: 12,
                                              ),
                                            ),
                                            child: Text(
                                              'Confirmar SPOT',
                                              style: GoogleFonts.outfit(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                        actionsAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                      ),
                                    );
                                  } else {
                                    _navigateToCrewCreator(isSpot: false);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.neonBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                            shadowColor:
                                AppTheme.neonBlue.withValues(alpha: 0.5),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: Text(
                            'Siguiente: Armar Cuadrilla',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .slideY(begin: 0.1, end: 0, curve: Curves.easeOutBack),
        ),
      ),
    );
  }

  Widget _buildDateField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fecha',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w600,
            color: AppTheme.textWhite,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _selectedDate,
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
              locale: const Locale('es', 'ES'),
              builder: (context, child) {
                return Theme(
                  data: AppTheme.darkTheme.copyWith(
                    colorScheme: const ColorScheme.dark(
                      primary: AppTheme.neonBlue,
                      onPrimary: Colors.white,
                      surface: AppTheme.surfaceDark,
                      onSurface: AppTheme.textWhite,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setState(() => _selectedDate = picked);
            }
          },
          child: GlassContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: 12,
            color: AppTheme.backgroundDark.withValues(alpha: 0.5),
            border: Border.all(color: AppTheme.textGrey.withValues(alpha: 0.2)),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  color: AppTheme.neonBlue,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    color: AppTheme.textWhite,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeField(BuildContext context) {
    // Determinar icono y texto según la hora seleccionada
    var statusIcon = Icons.access_time;
    var statusColor = AppTheme.textWhite;
    var statusText = '';

    if (_selectedTime != null) {
      if (!_isNightShift && _selectedTime!.hour == 8) {
        statusIcon = Icons.wb_sunny;
        statusColor = AppTheme.neonBlue;
        statusText = 'Turno Día';
      } else if (_isNightShift && _selectedTime!.hour == 20) {
        statusIcon = Icons.nightlight_round;
        statusColor = AppTheme.neonBlue;
        statusText = 'Turno Noche';
      } else {
        statusIcon = Icons.flash_on_rounded;
        statusColor = AppTheme.neonOrange;
        statusText = 'Horario SPOT';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hora Inicio',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w600,
            color: AppTheme.textWhite,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: _selectedTime ?? TimeOfDay.now(),
              builder: (context, child) {
                return Theme(
                  data: AppTheme.darkTheme.copyWith(
                    colorScheme: const ColorScheme.dark(
                      primary: AppTheme.neonBlue,
                      onPrimary: Colors.white,
                      surface: AppTheme.surfaceDark,
                      onSurface: AppTheme.textWhite,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setState(() {
                _selectedTime = picked;
                // Auto-detect Diurno/Nocturno based on standard times
                if (picked.hour == 8 && picked.minute == 0) {
                  _isNightShift = false;
                } else if (picked.hour == 20 && picked.minute == 0) {
                  _isNightShift = true;
                } else {
                  _isNightShift = false;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '⚡ Hora personalizada. Se verificará si es SPOT (<24h).',
                      ),
                      backgroundColor: AppTheme.neonOrange,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              });
            }
          },
          child: GlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            borderRadius: 12,
            color: AppTheme.backgroundDark.withValues(alpha: 0.5),
            border: Border.all(color: AppTheme.textGrey.withValues(alpha: 0.2)),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time,
                  color: AppTheme.textGrey,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  _selectedTime?.format(context) ?? '--:--',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    color: AppTheme.textWhite,
                  ),
                ),
                const Spacer(),
                if (_selectedTime != null) ...[
                  Container(
                    width: 1,
                    height: 24,
                    color: AppTheme.textGrey.withValues(alpha: 0.2),
                  ),
                  const SizedBox(width: 12),
                  Icon(statusIcon, color: statusColor, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    statusText,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _navigateToCrewCreator({required bool isSpot}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SmartCrewCreatorScreen(
          shiftConfig: {
            'plantId': _selectedPlantId,
            'date': _selectedDate,
            'time': _selectedTime!.format(context),
            'isNightShift': _isNightShift,
            'drivers': _driverCount,
            'supervisors': _supervisorCount,
            'operators': _operatorCount,
            'helpers': _helperCount,
            'isSpot': isSpot, // Pass explicit flag
          },
        ),
      ),
    );
  }
}

class _ResourceCounter extends StatelessWidget {
  const _ResourceCounter({
    required this.label,
    required this.count,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
  });
  final String label;
  final int count;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: 12,
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
        border: Border.all(color: AppTheme.textGrey.withValues(alpha: 0.1)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CounterButton(
                  icon: Icons.remove,
                  onTap: () {
                    if (count > min) onChanged(count - 1);
                  },
                ),
                Text(
                  count.toString(),
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                _CounterButton(
                  icon: Icons.add,
                  onTap: () {
                    if (count < max) onChanged(count + 1);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.neonBlue.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.neonBlue.withValues(alpha: 0.1),
              blurRadius: 4,
            ),
          ],
        ),
        child: Icon(icon, size: 16, color: AppTheme.neonBlue),
      ),
    );
  }
}
