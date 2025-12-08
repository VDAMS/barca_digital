import 'package:crew_management/services/supabase_service.dart';
// import 'dart:convert';
// import 'dart:typed_data'; // For CSV export if needed
// import 'dart:html' as html; // Web specific for download

import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/screens/crew_management_modern_screen.dart';
import 'package:crew_management/ui/screens/shift_configuration_screen.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
// import 'package:crew_management/ui/widgets/view_toggle_button.dart';

// --- MODELS ---
class Service {
  Service({
    required this.id,
    required this.title,
    required this.client,
    required this.plant,
    required this.date,
    required this.shift,
    required this.startTime,
    required this.status,
    required this.assignedWorkers,
    required this.totalWorkers,
    this.assignedCrewId,
  });
  final String id;
  final String title;
  final String client;
  final String plant;
  DateTime date;
  final String shift; // 'dia', 'noche', 'spot'
  final String startTime;
  final String status; // 'pending', 'assigned', 'completed'
  final int assignedWorkers;
  final int totalWorkers;
  final dynamic assignedCrewId;
}

class ShiftCalendarScreen extends StatefulWidget {
  const ShiftCalendarScreen({super.key});

  @override
  State<ShiftCalendarScreen> createState() => _ShiftCalendarScreenState();
}

class _ShiftCalendarScreenState extends State<ShiftCalendarScreen> {
  DateTime _currentDate = DateTime.now();
  List<Service> _services = [];
  bool _isLoading = true;

  // Filters
  String _searchQuery = '';
  String _selectedPlant = 'Todas las plantas'; // New Plant Filter
  String _selectedStatus = 'Todos los estados';

  // View State
  final bool _isMonthlyView = true;
  bool _isCopyMode = false; // New state for Drag-to-Copy

  @override
  void initState() {
    super.initState();
    _loadShifts();
  }

  Future<void> _loadShifts() async {
    setState(() => _isLoading = true);
    try {
      final rawShifts = await SupabaseService().getShifts();

      final mappedServices = <Service>[];

      for (final s in rawShifts) {
        final dateStr = s['fecha_inicio'] as String;
        final date = DateTime.parse(dateStr);

        final crew = s['tb_cuadrillas'] ?? {};
        final servicesList = crew['tb_servicios'] as List?;
        final firstService = (servicesList != null && servicesList.isNotEmpty)
            ? servicesList[0]
            : {};

        final plant = firstService['tb_planta'] ?? {};
        final plantName = plant['nombre_planta'] ?? 'Sin Planta';

        final isSpot = crew['es_spot'] ?? false;
        final serviceName = firstService['nombre_servicio'] ??
            (isSpot ? 'Servicio SPOT' : 'Servicio General');

        // Workers info
        final workersList = s['tb_turno_trabajador'] as List? ?? [];
        final assignedCount = workersList.length;
        const totalRequired = 4; // Default standard crew size

        // Shift determination
        final hour = date.hour;
        final shiftType =
            isSpot ? 'spot' : (hour >= 20 || hour < 6 ? 'noche' : 'dia');

        final status = s['estado_turno'] ?? (isSpot ? 'pending' : 'assigned');

        mappedServices.add(
          Service(
            id: s['id_turno'].toString(),
            title: serviceName,
            client: 'Cliente', // Placeholder if not in DB
            plant: plantName,
            date: date,
            shift: shiftType,
            startTime: DateFormat('HH:mm').format(date),
            status: status == 'Pendiente'
                ? 'pending'
                : 'assigned', // Normalize status
            assignedWorkers: assignedCount,
            totalWorkers: totalRequired,
            assignedCrewId: crew['id_cuadrilla'],
          ),
        );
      }

      if (mounted) {
        setState(() {
          _services = mappedServices;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading shifts: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- EXPORTS ---
  Future<void> _exportPDF() async {
    final pdf = pw.Document();

    final font = await PdfGoogleFonts.outfitRegular();
    final fontBold = await PdfGoogleFonts.outfitBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Planificación - Barca Digital',
                  style: pw.TextStyle(font: fontBold, fontSize: 24),
                ),
                pw.Text(
                  DateFormat('MMMM yyyy', 'es_ES')
                      .format(_currentDate)
                      .toUpperCase(),
                  style: pw.TextStyle(font: font, fontSize: 18),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            headers: [
              'Fecha',
              'Servicio',
              'Planta',
              'Turno',
              'Estado',
              'Personal',
            ],
            data: _getFilteredServices()
                .map(
                  (s) => [
                    DateFormat('yyyy-MM-dd').format(s.date),
                    s.title,
                    s.plant,
                    s.shift.toUpperCase(),
                    s.status.toUpperCase(),
                    '${s.assignedWorkers}/${s.totalWorkers}',
                  ],
                )
                .toList(),
            headerStyle:
                pw.TextStyle(font: fontBold, fontWeight: pw.FontWeight.bold),
            cellStyle: pw.TextStyle(font: font),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.center,
              4: pw.Alignment.center,
              5: pw.Alignment.center,
            },
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  Future<void> _exportCSV() async {
    /*
    final services = _getFilteredServices();
    String csv = 'Fecha,Servicio,Planta,Turno,Estado,Personal\n';
    for (var s in services) {
      csv += '${DateFormat('yyyy-MM-dd').format(s.date)},${s.title},${s.plant},${s.shift},${s.status},${s.assignedWorkers}/${s.totalWorkers}\n';
    }

    final bytes = utf8.encode(csv);
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute("download", "planificacion_${DateFormat('yyyy_MM').format(_currentDate)}.csv")
      ..click();
    html.Url.revokeObjectUrl(url);
    */
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CSV descargado (Simulado)')),
    );
  }

  // --- DRAG & DROP LOGIC ---
  Future<void> _handleDrop(
    Service service,
    DateTime targetDate, {
    bool? isDuplicate,
  }) async {
    final shouldDuplicate =
        isDuplicate ?? _isCopyMode; // Use state if not forced
    print(
      'DEBUG: _handleDrop called. _isCopyMode: $_isCopyMode, isDuplicate arg: $isDuplicate, shouldDuplicate: $shouldDuplicate',
    );
    print('DEBUG: Service Date: ${service.date}, Target Date: $targetDate');

    // Prevent drop on same day if moving
    if (!shouldDuplicate &&
        service.date.year == targetDate.year &&
        service.date.month == targetDate.month &&
        service.date.day == targetDate.day) {
      print('DEBUG: Same day move prevented.');
      return;
    }

    setState(() {
      _isLoading = true;
    });
    try {
      if (shouldDuplicate) {
        await SupabaseService().duplicateCrew(service.id, targetDate);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cuadrilla duplicada con éxito'),
              backgroundColor: AppTheme.neonGreen,
            ),
          );
        }
      } else {
        await SupabaseService().updateShiftDate(service.id, targetDate);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Turno reprogramado')),
        );
      }

      await _loadShifts(); // Reload to sync
    } catch (e) {
      if (mounted) {
        if (e.toString().contains('HU001_ERROR:')) {
          _showValidationErrorDialog(context, e.toString());
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
      setState(() => _isLoading = false);
    }
  }

  void _showValidationErrorDialog(BuildContext context, String errorMessage) {
    // Extract names from error message "Exception: HU001_ERROR:Name1, Name2"
    final cleanMessage = errorMessage
        .replaceAll('Exception: ', '')
        .replaceAll('HU001_ERROR:', '');
    final workers = cleanMessage.split(',').map((e) => e.trim()).toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.errorRed,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Cuadrilla no válida',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Los siguientes trabajadores exceden el límite de 4 turnos semanales o ya están asignados:',
                style: GoogleFonts.outfit(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: Column(
                    children: workers
                        .map(
                          (w) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppTheme.errorRed.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.person_off,
                                  color: AppTheme.errorRed,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    w,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Entendido',
              style: GoogleFonts.outfit(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  List<DateTime> _getDaysInMonth(DateTime date) {
    final firstDay = DateTime(date.year, date.month);
    // Align to Monday
    var current = firstDay;
    while (current.weekday != DateTime.monday) {
      current = current.subtract(const Duration(days: 1));
    }

    final days = <DateTime>[];
    // 6 weeks grid (42 days)
    for (var i = 0; i < 42; i++) {
      days.add(current);
      current = current.add(const Duration(days: 1));
    }
    return days;
  }

  List<String> _getUniquePlants() {
    final plants = _services.map((s) => s.plant).toSet().toList();
    plants.sort();
    return ['Todas las plantas', ...plants];
  }

  List<Service> _getFilteredServices() {
    return _services.where((s) {
      // Filter Logic
      final matchesSearch = _searchQuery.isEmpty ||
          s.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.plant.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesPlant =
          _selectedPlant == 'Todas las plantas' || s.plant == _selectedPlant;

      final matchesStatus = _selectedStatus == 'Todos los estados' ||
          (_selectedStatus == 'Completados' && s.status == 'completed') ||
          (_selectedStatus == 'Pendientes' && s.status == 'pending');

      // Since we are filtering the whole list for stats/export, we don't check date here
      return matchesSearch && matchesPlant && matchesStatus;
    }).toList();
  }

  List<Service> _getServicesForDay(DateTime date) {
    return _getFilteredServices().where((s) {
      return s.date.year == date.year &&
          s.date.month == date.month &&
          s.date.day == date.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final days = _getDaysInMonth(_currentDate);
    final daysOfWeek = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];

    final filteredServices = _getFilteredServices();
    // Metrics
    final totalServices = filteredServices.length;
    final assignedServices =
        filteredServices.where((s) => s.status == 'assigned').length;
    final pendingServices =
        filteredServices.where((s) => s.status == 'pending').length;

    return MainLayout(
      selectedIndex: 1, // Planificación
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        body: Column(
          children: [
            const SizedBox(height: 16),
            // --- 1. HEADER ROW ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Planificación Mensual',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Vista completa de servicios y cuadrillas',
                        style: GoogleFonts.outfit(
                          color: Colors.white54,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.repeat),
                        label: const Text('Plantilla Recurrente'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.neonBlue,
                          side: const BorderSide(color: AppTheme.neonBlue),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ShiftConfigurationScreen(),
                            ),
                          ).then((_) => _loadShifts());
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Nuevo Servicio'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.neonBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // --- 2. METRICS ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      'Total Servicios',
                      '$totalServices',
                      Icons.calendar_today,
                      AppTheme.neonBlue,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildMetricCard(
                      'Asignados',
                      '$assignedServices',
                      Icons.check_circle_outline,
                      AppTheme.neonGreen,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildMetricCard(
                      'Pendientes',
                      '$pendingServices',
                      Icons.warning_amber_rounded,
                      AppTheme.neonOrange,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildMetricCard(
                      'Completados',
                      '0',
                      Icons.show_chart,
                      Colors.purpleAccent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // --- 3. TOOLBAR (REACT STYLE) ---
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B), // Slate 800
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                  // Date Nav
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: Colors.white70),
                    onPressed: () => setState(
                      () => _currentDate =
                          DateTime(_currentDate.year, _currentDate.month - 1),
                    ),
                    tooltip: 'Mes Anterior',
                  ),
                  SizedBox(
                    width: 140,
                    child: Text(
                      DateFormat('MMMM yyyy', 'es_ES')
                          .format(_currentDate)
                          .toUpperCase(),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon:
                        const Icon(Icons.chevron_right, color: Colors.white70),
                    onPressed: () => setState(
                      () => _currentDate =
                          DateTime(_currentDate.year, _currentDate.month + 1),
                    ),
                    tooltip: 'Mes Siguiente',
                  ),

                  // Separator
                  Container(
                    height: 24,
                    width: 1,
                    color: Colors.white24,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                  ),

                  // "Hoy" Button
                  ElevatedButton(
                    onPressed: () =>
                        setState(() => _currentDate = DateTime.now()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonBlue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      minimumSize: const Size(0, 32),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Hoy',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),

                  // Separator
                  Container(
                    height: 24,
                    width: 1,
                    color: Colors.white24,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                  ),

                  // View Toggle
                  // Copy Mode Toggle (Factorial Style)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _isCopyMode
                          ? AppTheme.neonGreen.withOpacity(0.1)
                          : Colors.black26,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _isCopyMode
                            ? AppTheme.neonGreen
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.copy_all,
                          color:
                              _isCopyMode ? AppTheme.neonGreen : Colors.white54,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Modo Copia',
                          style: GoogleFonts.outfit(
                            color: _isCopyMode
                                ? AppTheme.neonGreen
                                : Colors.white54,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Switch(
                          value: _isCopyMode,
                          activeThumbColor: AppTheme.neonGreen,
                          onChanged: (val) => setState(() => _isCopyMode = val),
                        ),
                      ],
                    ),
                  ),

                  // Separator
                  Container(
                    height: 24,
                    width: 1,
                    color: Colors.white24,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                  ),

                  // Search Bar
                  Expanded(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.black12,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: TextField(
                        style:
                            const TextStyle(color: Colors.white, fontSize: 13),
                        onChanged: (val) => setState(() => _searchQuery = val),
                        decoration: const InputDecoration(
                          hintText: 'Buscar servicio...',
                          hintStyle: TextStyle(
                            color: Colors.white38,
                            fontSize: 13,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.white38,
                            size: 18,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            vertical: 10,
                          ), // Center vertically
                          isDense: true,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Filters (Functional)
                  _buildDropdownFilter(
                    value: _selectedPlant,
                    items: _getUniquePlants(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedPlant = val);
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildDropdownFilter(
                    value: _selectedStatus,
                    items: ['Todos los estados', 'Pendientes', 'Completados'],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedStatus = val);
                      }
                    },
                  ),

                  // Separator
                  Container(
                    height: 24,
                    width: 1,
                    color: Colors.white24,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                  ),

                  // Actions
                  IconButton(
                    icon: const Icon(
                      Icons.table_chart_outlined,
                      color: Colors.white70,
                      size: 20,
                    ),
                    onPressed: _exportCSV,
                    tooltip: 'Exportar Excel (CSV)',
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: Colors.white70,
                      size: 20,
                    ),
                    onPressed: _exportPDF,
                    tooltip: 'Exportar PDF',
                  ),

                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.neonGreen,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.groups,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const CrewManagementModernScreen(),
                          ),
                        );
                      },
                      tooltip: 'Administrar Cuadrillas',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // --- 4. MAIN CONTENT ---
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // CALENDAR GRID
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          // Days Header
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: const BoxDecoration(
                              color: AppTheme.surfaceDark,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                            ),
                            child: Row(
                              children: daysOfWeek
                                  .map(
                                    (day) => Expanded(
                                      child: Text(
                                        day,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          color: Colors.white54,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                          // Grid
                          Expanded(
                            child: _isLoading
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: AppTheme.neonBlue,
                                    ),
                                  )
                                : ColoredBox(
                                    color: AppTheme.surfaceDark, // Fill bg
                                    child: GridView.builder(
                                      padding: const EdgeInsets.all(8),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 7,
                                        childAspectRatio:
                                            0.6, // Taller cells for better visibility
                                        crossAxisSpacing: 1,
                                        mainAxisSpacing: 1,
                                      ),
                                      itemCount: days.length,
                                      itemBuilder: (context, index) {
                                        final day = days[index];
                                        final isCurrentMonth =
                                            day.month == _currentDate.month;
                                        final isToday = day.year ==
                                                DateTime.now().year &&
                                            day.month == DateTime.now().month &&
                                            day.day == DateTime.now().day;
                                        final dayServices =
                                            _getServicesForDay(day);

                                        return DragTarget<Service>(
                                          onWillAcceptWithDetails: (data) =>
                                              true,
                                          onAcceptWithDetails: (service) =>
                                              _handleDrop(service.data, day),
                                          builder: (
                                            context,
                                            candidateData,
                                            rejectedData,
                                          ) {
                                            return _DayCell(
                                              date: day,
                                              isCurrentMonth: isCurrentMonth,
                                              isToday: isToday,
                                              services: dayServices,
                                              onServiceTap: (service) =>
                                                  _showServiceDetails(
                                                context,
                                                service,
                                              ),
                                              isDragTarget:
                                                  candidateData.isNotEmpty,
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ),
                          ),
                          // Legend
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              color: AppTheme.surfaceDark,
                              borderRadius: BorderRadius.vertical(
                                bottom: Radius.circular(12),
                              ),
                              border: Border(
                                top: BorderSide(color: Colors.white10),
                              ),
                            ),
                            child: Row(
                              children: [
                                _buildLegendItem(
                                  'Personal suficiente',
                                  AppTheme.neonGreen,
                                ),
                                const SizedBox(width: 16),
                                _buildLegendItem(
                                  'Personal justo',
                                  Colors.amber,
                                ),
                                const SizedBox(width: 16),
                                _buildLegendItem(
                                  'Falta personal',
                                  AppTheme.errorRed,
                                ),
                                const SizedBox(width: 16),
                                _buildLegendItem(
                                  'Turno Día',
                                  Colors.orange,
                                  icon: Icons.wb_sunny,
                                ),
                                const SizedBox(width: 16),
                                _buildLegendItem(
                                  'Turno Noche',
                                  Colors.blue,
                                  icon: Icons.nightlight_round,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    // RIGHT PANEL
                    SizedBox(
                      width: 300,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            // Availability Panel
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceDark,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.people_alt_outlined,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Panel de Disponibilidad',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _buildAvailabilityItem(
                                    'Personal Total',
                                    '20',
                                  ),
                                  const SizedBox(height: 8),
                                  _buildAvailabilityItem(
                                    'Disponibles Hoy',
                                    '14',
                                    valueColor: AppTheme.neonGreen,
                                  ),
                                  const SizedBox(height: 8),
                                  _buildAvailabilityItem(
                                    'Asignados Hoy',
                                    '6',
                                    valueColor: Colors.amber,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Auto-Fill Actions
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {},
                                icon: const Icon(Icons.flash_on),
                                label: const Text('Auto-llenar Mes'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.neonGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            // Notification Action
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  // Show Week Selection Logic
                                  showDialog(
                                    context: context,
                                    builder: (ctx) {
                                      // Generate weeks for current month
                                      final days =
                                          _getDaysInMonth(_currentDate);
                                      // Group into weeks (7 days chunks)
                                      final weeks = <List<DateTime>>[];
                                      for (var i = 0; i < days.length; i += 7) {
                                        weeks.add(days.sublist(i, i + 7));
                                      }

                                      return StatefulBuilder(
                                        builder: (context, setStateDialog) {
                                          return AlertDialog(
                                            backgroundColor:
                                                AppTheme.surfaceDark,
                                            title: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Notificar Planificación',
                                                  style: GoogleFonts.outfit(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 12,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: _selectedPlant ==
                                                            'Todas las plantas'
                                                        ? Colors.amber
                                                            .withOpacity(0.1)
                                                        : AppTheme.neonBlue
                                                            .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      8,
                                                    ),
                                                    border: Border.all(
                                                      color: _selectedPlant ==
                                                              'Todas las plantas'
                                                          ? Colors.amber
                                                              .withOpacity(0.5)
                                                          : AppTheme.neonBlue
                                                              .withOpacity(0.5),
                                                    ),
                                                  ),
                                                  child:
                                                      DropdownButtonHideUnderline(
                                                    child:
                                                        DropdownButton<String>(
                                                      value: _selectedPlant,
                                                      isExpanded: true,
                                                      dropdownColor:
                                                          AppTheme.surfaceDark,
                                                      icon: const Icon(
                                                        Icons.arrow_drop_down,
                                                        color: Colors.white70,
                                                      ),
                                                      style: GoogleFonts.outfit(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                      items: _getUniquePlants()
                                                          .map((plant) {
                                                        return DropdownMenuItem(
                                                          value: plant,
                                                          child: Text(
                                                            plant ==
                                                                    'Todas las plantas'
                                                                ? '⚠️ GLOBAL (Todas las plantas)'
                                                                : 'Planta: $plant',
                                                            style: TextStyle(
                                                              color: plant ==
                                                                      'Todas las plantas'
                                                                  ? Colors.amber
                                                                  : Colors
                                                                      .white,
                                                            ),
                                                          ),
                                                        );
                                                      }).toList(),
                                                      onChanged: (val) {
                                                        if (val != null) {
                                                          setStateDialog(
                                                            () =>
                                                                _selectedPlant =
                                                                    val,
                                                          );
                                                          // Also update parent state to reflect change in main UI?
                                                          // Optional: setState(() => _selectedPlant = val);
                                                        }
                                                      },
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            content: SizedBox(
                                              width: double.maxFinite,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      bottom: 12,
                                                    ),
                                                    child: Text(
                                                      'Selecciona la semana a reportar:',
                                                      style: GoogleFonts.outfit(
                                                        color: Colors.white70,
                                                      ),
                                                    ),
                                                  ),
                                                  Flexible(
                                                    child: ListView.separated(
                                                      shrinkWrap: true,
                                                      itemCount: weeks.length,
                                                      separatorBuilder:
                                                          (_, __) =>
                                                              const Divider(
                                                        color: Colors.white10,
                                                      ),
                                                      itemBuilder:
                                                          (ctx, index) {
                                                        final weekStart =
                                                            weeks[index].first;
                                                        final weekEnd =
                                                            weeks[index].last;
                                                        final isCurrentMonth =
                                                            weekStart.month ==
                                                                    _currentDate
                                                                        .month ||
                                                                weekEnd.month ==
                                                                    _currentDate
                                                                        .month;

                                                        if (!isCurrentMonth &&
                                                            index > 3) {
                                                          return const SizedBox
                                                              .shrink();
                                                        }

                                                        final dateStr =
                                                            '${weekStart.day}/${weekStart.month} - ${weekEnd.day}/${weekEnd.month}';

                                                        // Check if week is in the past
                                                        final now =
                                                            DateTime.now();
                                                        final isPast =
                                                            weekEnd.isBefore(
                                                          DateTime(
                                                            now.year,
                                                            now.month,
                                                            now.day,
                                                          ),
                                                        );

                                                        return ListTile(
                                                          contentPadding:
                                                              EdgeInsets.zero,
                                                          title: Text(
                                                            'Semana ${index + 1}',
                                                            style: GoogleFonts
                                                                .outfit(
                                                              color: isPast
                                                                  ? Colors
                                                                      .white38
                                                                  : Colors
                                                                      .white,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                          subtitle: Text(
                                                            isPast
                                                                ? '$dateStr (Pasada)'
                                                                : dateStr,
                                                            style: GoogleFonts
                                                                .outfit(
                                                              color: isPast
                                                                  ? Colors
                                                                      .white24
                                                                  : Colors
                                                                      .white70,
                                                            ),
                                                          ),
                                                          trailing:
                                                              ElevatedButton(
                                                            onPressed: isPast
                                                                ? null
                                                                : () async {
                                                                    Navigator
                                                                        .pop(
                                                                      ctx,
                                                                    );

                                                                    ScaffoldMessenger
                                                                        .of(
                                                                      context,
                                                                    ).showSnackBar(
                                                                      const SnackBar(
                                                                        content:
                                                                            Text('Iniciando envío de notificaciones...'),
                                                                        backgroundColor:
                                                                            Colors.blueAccent,
                                                                      ),
                                                                    );

                                                                    // Call Backend
                                                                    final count =
                                                                        await SupabaseService()
                                                                            .notifyWeeklyPlan(
                                                                      weeks[
                                                                          index],
                                                                      _selectedPlant,
                                                                    );

                                                                    if (context
                                                                        .mounted) {
                                                                      ScaffoldMessenger
                                                                          .of(
                                                                        context,
                                                                      ).hideCurrentSnackBar();
                                                                      ScaffoldMessenger
                                                                          .of(
                                                                        context,
                                                                      ).showSnackBar(
                                                                        SnackBar(
                                                                          content:
                                                                              Text('✅ Notificaciones enviadas: $count'),
                                                                          backgroundColor:
                                                                              const Color(0xFF25D366),
                                                                        ),
                                                                      );
                                                                    }
                                                                  },
                                                            style:
                                                                ElevatedButton
                                                                    .styleFrom(
                                                              backgroundColor: isPast
                                                                  ? Colors
                                                                      .white10
                                                                  : Colors
                                                                      .white10,
                                                              foregroundColor:
                                                                  Colors.white,
                                                              disabledBackgroundColor:
                                                                  Colors
                                                                      .black12,
                                                              disabledForegroundColor:
                                                                  Colors
                                                                      .white24,
                                                            ),
                                                            child: const Text(
                                                              'Enviar',
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: Text(
                                                  'Cancelar',
                                                  style: GoogleFonts.outfit(
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                                icon: const Icon(Icons.send_to_mobile),
                                label: const Text('Notificar Semana'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      const Color(0xFF25D366), // WhatsApp Green
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  if (_selectedPlant == 'Todas las plantas') {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Por favor selecciona una Planta específica para copiar la planificación.',
                                        ),
                                        backgroundColor: AppTheme.errorRed,
                                      ),
                                    );
                                    return;
                                  }

                                  // Confirmation Dialog
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      backgroundColor: AppTheme.surfaceDark,
                                      title: Text(
                                        '¿Copiar planificación de $_selectedPlant?',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      content: Text(
                                        'Se copiarán las cuadrillas del mes anterior al actual para esta planta.\n\n⚠️ Verifica que las fechas coincidan con la estructura de turnos.',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white70,
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: const Text('Cancelar'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.neonBlue,
                                          ),
                                          child: const Text('Copiar'),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirm ?? false) {
                                    // TODO: Call SupabaseService().copyMonth(...)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Copiando planificación... (Simulado)',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.copy),
                                label: const Text('Copiar Mes Anterior'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppTheme.neonBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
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

  void _showServiceDetails(BuildContext context, Service service) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: Text(
          service.title,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Planta: ${service.plant}',
              style: GoogleFonts.outfit(color: Colors.white70),
            ),
            Text(
              'Turno: ${service.shift.toUpperCase()}',
              style: GoogleFonts.outfit(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Text(
              'Trabajadores Asignados: ${service.assignedWorkers}/${service.totalWorkers}',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cerrar',
              style: GoogleFonts.outfit(color: AppTheme.textGrey),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              _handleDrop(
                service,
                service.date.add(const Duration(days: 1)),
                isDuplicate: true,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.neonBlue,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Duplicar (Mañana)'),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownFilter({
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Center(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            dropdownColor: AppTheme.surfaceDark,
            icon: const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white54,
              size: 16,
            ),
            style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
            items: items.map((item) {
              return DropdownMenuItem(value: item, child: Text(item));
            }).toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityItem(
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: valueColor ?? Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, {IconData? icon}) {
    return Row(
      children: [
        if (icon != null)
          Icon(icon, color: color, size: 14)
        else
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }
}

// --- CELL WIDGETS ---

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.isCurrentMonth,
    required this.isToday,
    required this.services,
    required this.onServiceTap,
    this.isDragTarget = false,
  });
  final DateTime date;
  final bool isCurrentMonth;
  final bool isToday;
  final List<Service> services;
  final bool isDragTarget;
  final Function(Service) onServiceTap;

  @override
  Widget build(BuildContext context) {
    // Styling
    final bgColor = isDragTarget
        ? AppTheme.neonBlue.withOpacity(0.2)
        : AppTheme.backgroundDark;
    final borderColor = isDragTarget
        ? AppTheme.neonBlue
        : (isToday ? AppTheme.neonBlue : Colors.white.withOpacity(0.05));

    if (!isCurrentMonth) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.black12,
          border: Border.all(color: borderColor),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(
          color: borderColor,
          width: isToday || isDragTarget ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Date
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: isToday ? AppTheme.neonBlue : Colors.white70,
                    fontSize: 13,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                _StatusDot(services.length),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              itemCount: services.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final service = services[index];
                return Draggable<Service>(
                  data: service,
                  feedback: Material(
                    color: Colors.transparent,
                    child: SizedBox(
                      width: 130, // Approx width of cell
                      child: Opacity(
                        opacity: 0.8,
                        child: _ServiceCard(service: service),
                      ),
                    ),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.5,
                    child: _ServiceCard(service: service),
                  ),
                  child: _ServiceCard(
                    service: service,
                    onTap: () => onServiceTap(service),
                    onDuplicate: (s) => context
                        .findAncestorStateOfType<_ShiftCalendarScreenState>()
                        ?._handleDrop(
                          s,
                          s.date.add(const Duration(days: 1)),
                          isDuplicate: true,
                        ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot(this.count);
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: count > 0 ? AppTheme.neonGreen : Colors.grey,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, this.onDuplicate, this.onTap});
  final Service service;
  final Function(Service)? onDuplicate; // Callback for context menu
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isSpot = service.shift == 'spot';
    final barColor = isSpot
        ? Colors.amber
        : (service.shift == 'dia' ? Colors.orange : AppTheme.neonBlue);

    return GestureDetector(
      onTap: onTap,
      onSecondaryTapUp: (details) {
        showMenu(
          context: context,
          position: RelativeRect.fromLTRB(
            details.globalPosition.dx,
            details.globalPosition.dy,
            details.globalPosition.dx + 1,
            details.globalPosition.dy + 1,
          ),
          items: [
            const PopupMenuItem(
              value: 'duplicate',
              child: Row(
                children: [
                  Icon(Icons.copy, size: 16),
                  SizedBox(width: 8),
                  Text('Duplicar (Día Sig.)'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'details',
              child: Row(
                children: [
                  Icon(Icons.info, size: 16),
                  SizedBox(width: 8),
                  Text('Ver Detalles'),
                ],
              ),
            ),
          ],
        ).then((value) {
          if (value == 'duplicate' && onDuplicate != null) {
            onDuplicate!(service);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(6),
          border: Border(left: BorderSide(color: barColor, width: 3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 2,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isSpot
                      ? Icons.bolt
                      : (service.shift == 'dia'
                          ? Icons.wb_sunny
                          : Icons.nightlight_round),
                  color: barColor,
                  size: 10,
                ),
                const SizedBox(width: 4),
                Text(
                  service.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 1),
            Row(
              children: [
                const Icon(Icons.location_on, size: 8, color: Colors.grey),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    service.plant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            // Footer icons (Workers, Warning)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.people,
                      size: 10,
                      color: service.assignedWorkers < service.totalWorkers
                          ? Colors.grey
                          : AppTheme.neonGreen,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${service.assignedWorkers}/${service.totalWorkers}',
                      style: const TextStyle(color: Colors.grey, fontSize: 9),
                    ),
                  ],
                ),
                if (service.status == 'pending')
                  const Icon(
                    Icons.warning_amber,
                    size: 10,
                    color: AppTheme.errorRed,
                  )
                else
                  const Icon(
                    Icons.check_circle,
                    size: 10,
                    color: AppTheme.neonGreen,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
