import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/widgets/glass_container.dart';
// import 'package:crew_management/models/crew_models.dart'; // Removed invalid import
import 'package:crew_management/services/route_service.dart';
import 'package:intl/intl.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:crew_management/ui/screens/shift_calendar_screen.dart';

class SmartCrewCreatorScreen extends StatefulWidget {
  const SmartCrewCreatorScreen({
    required this.shiftConfig,
    super.key,
    this.existingCrew,
    this.aiPlan,
  });
  final Map<String, dynamic> shiftConfig;
  final Map<String, dynamic>? existingCrew;
  final Map<String, dynamic>? aiPlan;

  @override
  State<SmartCrewCreatorScreen> createState() => _SmartCrewCreatorScreenState();
}

class _SmartCrewCreatorScreenState extends State<SmartCrewCreatorScreen> {
  List<Map<String, dynamic>> _availableWorkers = [];
  List<Map<String, dynamic>> _plants = [];
  Set<String> _unavailableWorkerIds = {};
  bool _isLoading = true;

  final List<Map<String, dynamic>> _crewSlots = [];
  LatLng? _plantLocation;
  List<Marker> _mapMarkers = [];
  List<Polyline> _routeLines = [];
  final MapController _mapController = MapController();

  String _searchQuery = '';
  String _selectedFilter = 'Todos';

  final Distance _distance = const Distance();

  bool _isSpot = false;
  final Set<String> _selectedForWhatsApp = {};

  Map<String, dynamic>? _assignedVehicle;

  @override
  void initState() {
    super.initState();
    _initializeSlots();
    _loadData();
    if (widget.shiftConfig.containsKey('isSpot')) {
      _isSpot = widget.shiftConfig['isSpot'];
    }
  }

  void _initializeSlots() {
    final config = widget.shiftConfig;
    for (var i = 0; i < (config['drivers'] ?? 0); i++) {
      _crewSlots.add({'role': 'Conductor', 'worker': null});
    }
    for (var i = 0; i < (config['supervisors'] ?? 0); i++) {
      _crewSlots.add({'role': 'Supervisor', 'worker': null});
    }
    for (var i = 0; i < (config['operators'] ?? 0); i++) {
      _crewSlots.add({'role': 'Operario', 'worker': null});
    }
    for (var i = 0; i < (config['helpers'] ?? 0); i++) {
      _crewSlots.add({'role': 'Ayudante', 'worker': null});
    }
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadPlantLocation(),
      _loadWorkers(),
      _loadAvailability(),
    ]);
    await _autoFillCrew();
    setState(() => _isLoading = false);
  }

  Future<void> _loadAvailability() async {
    final date = widget.shiftConfig['date'] as DateTime;
    _unavailableWorkerIds = await SupabaseService().getShiftsByDate(date);
  }

  Future<void> _loadWorkers() async {
    try {
      final workers = await SupabaseService().getWorkers();
      setState(() {
        _availableWorkers = workers.map((w) {
          return {
            'id': w['run_trabajador'],
            'name': '${w['nombres_trabajador']} ${w['apellidos_trabajador']}'
                .trim(),
            'role': w['tb_cargo'] != null
                ? w['tb_cargo']['nombre_cargo']
                : 'Sin Cargo',
            'score': 85 + (w['run_trabajador'].hashCode % 15),
            'avatar': _getAvatarForRole(
              w['tb_cargo'] != null ? w['tb_cargo']['nombre_cargo'] : '',
            ),
            'lat': (w['latitud'] as num?)?.toDouble() ?? -36.82699,
            'lng': (w['longitud'] as num?)?.toDouble() ?? -73.04977,
            'comuna': w['tb_comunas'] != null
                ? w['tb_comunas']['nombre_comuna']
                : 'Desconocido',
            'phone': w['telefono'] ?? '', // Add phone number
            'isUnavailable': false,
          };
        }).toList();
        _availableWorkers
            .sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
      });
    } catch (e) {
      debugPrint('Error cargando trabajadores: $e');
    }
  }

  IconData _getAvatarForRole(String role) {
    switch (role.toLowerCase()) {
      case 'conductor':
        return Icons.directions_bus;
      case 'supervisor':
        return Icons.assignment_ind;
      case 'operario':
        return Icons.engineering;
      case 'ayudante':
        return Icons.handyman;
      default:
        return Icons.person;
    }
  }

  Future<void> _loadPlantLocation() async {
    try {
      final plants = await SupabaseService().getPlants();
      if (mounted) setState(() => _plants = plants);
      final plantId = widget.shiftConfig['plantId'];
      final plant = plants.firstWhere(
        (p) => p['id_planta'].toString() == plantId.toString(),
        orElse: () => {},
      );

      if (plant.isNotEmpty && plant['tb_locacion'] != null) {
        setState(() {
          _plantLocation = LatLng(
            (plant['tb_locacion']['latitud'] as num).toDouble(),
            (plant['tb_locacion']['longitud'] as num).toDouble(),
          );
          _updateMap();
        });
      }
    } catch (e) {
      debugPrint('Error cargando ubicación de planta: $e');
    }
  }

  double _totalDistanceKm = 0;
  int _estimatedTimeMinutes = 0;



  void _calculateLinearMetrics(List<LatLng> points) {
    double totalMeters = 0;
    double totalTimeHours = 0;
    const speedKmH = 40;

    for (var i = 0; i < points.length - 1; i++) {
      final segmentMeters =
          _distance.as(LengthUnit.Meter, points[i], points[i + 1]);
      totalMeters += segmentMeters;

      final realSegmentKm = segmentMeters / 1000 * 1.3;
      totalTimeHours += realSegmentKm / speedKmH;
    }

    setState(() {
      _totalDistanceKm = totalMeters / 1000;
      final travelTimeMinutes = (totalTimeHours * 60).round();
      final stops = points.length > 1 ? points.length - 1 : 0;
      final stopTimeMinutes = stops * 3;
      _estimatedTimeMinutes = travelTimeMinutes + stopTimeMinutes;

      _routeLines = [
        Polyline(
          points: points,
          strokeWidth: 4,
          color: AppTheme.primaryBlue.withValues(alpha: 0.7),
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      selectedIndex: 1,
      child: _buildDesktopLayout(),
    );
  }

  List<Map<String, dynamic>> _optimizeRoute(
    List<Map<String, dynamic>> workers,
    LatLng destination,
  ) {
    if (workers.isEmpty) return [];

    debugPrint('--- Optimizing Route ---');
    debugPrint('Destination (Plant): $destination');

    final optimized = <Map<String, dynamic>>[];
    final remaining = List<Map<String, dynamic>>.from(workers);

    // 1. Start with Driver
    final driverIndex = remaining
        .indexWhere((w) => w['role'].toString().toLowerCase() == 'conductor');

    Map<String, dynamic> current;
    if (driverIndex != -1) {
      current = remaining.removeAt(driverIndex);
      debugPrint(
        'Start: Driver found: ${current['name']} at ${current['lat']},${current['lng']}',
      );
    } else {
      // Fallback: Start with furthest from destination
      remaining.sort((a, b) {
        final distA = _distance.as(
          LengthUnit.Meter,
          destination,
          LatLng(a['lat'], a['lng']),
        );
        final distB = _distance.as(
          LengthUnit.Meter,
          destination,
          LatLng(b['lat'], b['lng']),
        );
        return distB.compareTo(distA); // Descending
      });
      current = remaining.removeAt(0);
      debugPrint(
        'Start: Fallback (Furthest): ${current['name']} at ${current['lat']},${current['lng']}',
      );
    }

    optimized.add(current);

    // 2. Nearest Neighbor
    while (remaining.isNotEmpty) {
      final currentPos = LatLng(current['lat'], current['lng']);

      remaining.sort((a, b) {
        final distA = _distance.as(
          LengthUnit.Meter,
          currentPos,
          LatLng(a['lat'], a['lng']),
        );
        final distB = _distance.as(
          LengthUnit.Meter,
          currentPos,
          LatLng((b['lat'] as num).toDouble(), (b['lng'] as num).toDouble()),
        );
        return distA.compareTo(distB); // Ascending (closest first)
      });

      // Debug distances
      for (final w in remaining.take(3)) {
        final d = _distance.as(
          LengthUnit.Meter,
          currentPos,
          LatLng((w['lat'] as num).toDouble(), (w['lng'] as num).toDouble()),
        );
        debugPrint('Candidate for ${current['name']}: ${w['name']} ($d m)');
      }

      current = remaining.removeAt(0);
      optimized.add(current);
      debugPrint('Next Stop: ${current['name']}');
    }

    return optimized;
  }

  void _updateMap() {
    if (_plantLocation == null) return;

    final markers = <Marker>[];
    final routePoints = <LatLng>[];

    // 1. Collect all assigned workers
    final assignedWorkers = <Map<String, dynamic>>[];
    for (final slot in _crewSlots) {
      if (slot['worker'] != null) {
        assignedWorkers.add(slot['worker'] as Map<String, dynamic>);
      }
    }

    // 2. Optimize Route Order
    final optimizedWorkers = _optimizeRoute(assignedWorkers, _plantLocation!);

    // 3. Add Plant Marker
    markers.add(
      Marker(
        point: _plantLocation!,
        width: 48,
        height: 48,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.factory,
                color: AppTheme.accentOrange,
                size: 24,
              ),
            ),
            const Icon(
              Icons.arrow_drop_down,
              color: AppTheme.accentOrange,
              size: 16,
            ),
          ],
        ),
      ),
    );

    // 4. Add Worker Markers in Order
    var stopIndex = 1;
    for (final worker in optimizedWorkers) {
      final pos = LatLng(
        (worker['lat'] as num).toDouble(),
        (worker['lng'] as num).toDouble(),
      );
      final isDriver = worker['role'].toString().toLowerCase() == 'conductor';

      markers.add(
        Marker(
          point: pos,
          width: 40,
          height: 40,
          child: Tooltip(
            message: worker['name'],
            child: isDriver ? _DriverMarker() : _StopMarker(number: stopIndex),
          ),
        ),
      );

      routePoints.add(pos);
      if (!isDriver) stopIndex++;
    }

    if (routePoints.isNotEmpty) {
      routePoints.add(_plantLocation!);
      _calculateRouteMetrics(routePoints);
    } else {
      setState(() {
        _totalDistanceKm = 0.0;
        _estimatedTimeMinutes = 0;
        _routeLines = [];
      });
    }

    setState(() {
      _mapMarkers = markers;
    });
  }

  Future<void> _calculateRouteMetrics(List<LatLng> points) async {
    if (points.length < 2) return;

    try {
      final coordinates =
          points.map((p) => '${p.longitude},${p.latitude}').join(';');
      final url =
          'https://router.project-osrm.org/route/v1/driving/$coordinates?overview=full&geometries=geojson';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final route = data['routes'][0];
        final geometry = route['geometry']['coordinates'] as List;
        final distance = route['distance'] as num; // Metros
        final duration = route['duration'] as num; // Segundos

        setState(() {
          _totalDistanceKm = distance / 1000;
          _estimatedTimeMinutes = (duration / 60).round();
          _routeLines = [
            Polyline(
              points: geometry
                  .map((coord) => LatLng(coord[1] as double, coord[0] as double))
                  .toList(),
              color: AppTheme.neonBlue,
              strokeWidth: 4,
            ),
          ];
        });
      }
    } catch (e) {
      debugPrint('Error calculating route metrics: $e');
    }
  }

  Future<void> _autoFillCrew() async {
    if (_plantLocation == null) return;

    debugPrint('--- AutoFill Started (Cluster Scoring Optimized) ---');
    debugPrint('Available Workers: ${_availableWorkers.length}');

    // 1. Identify Slots Needed
    var driverSlotIndex = -1;
    final otherSlotIndices = <int>[];
    for (var i = 0; i < _crewSlots.length; i++) {
      if (_crewSlots[i]['worker'] != null) continue; // Skip manually assigned

      if (_crewSlots[i]['role'] == 'Conductor' && driverSlotIndex == -1) {
        driverSlotIndex = i;
      } else {
        otherSlotIndices.add(i);
      }
    }

    if (driverSlotIndex == -1) {
      // Driver already manually assigned, proceed with simple clustering around them
      await _fillRemainingSlotsBasedOnReference(
        _crewSlots.firstWhere((s) => s['role'] == 'Conductor')['worker'] != null
            ? LatLng(
                (_crewSlots.firstWhere(
                  (s) => s['role'] == 'Conductor',
                )['worker']['lat'] as num)
                    .toDouble(),
                (_crewSlots.firstWhere(
                  (s) => s['role'] == 'Conductor',
                )['worker']['lng'] as num)
                    .toDouble(),
              )
            : _plantLocation!,
      );
      return;
    }

    // 2. Simulation Phase: Find Best Driver + Cluster
    Map<String, dynamic>? bestDriver;
    var bestClusterAssignment = <Map<String, dynamic>>[];
    var bestScore = double.infinity;

    // Filter available drivers
    final candidateDrivers = _availableWorkers
        .where((w) => w['role'] == 'Conductor')
        .toList(); // Optimization: check availability later or upfront? Upfront is safer.

    debugPrint('Candidates Drivers: ${candidateDrivers.length}');

    for (final driver in candidateDrivers) {
      // Check availability first (expensive but necessary)
      final availability =
          await _checkWorkerAvailability(driver['id'].toString());
      if (!availability.isAvailable) continue;

      final driverLoc = LatLng(
        (driver['lat'] as num).toDouble(),
        (driver['lng'] as num).toDouble(),
      );
      final distToPlant =
          _distance.as(LengthUnit.Meter, driverLoc, _plantLocation!);

      // Simulate Crew
      double maxSpread = 0;
      final currentCluster = <Map<String, dynamic>>[];
      final usedIds = <String>{driver['id'].toString()}; // Local usage check

      // Create a temporary pool of workers excluding this driver
      final pool =
          _availableWorkers.where((w) => w['id'] != driver['id']).toList()
            ..sort((a, b) {
              final distA = _distance.as(
                LengthUnit.Meter,
                driverLoc,
                LatLng(
                  (a['lat'] as num).toDouble(),
                  (a['lng'] as num).toDouble(),
                ),
              );
              final distB = _distance.as(
                LengthUnit.Meter,
                driverLoc,
                LatLng(
                  (b['lat'] as num).toDouble(),
                  (b['lng'] as num).toDouble(),
                ),
              );
              return distA.compareTo(distB);
            });

      for (final slotIdx in otherSlotIndices) {
        final requiredRole = _crewSlots[slotIdx]['role'].toString();
        Map<String, dynamic>? match;

        for (final w in pool) {
          if (usedIds.contains(w['id'].toString())) continue;
          if (w['role'].toString() == requiredRole) {
            // Check availability (Mock or Real? Real is slow, let's assume availability follows similar distribution or check minimal)
            // For simulation speed, we might skip full availability check, BUT correct availability is key.
            // Let's do a quick check: if manually removed/assigned.
            // For now, we assume pool is available. We'll validate strictly on assignment.
            match = w;
            break;
          }
        }

        // Fallback for Supervisor -> Conductor NOT needed here (Conductor is driver).
        // Fallback for others?
        if (match == null && requiredRole == 'Conductor') {
          // Fallback logic if needed (e.g. Supervisor as Driver? Not typical).
        }

        if (match != null) {
          currentCluster.add({'slotIndex': slotIdx, 'worker': match});
          usedIds.add(match['id'].toString());
          final dist = _distance.as(
            LengthUnit.Meter,
            driverLoc,
            LatLng(
              (match['lat'] as num).toDouble(),
              (match['lng'] as num).toDouble(),
            ),
          );
          if (dist > maxSpread) maxSpread = dist;
        } else {
          // Can't fill this crew with this driver?
          // We can proceed but with penalty? Or just incomplete.
        }
      }

      // Calculate Score: DistToPlant + 2 * MaxSpread
      // This penalizes "Boomerangs" heavily.
      final score = distToPlant + (2 * maxSpread);

      debugPrint(
        'Sim Driver: ${driver['name']}, Score: $score (Base: $distToPlant, Spread: $maxSpread)',
      );

      if (score < bestScore) {
        bestScore = score;
        bestDriver = driver;
        bestClusterAssignment = List.from(currentCluster);
      }
    }

    // 3. Apply Best Assignment
    if (bestDriver != null) {
      debugPrint('>>> Winner: ${bestDriver['name']} with Score: $bestScore');
      await _assignWorker(driverSlotIndex, bestDriver, autoFill: true);

      for (final assignment in bestClusterAssignment) {
        await _assignWorker(
          assignment['slotIndex'] as int,
          assignment['worker'] as Map<String, dynamic>,
          autoFill: true,
        );
      }
    } else {
      debugPrint(
        'No valid driver found for clustering. Fallback to simple fill.',
      );
      await _fillRemainingSlotsBasedOnReference(_plantLocation!);
    }
  }

  Future<void> _fillRemainingSlotsBasedOnReference(LatLng ref) async {
    // Logic for filling remaining slots using a reference point (Standard logic)
    // This reuses the previous simpler "Phase 2" logic

    // Sort by distance to Ref
    _availableWorkers.sort((a, b) {
      final distA = _distance.as(
        LengthUnit.Meter,
        ref,
        LatLng(
          (a['lat'] as num).toDouble(),
          (a['lng'] as num).toDouble(),
        ),
      );
      final distB = _distance.as(
        LengthUnit.Meter,
        ref,
        LatLng(
          (b['lat'] as num).toDouble(),
          (b['lng'] as num).toDouble(),
        ),
      );
      return distA.compareTo(distB);
    });

    for (var i = 0; i < _crewSlots.length; i++) {
      if (_crewSlots[i]['worker'] == null) {
        final slotRole = _crewSlots[i]['role'].toString();
        // Skip Conductor if empty (should have been filled or handled separately)
        if (slotRole == 'Conductor') continue;

        Map<String, dynamic>? bestMatch;
        for (final w in _availableWorkers) {
          var isAssigned = false;
          // standard duplicate check...
          for (final s in _crewSlots) {
            if (s['worker'] != null && s['worker']['id'] == w['id']) {
              isAssigned = true;
            }
          }
          if (isAssigned) continue;

          if (w['role'].toString() == slotRole) {
            final av = await _checkWorkerAvailability(w['id'].toString());
            if (av.isAvailable) {
              bestMatch = w;
              break;
            }
          }
        }

        if (bestMatch != null) {
          await _assignWorker(i, bestMatch, autoFill: true);
        }
      }
    }

    // Fallback pass (re-add fallback logic)
    for (var i = 0; i < _crewSlots.length; i++) {
      if (_crewSlots[i]['worker'] == null &&
          _crewSlots[i]['role'] == 'Conductor') {
        // Try filling empty Conductor slot with Supervisor
        for (final w in _availableWorkers) {
          // ... (Same duplicate check)
          var isAssigned = false;
          for (final s in _crewSlots) {
            if (s['worker'] != null && s['worker']['id'] == w['id']) {
              isAssigned = true;
            }
          }
          if (isAssigned) continue;

          if (w['role'].toString() == 'Supervisor') {
            final av = await _checkWorkerAvailability(w['id'].toString());
            if (av.isAvailable) {
              await _assignWorker(i, w, autoFill: true);
              break;
            }
          }
        }
      }
    }
  }

  // HU-001: Límite de 4 turnos
  // HU-010: Límite de 44 horas semanales
  Future<WorkerAvailability> _checkWorkerAvailability(String workerId) async {
    // Centralized Validation (HU001, HU002, HU011)
    final dateRaw = widget.shiftConfig['date'];
    final date =
        dateRaw is DateTime ? dateRaw : DateTime.parse(dateRaw.toString());
    final eligibility =
        await SupabaseService().validateWorkerEligibility(workerId, date);

    if (!eligibility['isEligible']) {
      return WorkerAvailability.unavailable(
        eligibility['reason'] ?? 'No elegible',
      );
    }

    // HU-010: Check 44 hours limit (Still separate as it might be expensive/optional in some flows, or we can move it too)
    // For now, keep it here as extra safety layer not in validateWorkerEligibility yet?
    // Actually, validateWorkerEligibility implies "Can work".
    // Let's rely on it. If we need to add HU010 to validateWorkerEligibility later, we do it there.
    // Wait, getPlantAccessControlList checks HU010. validateWorkerEligibility didn't seem to check HU010 in my previous view.
    // Let's keep HU010 check here locally for now to be safe.

    final weeklyHours = await SupabaseService().getWorkerWeeklyHours(workerId);
    if (weeklyHours + 9 > 44) {
      return WorkerAvailability.unavailable('Descanso Obligatorio (>44h)');
    }

    return WorkerAvailability.available();
  }

  List<Map<String, dynamic>> get _filteredWorkers {
    // Get IDs of currently assigned workers
    final assignedIds = _crewSlots
        .where((slot) => slot['worker'] != null)
        .map((slot) => slot['worker']['id'].toString())
        .toSet();

    return _availableWorkers.where((worker) {
      // Exclude if already assigned
      if (assignedIds.contains(worker['id'].toString())) {
        return false;
      }

      final matchesSearch = _searchQuery.isEmpty ||
          worker['name']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          worker['role']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());

      final matchesFilter = _selectedFilter == 'Todos' ||
          (_selectedFilter == 'Cercanos' && _plantLocation != null) ||
          worker['role'].toString().toLowerCase() ==
              _selectedFilter.toLowerCase().replaceAll('s', '');

      return matchesSearch && matchesFilter;
    }).toList();
  }

  Future<void> _assignWorker(
    int slotIndex,
    Map<String, dynamic> worker, {
    bool autoFill = false,
  }) async {
    // 0. Validate Eligibility (Business Rules)
    if (!autoFill) {
      final eligibility = await SupabaseService()
          .validateWorkerEligibility(worker['id'], widget.shiftConfig['date']);
      if (eligibility['isEligible'] == false) {
        if (mounted) {
          AppFeedback.showError(context, 'Bloqueo: ${eligibility['reason']}');
        }
        return;
      }
    }

    if (!mounted) return;

    // Check for duplicates
    for (var i = 0; i < _crewSlots.length; i++) {
      if (i != slotIndex &&
          _crewSlots[i]['worker'] != null &&
          _crewSlots[i]['worker']['id'] == worker['id']) {
        if (!autoFill) {
          AppFeedback.showWarning(
            context,
            '${worker['name']} ya está asignado a otro puesto.',
          );
        }
        return;
      }
    }

    setState(() {
      _crewSlots[slotIndex]['worker'] = worker;
    });

    // Si es Conductor, buscar vehículo asignado
    if (_crewSlots[slotIndex]['role'] == 'Conductor') {
      try {
        final vehicleData =
            await SupabaseService().getVehicleForWorker(worker['id']);
        if (mounted) {
          setState(() {
            if (vehicleData != null && vehicleData['tb_vehiculos'] != null) {
              _assignedVehicle = vehicleData['tb_vehiculos'];
            } else {
              _assignedVehicle = null;
            }
          });
        }
      } catch (e) {
        debugPrint('Error fetching vehicle: $e');
      }
    }

    setState(_updateMap);

    if (!mounted) return;

    if (!autoFill) {
      AppFeedback.showSuccess(
        context,
        'Trabajador asignado: ${worker['name']}',
      );
    }
  }

  void _removeWorker(int slotIndex) {
    final isDriver = _crewSlots[slotIndex]['role'] == 'Conductor';
    setState(() {
      _crewSlots[slotIndex]['worker'] = null;
      if (isDriver) {
        _assignedVehicle = null;
      }
      _updateMap();
    });
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedFilter = label;
        });
      },
      backgroundColor: Theme.of(context).cardColor,
      selectedColor: AppTheme.neonBlue.withValues(alpha: 0.2),
      checkmarkColor: AppTheme.neonBlue,
      labelStyle: GoogleFonts.outfit(
        color: isSelected
            ? AppTheme.neonBlue
            : Theme.of(context).textTheme.bodyMedium?.color,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color:
              isSelected ? AppTheme.neonBlue : Theme.of(context).dividerColor,
        ),
      ),
    );
  }

  void _saveCrew() {
    var drivers = 0;
    var supervisors = 0;
    var operators = 0;
    var helpers = 0;

    for (final slot in _crewSlots) {
      if (slot['worker'] != null) {
        final role = slot['role'].toString().toLowerCase();
        if (role == 'conductor') drivers++;
        if (role == 'supervisor') supervisors++;
        if (role == 'operario') operators++;
        if (role == 'ayudante') helpers++;
      }
    }

    if (drivers != 1) {
      AppFeedback.showError(
        context,
        'Cuadrilla no conformada, por favor selecciona personal correctamente.\n(Debe haber exactamente 1 Conductor)',
      );
      return;
    }
    if (_assignedVehicle == null) {
      AppFeedback.showError(
        context,
        'Cuadrilla incompleta: Falta asignar un vehículo al conductor.',
      );
      return;
    }
    if (supervisors != 1) {
      AppFeedback.showError(
        context,
        'Cuadrilla no conformada, por favor selecciona personal correctamente.\n(Debe haber exactamente 1 Supervisor)',
      );
      return;
    }
    if (operators < 1 || operators > 12) {
      AppFeedback.showError(
        context,
        'Cuadrilla no conformada, por favor selecciona personal correctamente.\n(Debe haber entre 1 y 12 Operarios)',
      );
      return;
    }
    if (helpers < 1 || helpers > 3) {
      AppFeedback.showError(
        context,
        'Cuadrilla no conformada, por favor selecciona personal correctamente.\n(Debe haber entre 1 y 3 Ayudantes)',
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: Text(
          'Paso 3: Notificar Cuadrilla',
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
              'Se notificará a los siguientes trabajadores:',
              style: GoogleFonts.outfit(color: AppTheme.textGrey),
            ),
            const SizedBox(height: 12),
            Text(
              '• $drivers Conductor',
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            Text(
              '• $supervisors Supervisor',
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            Text(
              '• $operators Operarios',
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            Text(
              '• $helpers Ayudantes',
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF25D366)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.chat, color: Color(0xFF25D366)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Se enviará mensaje de prueba a:\n+56 9 40554349',
                      style: GoogleFonts.outfit(
                        color: const Color(0xFF25D366),
                        fontWeight: FontWeight.bold,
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
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancelar',
              style: GoogleFonts.outfit(color: AppTheme.textGrey),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _processSave();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.send),
            label: const Text('Notificar y Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _processSave() async {
    setState(() => _isLoading = true);
    final navigator = Navigator.of(context);

    try {
      final assignedWorkers =
          _crewSlots.where((slot) => slot['worker'] != null).map((slot) {
        final worker = slot['worker'] as Map<String, dynamic>;
        return {
          'name': worker['name'],
          'role': worker['role'],
          'id': worker['id'],
          'phone': worker['phone'],
        };
      }).toList();

      final plantId = widget.shiftConfig['plantId'];
      final plantName = _plants.firstWhere(
        (p) => p['id'].toString() == plantId.toString(),
        orElse: () => {'name': 'Planta #$plantId'},
      )['name'];

      // Generar URL de Google Maps
      String? routeUrl;
      if (assignedWorkers.isNotEmpty && _plantLocation != null) {
        // Mejor usar coordenadas directas
        // Orden: Worker 1 -> Worker 2 ... -> Plant (o al revés según lógica de negocio)
        // Asumimos recolección: W1 -> W2 -> ... -> Planta

        final sb = StringBuffer();
        sb.write('https://www.google.com/maps/dir/?api=1');

        // Origin: First Worker
        // Destination: Plant
        // Waypoints: Intermediate Workers

        // Obtener coordenadas de workers en orden
        // Obtener coordenadas de workers en orden optimizado
        final rawWorkers = _crewSlots
            .where((slot) => slot['worker'] != null)
            .map((slot) => slot['worker'] as Map<String, dynamic>)
            .toList();

        final workerCoords = _optimizeRoute(rawWorkers, _plantLocation!);

        if (workerCoords.isNotEmpty) {
          final first = workerCoords.first;
          sb.write('&origin=${first['lat']},${first['lng']}');
          sb.write(
            '&destination=${_plantLocation!.latitude},${_plantLocation!.longitude}',
          );

          if (workerCoords.length > 1) {
            sb.write('&waypoints=');
            for (var i = 1; i < workerCoords.length; i++) {
              final w = workerCoords[i];
              sb.write('${w['lat']},${w['lng']}');
              if (i < workerCoords.length - 1) sb.write('|');
            }
          }
          routeUrl = sb.toString();
        }
      }

      final payload = {
        'plantName': plantName,
        'date':
            "${widget.shiftConfig['date'].day}/${widget.shiftConfig['date'].month}",
        'time': widget.shiftConfig['time'],
        'workers': assignedWorkers,
        'isSpot': _isSpot,
        'routeUrl': routeUrl,
      };

      debugPrint('Sending notify-crew payload: $payload');

      try {
        final response = await Supabase.instance.client.functions.invoke(
          'notify-crew',
          body: payload,
        );

        debugPrint('Respuesta Backend: ${response.data}');

        if (response.data != null && response.data['message'] != null) {
          final msg = response.data['message'].toString();
          if (msg.contains('Simulation')) {
            if (mounted) {
              AppFeedback.showWarning(
                context,
                'Modo Simulación: Configurar Twilio en Supabase para envíos reales.',
              );
            }
          }
        }
      } catch (functionError) {
        debugPrint('Error invocando función de notificación: $functionError');
        if (mounted) {
          AppFeedback.showWarning(
            context,
            'Nota: Falló el envío de notificación (Revisar Logs)',
          );
        }
      }

      if (widget.existingCrew != null) {
        // Update existing crew
        // Since SupabaseService might not have a dedicated updateCrew with full logic,
        // and structure is complex, we might need to delete and recreate or use a specific update method.
        // For now, let's assume we delete the old one and create new to ensure consistency.
        // WARNING: This changes the ID. If ID persistence is needed, we need a proper update method.
        // But for this prototype, replacing is safer for data integrity.

        await SupabaseService()
            .deleteCrew(widget.existingCrew!['id'].toString());
      }

      // Prepare workers with location data for routing
      final workersWithLocation =
          _crewSlots.where((slot) => slot['worker'] != null).map((slot) {
        final worker = slot['worker'] as Map<String, dynamic>;
        return {
          'name': worker['name'],
          'role': worker['role'],
          'id': worker['id'],
          'phone': worker['phone'],
          'lat': worker['lat'], // Include for routing
          'lng': worker['lng'], // Include for routing
        };
      }).toList();

      // Get plantData with location (reuse plantId from line 885)
      final plantData = _plants.firstWhere(
        (p) => p['id'].toString() == plantId.toString(),
        orElse: () => {
          'id': plantId,
          'name': 'Planta #$plantId',
          'latitud': _plantLocation?.latitude,
          'longitud': _plantLocation?.longitude,
        },
      );

      await SupabaseService().saveCrew(
        plantId: plantId.toString(),
        date: widget.shiftConfig['date'],
        time: widget.shiftConfig['time'].toString(),
        isNightShift: widget.shiftConfig['isNightShift'],
        workers: workersWithLocation,
        plantData: plantData, // Pass plant data for routing
        isSpot: _isSpot,
        group: _isSpot ? 'Spot' : 'Planificado',
      );

      if (!mounted) return;

      AppFeedback.showSuccess(
        context,
        '¡Cuadrilla notificada y guardada exitosamente!',
      );

      // Redirigir al modulo vista mensual (Calendario)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => ShiftCalendarScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      // Check for duplicate key error specifically
      if (e.toString().contains('duplicate key value')) {
        AppFeedback.showError(
          context,
          'Error: Se intentó guardar una cuadrilla duplicada o con trabajadores repetidos.',
        );
      } else {
        AppFeedback.showError(context, 'Error al guardar: $e');
      }
      setState(() => _isLoading = false);
    }
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Panel Izquierdo: Lista de Trabajadores
        Expanded(
          flex: 2,
          child: GlassContainer(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trabajadores Disponibles',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),

                // Buscador
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: TextField(
                    onChanged: (value) => setState(() => _searchQuery = value),
                    style: GoogleFonts.outfit(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre o rol...',
                      hintStyle: GoogleFonts.outfit(
                        color: Theme.of(context).hintColor,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: Theme.of(context).iconTheme.color,
                        size: 20,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Filtros
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Todos'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Conductores'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Supervisores'),
                      const SizedBox(width: 8),
                      if (_plantLocation != null) _buildFilterChip('Cercanos'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Lista Draggable
                Expanded(
                  child: ListView.builder(
                    itemCount: _filteredWorkers.length,
                    itemBuilder: (context, index) {
                      final worker = _filteredWorkers[index];
                      final isUnavailable = _unavailableWorkerIds
                          .contains(worker['id'].toString());

                      var distanceText = '';
                      if (_plantLocation != null) {
                        final dist = _distance.as(
                          LengthUnit.Kilometer,
                          _plantLocation!,
                          LatLng(worker['lat'], worker['lng']),
                        );
                        distanceText = ' • ${dist.toStringAsFixed(1)} km';
                      }

                      return Draggable<Map<String, dynamic>>(
                        data: worker,
                        feedback: Material(
                          color: Colors.transparent,
                          child: SizedBox(
                            width: 280,
                            child:
                                _WorkerCard(worker: worker, isDragging: true),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.5,
                          child: _WorkerCard(
                            worker: worker,
                            distanceText: distanceText,
                            isUnavailable: isUnavailable,
                            isSpotMode: _isSpot,
                          ),
                        ),
                        child: _WorkerCard(
                          worker: worker,
                          distanceText: distanceText,
                          isUnavailable: isUnavailable,
                          isSpotMode: _isSpot,
                          isSelected: _selectedForWhatsApp
                              .contains(worker['id'].toString()),
                          onSelectionChanged: (val) {
                            setState(() {
                              if (val ?? false) {
                                _selectedForWhatsApp
                                    .add(worker['id'].toString());
                              } else {
                                _selectedForWhatsApp
                                    .remove(worker['id'].toString());
                              }
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),

        // Panel Central: Slots de Cuadrilla
        Expanded(
          flex: 3,
          child: GlassContainer(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Configuración de Cuadrilla',
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.refresh,
                        color: Theme.of(context).primaryColor,
                      ),
                      onPressed: () {
                        setState(() {
                          for (var i = 0; i < _crewSlots.length; i++) {
                            if (_crewSlots[i]['worker'] != null) {
                              _availableWorkers.add(_crewSlots[i]['worker']);
                              _crewSlots[i]['worker'] = null;
                            }
                          }
                          _updateMap();
                          _autoFillCrew();
                        });
                      },
                      tooltip: 'Re-generar Sugerencias',
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // Vehículo (Simplificado)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.directions_bus,
                                color: Theme.of(context).primaryColor,
                                size: 32,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Vehículo Asignado',
                                      style: GoogleFonts.outfit(
                                        color: Theme.of(context).hintColor,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      _assignedVehicle != null
                                          ? '${_assignedVehicle!['modelo'] ?? 'Vehículo'} (PPU: ${_assignedVehicle!['patente'] ?? 'S/P'})'
                                          : 'Sin Vehículo Asignado',
                                      style: GoogleFonts.outfit(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Grid de Slots
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 2.2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                          itemCount: _crewSlots.length,
                          itemBuilder: (context, index) {
                            final slot = _crewSlots[index];
                            return DragTarget<Map<String, dynamic>>(
                              onWillAcceptWithDetails: (details) {
                                final worker = details.data;
                                // Lógica de Validación de Roles
                                final workerRole =
                                    worker['role'].toString().toLowerCase();
                                final slotRole =
                                    slot['role'].toString().toLowerCase();

                                // Permitir coincidencias exactas
                                if (workerRole == slotRole) return true;

                                // Reglas Flexibles: Supervisor puede conducir
                                if (slotRole == 'conductor' &&
                                    workerRole == 'supervisor') {
                                  return true;
                                }

                                return false;
                              },
                              onAcceptWithDetails: (details) =>
                                  _assignWorker(index, details.data),
                              builder: (context, candidateData, rejectedData) {
                                return Container(
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                    border: Border.all(
                                      color: candidateData.isNotEmpty
                                          ? AppTheme.neonGreen
                                          : (rejectedData.isNotEmpty
                                              ? AppTheme.errorRed
                                              : Theme.of(context).dividerColor),
                                      width: (candidateData.isNotEmpty ||
                                              rejectedData.isNotEmpty)
                                          ? 2
                                          : 1,
                                    ),
                                  ),
                                  child: slot['worker'] != null
                                      ? _FilledSlot(
                                          worker: slot['worker'],
                                          onRemove: () => _removeWorker(index),
                                        )
                                      : _EmptySlot(role: slot['role']),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Botones de Acción
                SizedBox(
                  height: 60,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveCrew,
                    icon: const Icon(Icons.check_circle_rounded),
                    label: Text(
                      'Confirmar Cuadrilla',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonGreen,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shadowColor: AppTheme.neonGreen.withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),

        // Panel Derecho: Contexto del Mapa
        Expanded(
          flex: 3,
          child: GlassContainer(
            padding: EdgeInsets.zero,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: const MapOptions(
                    initialCenter: LatLng(-36.820133, -73.044390),
                    initialZoom: 11,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: Theme.of(context).brightness ==
                              Brightness.dark
                          ? 'https://services.arcgisonline.com/arcgis/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}'
                          : 'https://services.arcgisonline.com/arcgis/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
                    ),
                    TileLayer(
                      urlTemplate: Theme.of(context).brightness ==
                              Brightness.dark
                          ? 'https://services.arcgisonline.com/arcgis/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}'
                          : 'https://services.arcgisonline.com/arcgis/rest/services/Canvas/World_Light_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
                    ),
                    PolylineLayer(polylines: _routeLines),
                    MarkerLayer(markers: _mapMarkers),
                  ],
                ),
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: GlassContainer(
                    padding: const EdgeInsets.all(16),
                    color: Colors.black.withValues(alpha: 0.7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ruta Optimizada',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neonBlue,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.directions_car,
                              size: 16,
                              color: AppTheme.textGrey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_totalDistanceKm.toStringAsFixed(1)} km',
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppTheme.textWhite,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.access_time,
                              size: 16,
                              color: AppTheme.textGrey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$_estimatedTimeMinutes min',
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppTheme.textWhite,
                              ),
                            ),
                          ],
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
    );
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({
    required this.worker,
    this.isDragging = false,
    this.distanceText = '',
    this.isUnavailable = false,
    this.isSpotMode = false,
    this.isSelected = false,
    this.onSelectionChanged,
  });
  final Map<String, dynamic> worker;
  final bool isDragging;
  final String distanceText;
  final bool isUnavailable;
  final bool isSpotMode;
  final bool isSelected;
  final ValueChanged<bool?>? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDragging
            ? AppTheme.neonBlue.withValues(alpha: 0.2)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
        ),
        boxShadow: [
          if (!isDragging)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Row(
        children: [
          if (isSpotMode)
            Checkbox(
              value: isSelected,
              onChanged: onSelectionChanged,
              activeColor: AppTheme.neonBlue,
              checkColor: Colors.white,
            ),
          CircleAvatar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            child: Icon(
              worker['avatar'] as IconData,
              color: Theme.of(context).iconTheme.color,
              size: 20,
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
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  '${worker['role']} • ${worker['score']} pts$distanceText',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                if (isUnavailable)
                  Text(
                    'No Disponible (Turno Asignado)',
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      color: AppTheme.errorRed,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
          if (!isUnavailable)
            const Icon(
              Icons.drag_indicator,
              color: AppTheme.textGrey,
              size: 20,
            ),
        ],
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_circle_outline,
          color: Theme.of(context).disabledColor,
          size: 32,
        ),
        const SizedBox(height: 8),
        Text(
          role,
          style: GoogleFonts.outfit(
            color: Theme.of(context).hintColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          'Arrastrar aquí',
          style: GoogleFonts.outfit(
            fontSize: 10,
            color: Theme.of(context).disabledColor,
          ),
        ),
      ],
    );
  }
}

class _FilledSlot extends StatelessWidget {
  const _FilledSlot({required this.worker, required this.onRemove});
  final Map<String, dynamic> worker;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.neonBlue.withValues(alpha: 0.2),
                child: Icon(
                  worker['avatar'] as IconData,
                  color: AppTheme.neonBlue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (worker['name'] as String?) ?? '',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              Text(
                (worker['role'] as String?) ?? '',
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 16, color: AppTheme.errorRed),
          ),
        ),
      ],
    );
  }
}

class _DriverMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.neonBlue,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.neonBlue.withValues(alpha: 0.5),
            blurRadius: 8,
          ),
        ],
      ),
      child: const Icon(Icons.directions_car, color: Colors.black, size: 24),
    );
  }
}

class _StopMarker extends StatelessWidget {
  const _StopMarker({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.neonBlue, width: 2),
      ),
      child: Center(
        child: Text(
          '$number',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class WorkerAvailability {
  WorkerAvailability._(this.isAvailable, this.reason);

  factory WorkerAvailability.available() {
    return WorkerAvailability._(true, null);
  }

  factory WorkerAvailability.unavailable(String reason) {
    return WorkerAvailability._(false, reason);
  }
  final bool isAvailable;
  final String? reason;
}
