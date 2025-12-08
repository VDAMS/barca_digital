import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static SupabaseService? _instance;

  // Permitir inyección de dependencia para pruebas
  static set instance(SupabaseService? service) => _instance = service;

  factory SupabaseService() => _instance ??= SupabaseService._internal();

  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  // --- Authentication ---

  /// Iniciar sesión con email y password
  Future<AuthResponse> signIn(String email, String password) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Cerrar sesión
  Future<void> signOut() async {
    await client.auth.signOut();
  }

  /// Obtener usuario actual
  User? getCurrentUser() {
    return client.auth.currentUser;
  }

  /// Stream de cambios de estado de autenticación
  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  /// Enviar correo de restablecimiento de contraseña
  Future<void> sendPasswordResetEmail(String email) async {
    await client.auth.resetPasswordForEmail(email);
  }

  // --- End Authentication ---

  /// Obtener todos los trabajadores activos con su cargo y ubicación (Comuna)
  Future<List<Map<String, dynamic>>> getWorkers() async {
    final response = await client
        .from('tb_trabajadores')
        .select(
            '*, tb_cargo(*), tb_comunas!tb_trabajadores_id_comuna_fkey(*), tb_estado_trabajador(*)')
        .order('nombres_trabajador', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Obtener lista de cargos disponibles
  Future<List<Map<String, dynamic>>> getRoles() async {
    final response =
        await client.from('tb_cargo').select().order('nombre_cargo');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Obtener lista de comunas disponibles
  Future<List<Map<String, dynamic>>> getCommunes() async {
    final response =
        await client.from('tb_comunas').select().order('nombre_comuna');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Obtener lista de estados de trabajador disponibles
  Future<List<Map<String, dynamic>>> getWorkerStatuses() async {
    final response = await client
        .from('tb_estado_trabajador')
        .select()
        .order('id_estado_trabajador');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Crear nuevo trabajador
  Future<void> createWorker(Map<String, dynamic> workerData) async {
    await client.from('tb_trabajadores').insert(workerData);
  }

  /// Actualizar trabajador existente
  Future<void> updateWorker(
      String workerId, Map<String, dynamic> workerData) async {
    await client
        .from('tb_trabajadores')
        .update(workerData)
        .eq('run_trabajador', workerId);
  }

  /// Obtener todas las plantas con su ubicación
  Future<List<Map<String, dynamic>>> getPlants() async {
    final response = await client.from('tb_planta').select('*, tb_locacion(*)');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Guardar una nueva asignación de cuadrilla
  Future<void> saveCrew({
    required String plantId,
    required DateTime date,
    required String time,
    required bool isNightShift,
    required List<Map<String, dynamic>> workers,
    bool isSpot = false,
    String? emergencyReason,
    String group = 'Planificado', // 'Planificado' o 'Spot'
  }) async {
    // 1. Crear Cuadrilla
    final crewResponse = await client
        .from('tb_cuadrillas')
        .insert({
          'nombre_cuadrilla':
              'Cuadrilla ${date.day}/${date.month} - ${isNightShift ? "Noche" : "Día"}',
          'descripcion': isSpot
              ? 'Generada por Emergencia: $emergencyReason'
              : 'Generada automáticamente',
          'equipo_asignado': 'N/A',
          'es_spot': isSpot,
          'motivo_emergencia': emergencyReason,
          'grupo': group,
        })
        .select()
        .single();

    final crewId = crewResponse['id_cuadrilla'];

    // 2. Crear Servicio
    // Combinar fecha y hora para el timestamp de inicio
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1].split(' ')[0]);
    final startDateTime =
        DateTime(date.year, date.month, date.day, hour, minute);
    // Asumimos duración de 9 horas por defecto
    final endDateTime = startDateTime.add(const Duration(hours: 9));

    await client.from('tb_servicios').insert({
      'id_planta': int.parse(plantId),
      'id_tipo_servicio': 1, // Por defecto: Transporte de Personal
      'id_cuadrilla': crewId,
      'estado_servicio': 'Planificado',
      'fecha_solicitud': DateTime.now().toIso8601String(),
      'fecha_ejecucion': startDateTime.toIso8601String(),
    });

    // 3. Asignar Trabajadores a Cuadrilla
    for (var worker in workers) {
      await client.from('tb_cuadrilla_trabajador').insert({
        'id_cuadrilla': crewId,
        'run_trabajador': worker['id'],
        'fecha_asignacion': DateTime.now().toIso8601String(),
      });
    }

    // 4. Crear Turno (Nuevo: Para que aparezca en el calendario)
    // Buscar tipo de turno
    final shiftTypeName = isNightShift ? 'Turno Noche' : 'Turno Día';
    final shiftTypeRes = await client
        .from('tb_tipo_turno')
        .select('id_tipo_turno')
        .eq('tipo_turno', shiftTypeName)
        .maybeSingle();

    int shiftTypeId;
    if (shiftTypeRes != null) {
      shiftTypeId = shiftTypeRes['id_tipo_turno'];
    } else {
      // Si no existe, usar el primero o crear uno por defecto (usamos 1 como fallback inseguro pero necesario si la tabla está vacía de tipos específicos)
      // Mejor: Buscar 'Turno Día' como fallback
      final fallbackRes = await client
          .from('tb_tipo_turno')
          .select('id_tipo_turno')
          .eq('tipo_turno', 'Turno Día')
          .maybeSingle();
      shiftTypeId = fallbackRes?['id_tipo_turno'] ?? 1;
    }

    final turnResponse = await client
        .from('tb_turnos')
        .insert({
          'id_cuadrilla': crewId,
          'id_tipo_turno': shiftTypeId,
          'fecha_inicio': startDateTime.toIso8601String(),
          'fecha_termino': endDateTime.toIso8601String(),
          'estado_turno': 'Programado',
        })
        .select()
        .single();

    final turnId = turnResponse['id_turno'];

    // 5. Asignar Trabajadores al Turno
    for (var worker in workers) {
      await client.from('tb_turno_trabajador').insert({
        'id_turno': turnId,
        'run_trabajador': worker['id'],
        'fecha_asignacion': DateTime.now().toIso8601String(),
        'asistencia_confirmada': false,
      });
    }
  }

  /// Eliminar una cuadrilla existente
  Future<void> deleteCrew(String crewId) async {
    // 1. Obtener IDs de turnos asociados a esta cuadrilla
    final turns = await client
        .from('tb_turnos')
        .select('id_turno')
        .eq('id_cuadrilla', crewId);
    final turnIds = turns.map((t) => t['id_turno']).toList();

    // 2. Eliminar asignaciones de turno
    if (turnIds.isNotEmpty) {
      await client
          .from('tb_turno_trabajador')
          .delete()
          .filter('id_turno', 'in', turnIds);
    }

    // 3. Eliminar turnos
    await client.from('tb_turnos').delete().eq('id_cuadrilla', crewId);

    // 4. Eliminar asignaciones de trabajadores a cuadrilla
    await client
        .from('tb_cuadrilla_trabajador')
        .delete()
        .eq('id_cuadrilla', crewId);

    // 5. Eliminar servicios asociados
    await client.from('tb_servicios').delete().eq('id_cuadrilla', crewId);

    // 6. Eliminar la cuadrilla
    await client.from('tb_cuadrillas').delete().eq('id_cuadrilla', crewId);
  }

  /// Obtener todos los turnos (Shifts) para el calendario
  Future<List<Map<String, dynamic>>> getShifts() async {
    try {
      final response = await client.from('tb_turnos').select('''
            *,
            tb_cuadrillas (
              id_cuadrilla,
              nombre_cuadrilla,
              es_spot,
              tb_servicios (
                estado_servicio,
                tb_planta (nombre_planta)
              )
            ),
            tb_turno_trabajador (
              tb_trabajadores (
                nombres_trabajador,
                apellidos_trabajador
              )
            )
          ''').order('fecha_inicio', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error obteniendo turnos: $e');
      return [];
    }
  }

  /// Obtener todas las asignaciones (Legacy - Mantener por si acaso, pero preferir getShifts)
  Future<List<Map<String, dynamic>>> getAssignments() async {
    final response = await client
        .from('tb_servicios')
        .select(
            '*, tb_planta(*, tb_locacion(*)), tb_cuadrillas(*, tb_trabajadores(*, tb_cargo(*), tb_comunas!tb_trabajadores_id_comuna_fkey(*)))')
        .order('fecha_solicitud', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Obtener estadísticas para el Dashboard
  Future<Map<String, int>> getDashboardStats() async {
    try {
      // 1. Cuadrillas Activas (tb_servicios)
      final crewsResponse = await client
          .from('tb_servicios')
          .count(CountOption.exact)
          .neq('estado_servicio', 'Terminado');

      // 2. Trabajadores Disponibles (tb_trabajadores)
      final workersResponse = await client
          .from('tb_trabajadores')
          .count(CountOption.exact)
          .eq('id_estado_trabajador', 1); // Activo

      // 3. Turnos Hoy (tb_turnos)
      final now = DateTime.now();
      final startOfDay =
          DateTime(now.year, now.month, now.day).toIso8601String();
      final endOfDay =
          DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

      final shiftsResponse = await client
          .from('tb_turnos')
          .count(CountOption.exact)
          .gte('fecha_inicio', startOfDay)
          .lte('fecha_inicio', endOfDay);

      return {
        'activeCrews': crewsResponse,
        'availableWorkers': workersResponse,
        'shiftsToday': shiftsResponse,
      };
    } catch (e) {
      debugPrint('Error obteniendo estadísticas: $e');
      return {
        'activeCrews': 0,
        'availableWorkers': 0,
        'shiftsToday': 0,
      };
    }
  }

  /// HU002: Obtener lista de IDs de trabajadores que ya tienen un turno en esta fecha
  Future<Set<String>> getShiftsByDate(DateTime date) async {
    try {
      // Inicio del día
      final startOfDay =
          DateTime(date.year, date.month, date.day).toIso8601String();
      // Fin del día
      final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59)
          .toIso8601String();

      // Obtener turnos para este día
      final shifts = await client
          .from('tb_turnos')
          .select('id_turno')
          .gte('fecha_inicio', startOfDay)
          .lte('fecha_inicio', endOfDay);

      if (shifts.isEmpty) return {};

      final shiftIds = shifts.map((s) => s['id_turno']).toList();

      // Obtener trabajadores en estos turnos
      final workers = await client
          .from('tb_turno_trabajador')
          .select('run_trabajador')
          .filter('id_turno', 'in', shiftIds);

      return workers.map((w) => w['run_trabajador'].toString()).toSet();
    } catch (e) {
      debugPrint('Error obteniendo turnos por fecha: $e');
      return {};
    }
  }

  /// HU001: Obtener conteo de turnos para un trabajador en la semana actual (Lun-Dom)
  Future<int> getWorkerWeeklyShiftCount(String workerId, DateTime date) async {
    try {
      // Calcular inicio de semana (Lunes) y fin de semana (Domingo)
      final startOfWeek = date.subtract(Duration(days: date.weekday - 1));
      final endOfWeek = startOfWeek
          .add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

      // Buscar en tb_turno_trabajador uniéndolo con tb_turnos para filtrar por fecha
      final response = await client
          .from('tb_turno_trabajador')
          .select('tb_turnos!inner(fecha_inicio)')
          .eq('run_trabajador', workerId)
          .gte('tb_turnos.fecha_inicio', startOfWeek.toIso8601String())
          .lte('tb_turnos.fecha_inicio', endOfWeek.toIso8601String());

      return response.length;
    } catch (e) {
      debugPrint('Error obteniendo conteo semanal de turnos: $e');
      return 0;
    }
  }

  /// Obtener todas las reglas de composición de cuadrilla
  Future<List<Map<String, dynamic>>> getAllCrewCompositions() async {
    final response = await client
        .from('tb_composicion_cuadrilla')
        .select('*, tb_cargo(nombre_cargo), tb_tipo_servicio(*)')
        .order('id_tipo_servicio');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>?> getVehicleForWorker(String workerId) async {
    try {
      final response = await client
          .from('tb_asignacion_vehiculo')
          .select('*, tb_vehiculos(*)')
          .eq('run_trabajador', workerId)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error obteniendo vehículo para trabajador $workerId: $e');
      return null;
    }
  }

  Future<void> addWorkerToCrew(String crewId, String workerId) async {
    await client.from('tb_cuadrilla_trabajador').insert({
      'id_cuadrilla': int.parse(crewId),
      'run_trabajador': workerId,
      'fecha_asignacion': DateTime.now().toIso8601String(),
    });
  }

  Future<void> removeWorkerFromCrew(String crewId, String workerId) async {
    await client.from('tb_cuadrilla_trabajador').delete().match({
      'id_cuadrilla': int.parse(crewId),
      'run_trabajador': workerId,
    });
  }

  /// Obtener trabajadores de un turno específico
  Future<List<Map<String, dynamic>>> getTurnMembers(int turnId) async {
    try {
      final response = await client
          .from('tb_turno_trabajador')
          .select(
              '*, tb_trabajadores(*, tb_cargo(*), tb_comunas!tb_trabajadores_id_comuna_fkey(*))')
          .eq('id_turno', turnId);

      return List<Map<String, dynamic>>.from(response).map((item) {
        final worker = item['tb_trabajadores'];
        return {
          'id': worker['run_trabajador'],
          'name':
              '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}',
          'role': worker['tb_cargo']?['nombre_cargo'] ?? 'Sin Cargo',
          'commune': worker['tb_comunas']?['nombre_comuna'] ?? 'Desconocida',
        };
      }).toList();
    } catch (e) {
      debugPrint('Error obteniendo miembros de turno: $e');
      return [];
    }
  }

  Future<void> addWorkerToTurn(int turnId, String workerId) async {
    await client.from('tb_turno_trabajador').insert({
      'id_turno': turnId,
      'run_trabajador': workerId,
      'fecha_asignacion': DateTime.now().toIso8601String(),
      'asistencia_confirmada': false,
    });
  }

  Future<void> removeWorkerFromTurn(int turnId, String workerId) async {
    await client.from('tb_turno_trabajador').delete().match({
      'id_turno': turnId,
      'run_trabajador': workerId,
    });
  }

  /// Obtener trabajadores de una cuadrilla específica (Legacy/Fallback)
  Future<List<Map<String, dynamic>>> getCrewMembers(String crewId) async {
    try {
      final response = await client
          .from('tb_cuadrilla_trabajador')
          .select(
              '*, tb_trabajadores(*, tb_cargo(*), tb_comunas!tb_trabajadores_id_comuna_fkey(*))')
          .eq('id_cuadrilla', crewId);

      return List<Map<String, dynamic>>.from(response).map((item) {
        final worker = item['tb_trabajadores'];
        return {
          'id': worker['run_trabajador'],
          'name':
              '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}',
          'role': worker['tb_cargo']?['nombre_cargo'] ?? 'Sin Cargo',
          'commune': worker['tb_comunas']?['nombre_comuna'] ?? 'Desconocida',
        };
      }).toList();
    } catch (e) {
      debugPrint('Error obteniendo miembros de cuadrilla: $e');
      return [];
    }
  }

  /// HU003: Obtener todos los vehículos disponibles
  Future<List<Map<String, dynamic>>> getAvailableVehicles() async {
    try {
      final response = await client
          .from('tb_vehiculos')
          .select('*')
          .eq('estado_vehiculo', 'Operativo'); // Asumiendo columna estado
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error obteniendo vehículos: $e');
      return [];
    }
  }

  /// HU-007: Obtener hitos por planta (Simulado)
  Future<List<Map<String, dynamic>>> getPlantMilestones(String plantId) async {
    await Future.delayed(const Duration(milliseconds: 500)); // Simular latencia

    // Generar hitos aleatorios pero consistentes para la demo
    final seed = int.parse(plantId);
    final now = DateTime.now();

    // Hitos Operativos Reales
    final milestones = [
      {'name': 'Inicio de Jornada', 'offset': -2},
      {'name': 'Salida de Base', 'offset': -1.5},
      {'name': 'Ruta en Curso', 'offset': -1},
      {'name': 'Llegada a Planta', 'offset': 0},
      {'name': 'Ingreso de Turno', 'offset': 0.5},
      {'name': 'Colación', 'offset': 4},
      {'name': 'Salida de Turno', 'offset': 9},
      {'name': 'Regreso a Base', 'offset': 10},
    ];

    return List.generate(milestones.length, (index) {
      final m = milestones[index];
      // Estados: 0: Pendiente, 1: En Progreso, 2: Completado, 3: Atrasado
      int status;
      if (index < 3) {
        status = 2; // Completados
      } else if (index == 3) {
        status = (seed % 2 == 0) ? 1 : 3; // En Progreso o Atrasado (Simulado)
      } else {
        status = 0; // Pendientes
      }

      return {
        'id': 'hito_$index',
        'nombre': m['name'],
        'descripcion': 'Hito operativo: ${m['name']}',
        'estado': status,
        'fecha_estimada': now
            .add(Duration(hours: (m['offset'] as num).toInt()))
            .toIso8601String(),
        'es_critico':
            (index == 3 || index == 4), // Llegada e Ingreso son críticos
      };
    });
  }

  /// HU-010: Obtener horas trabajadas en la semana (Real - Estimado)
  Future<double> getWorkerWeeklyHours(String workerId) async {
    try {
      // 1. Obtener cantidad de turnos reales esta semana
      final shifts = await getWorkerWeeklyShiftCount(workerId, DateTime.now());

      // 2. Calcular horas (Asumiendo 9 horas por turno estándar)
      // En el futuro, esto debería sumar la duración real de cada servicio
      return shifts * 9.0;
    } catch (e) {
      debugPrint('Error calculando horas semanales: $e');
      return 0.0;
    }
  }

  /// HU-011: Obtener certificaciones de un trabajador (Real)
  Future<List<Map<String, dynamic>>> getWorkerCertifications(
      String workerId) async {
    try {
      final response = await client
          .from('tb_trabajador_certificacion')
          .select('*, tb_certificaciones(*)')
          .eq('run_trabajador', workerId);

      return List<Map<String, dynamic>>.from(response).map((c) {
        return {
          'nombre': c['tb_certificaciones']['nombre_certificacion'],
          'fecha_vencimiento': c['fecha_vencimiento'],
          'es_critico': c['tb_certificaciones']['es_critico'],
          'estado': c['estado'],
        };
      }).toList();
    } catch (e) {
      debugPrint('Error obteniendo certificaciones: $e');
      return [];
    }
  }

  /// HU-012: Obtener lista de control de acceso (Real - Basado en Reglas)
  /// Muestra trabajadores bloqueados por:
  /// 1. Exceder límites de turnos (HU-001)
  /// 2. Exceder límites de horas (HU-010)
  /// 3. Certificaciones críticas vencidas (HU-011)
  Future<List<Map<String, dynamic>>> getPlantAccessControlList(
      String plantId) async {
    try {
      // 1. Obtener todos los trabajadores
      final workers = await getWorkers();
      List<Map<String, dynamic>> blockedWorkers = [];
      final now = DateTime.now();

      // 2. Verificar reglas para cada trabajador (Limitado a los primeros 20 para rendimiento)
      for (var w in workers.take(20)) {
        final workerId = w['run_trabajador'];
        final workerName =
            '${w['nombres_trabajador']} ${w['apellidos_trabajador']}';
        final workerRole = w['tb_cargo']['nombre_cargo'];

        // A. Chequear HU-001 (4 turnos)
        final shifts = await getWorkerWeeklyShiftCount(workerId, now);
        if (shifts >= 4) {
          blockedWorkers.add({
            'name': workerName,
            'role': workerRole,
            'reason': 'Límite Semanal Excedido (4 Turnos)',
            'status': 'blocked',
            'expiration': 'Semana Actual',
          });
          continue; // Si ya está bloqueado, pasar al siguiente
        }

        // B. Chequear HU-010 (44 horas)
        final hours = await getWorkerWeeklyHours(workerId);
        if (hours >= 44) {
          blockedWorkers.add({
            'name': workerName,
            'role': workerRole,
            'reason': 'Exceso Horas Extras (>44h)',
            'status': 'blocked',
            'expiration': 'Semana Actual',
          });
          continue;
        }

        // C. Chequear HU-011 (Certificaciones Críticas)
        final certs = await getWorkerCertifications(workerId);
        for (var cert in certs) {
          if (cert['es_critico'] == true) {
            final expirationDate = DateTime.parse(cert['fecha_vencimiento']);
            if (expirationDate.isBefore(now) || cert['estado'] == 'Vencida') {
              blockedWorkers.add({
                'name': workerName,
                'role': workerRole,
                'reason': '${cert['nombre']} Vencida',
                'status': 'blocked',
                'expiration': cert['fecha_vencimiento'],
              });
              break; // Basta con una crítica vencida para bloquear
            }
          }
        }
      }

      return blockedWorkers;
    } catch (e) {
      debugPrint('Error en control de acceso: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> validateWorkerEligibility(
      String workerId, DateTime date) async {
    try {
      // 1. Check Certifications
      final certs = await getWorkerCertifications(workerId);
      for (var cert in certs) {
        if (cert['es_critico'] == true) {
          final expirationDate = DateTime.parse(cert['fecha_vencimiento']);
          if (expirationDate.isBefore(DateTime.now()) ||
              cert['estado'] == 'Vencida') {
            return {
              'isEligible': false,
              'reason': 'Certificación Crítica Vencida: ${cert['nombre']}'
            };
          }
        }
      }

      // 2. Check Weekly Shift Limit (HU001)
      final shiftCount = await getWorkerWeeklyShiftCount(workerId, date);
      if (shiftCount >= 4) {
        return {
          'isEligible': false,
          'reason': 'Límite de Turnos Excedido (4/semana)'
        };
      }

      // 3. Check Daily Availability (HU002)
      final unavailableIds = await getShiftsByDate(date);
      if (unavailableIds.contains(workerId)) {
        return {'isEligible': false, 'reason': 'Ya tiene turno asignado hoy'};
      }

      return {'isEligible': true};
    } catch (e) {
      debugPrint('Error validating worker: $e');
      return {'isEligible': false, 'reason': 'Error de validación'};
    }
  }

  /// HU-012: Obtener servicios activos de planta (Real)
  Future<List<Map<String, dynamic>>> getPlantActiveServices(
      String plantId) async {
    try {
      final response = await client
          .from('tb_servicios')
          .select('''
            *,
            tb_cuadrillas (
              nombre_cuadrilla,
              tb_cuadrilla_trabajador (
                tb_trabajadores (
                  nombres_trabajador,
                  apellidos_trabajador,
                  tb_cargo (nombre_cargo),
                  tb_asignacion_vehiculo (
                    tb_vehiculos (modelo, patente)
                  )
                )
              )
            )
          ''')
          .eq('id_planta', plantId)
          .neq('estado_servicio', 'Terminado') // Solo activos
          .order('fecha_ejecucion', ascending: true);

      return (response as List).map((s) {
        // Encontrar conductor y vehículo
        String driverName = 'Por Asignar';
        String vehicleInfo = 'Sin Vehículo';

        final crew = s['tb_cuadrillas'];
        if (crew != null && crew['tb_cuadrilla_trabajador'] != null) {
          final workers = crew['tb_cuadrilla_trabajador'] as List;
          for (var w in workers) {
            final worker = w['tb_trabajadores'];
            if (worker != null && worker['tb_cargo'] != null) {
              final role = worker['tb_cargo']['nombre_cargo'];
              if (role.toString().toLowerCase() == 'conductor') {
                driverName =
                    '${worker['nombres_trabajador']} ${worker['apellidos_trabajador']}';

                final vehicleAssign = worker['tb_asignacion_vehiculo'] as List?;
                if (vehicleAssign != null && vehicleAssign.isNotEmpty) {
                  final v = vehicleAssign.first['tb_vehiculos'];
                  if (v != null) {
                    vehicleInfo = '${v['modelo']} (${v['patente']})';
                  }
                }
                break;
              }
            }
          }
        }

        return {
          'id': s['id_servicio'].toString(),
          'crew':
              crew != null ? crew['nombre_cuadrilla'] : 'Cuadrilla Desconocida',
          'driver': driverName,
          'vehicle': vehicleInfo,
          'status': s['estado_servicio'] ?? 'Planificado',
          'progress': _calculateProgress(s['estado_servicio'] ?? 'Planificado'),
        };
      }).toList();
    } catch (e) {
      debugPrint('Error obteniendo servicios activos: $e');
      return [];
    }
  }

  double _calculateProgress(String status) {
    switch (status.toLowerCase()) {
      case 'planificado':
        return 0.0;
      case 'en ruta':
        return 0.5;
      case 'en planta':
        return 0.8;
      case 'terminado':
        return 1.0;
      default:
        return 0.1;
    }
  }

  /// Enviar notificación a un trabajador (Simulado)
  Future<void> notifyWorker(String workerId, String message) async {
    try {
      // En un escenario real, esto llamaría a una Edge Function o API de Twilio/WhatsApp
      // await client.functions.invoke('notify-worker', body: {'workerId': workerId, 'message': message});

      // Simulación de delay de red
      await Future.delayed(const Duration(milliseconds: 800));
      debugPrint('Notificación enviada a $workerId: $message');
    } catch (e) {
      debugPrint('Error enviando notificación: $e');
      rethrow;
    }
  }
}
