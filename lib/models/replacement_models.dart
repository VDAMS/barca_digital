// Enums based on TS interfaces
enum CertStatus { valid, expiringSoon, expired }

enum WorkerRole { supervisor, chofer, operario }

enum WorkerStatus { available, assigned, onLeave, blocked }

enum RequestType { spot, replacement }

enum RequestPriority { critical, high, medium }

enum ShiftType { dia, noche }

// --- Models ---

class Certification {
  Certification({
    required this.name,
    required this.expiryDate,
    required this.status,
  });

  factory Certification.fromJson(Map<String, dynamic> json) {
    final certDef = json['tb_certificaciones'] ?? {};
    final expiry = json['fecha_vencimiento'] ?? '';
    final now = DateTime.now();
    final expDate = DateTime.tryParse(expiry) ?? now;

    var status = CertStatus.valid;
    if (expDate.isBefore(now)) {
      status = CertStatus.expired;
    } else if (expDate.difference(now).inDays < 30) {
      status = CertStatus.expiringSoon;
    }

    return Certification(
      name: certDef['nombre_certificacion'] ?? 'Desconocida',
      expiryDate: expiry,
      status: status,
    );
  }
  final String name;
  final String expiryDate; // ISO String
  final CertStatus status;
}

class WorkerAvailability {
  WorkerAvailability({
    required this.id,
    required this.name,
    required this.avatar,
    required this.role,
    required this.phone,
    required this.location,
    required this.distanceToPlant,
    required this.certifications,
    required this.experienceWithClient,
    required this.rating,
    required this.status,
    required this.hoursThisWeek,
    required this.consecutiveDays,
    required this.preferredByClient,
    required this.blacklistedByClient,
    required this.skills,
    this.lat = 0.0,
    this.lng = 0.0,
    this.lastWorkedAtPlant,
    this.currentAssignment,
    this.lastShiftEnd,
  });

  factory WorkerAvailability.fromJson(Map<String, dynamic> json) {
    final cargo =
        json['tb_cargo']?['nombre_cargo']?.toString().toLowerCase() ?? '';
    var role = WorkerRole.operario;
    if (cargo.contains('conductor') || cargo.contains('chofer')) {
      role = WorkerRole.chofer;
    }
    if (cargo.contains('supervisor') || cargo.contains('jefe')) {
      role = WorkerRole.supervisor;
    }

    final comuna = json['tb_comunas'] ?? {};
    final lat = (comuna['latitud'] as num?)?.toDouble() ?? 0.0;
    final lng = (comuna['longitud'] as num?)?.toDouble() ?? 0.0;

    final certsList = (json['tb_trabajador_certificacion'] as List?) ?? [];

    // Generar iniciales
    final nombres = json['nombres_trabajador']?.toString() ?? '';
    final apellidos = json['apellidos_trabajador']?.toString() ?? '';
    var avatar = '??';
    try {
      if (nombres.isNotEmpty && apellidos.isNotEmpty) {
        avatar = '${nombres[0]}${apellidos[0]}'.toUpperCase();
      }
    } catch (_) {}

    return WorkerAvailability(
      id: json['run_trabajador'].toString(),
      name: '$nombres $apellidos',
      avatar: avatar,
      role: role,
      phone: json['celular'] ?? '',
      location: comuna['nombre_comuna'] ?? 'Desconocida',
      lat: lat,
      lng: lng,
      distanceToPlant: 0, // Se actualizará al comparar
      certifications: certsList.map((c) => Certification.fromJson(c)).toList(),
      experienceWithClient: 10, // Mock for now, DB field missing
      rating: 4.5, // Mock for now
      status: WorkerStatus.available, // Logic needs check assignments
      hoursThisWeek: 0, // Requires complex calculation logic outside
      consecutiveDays: 0,
      preferredByClient: false,
      blacklistedByClient: false,
      skills: ['General'],
    );
  }
  final String id;
  final String name;
  final String avatar;
  final WorkerRole role;
  final String phone;

  // Location
  final String location;
  final double lat; // NEW
  final double lng; // NEW
  final double distanceToPlant; // km (Calculated later or 0 init)

  // Certs
  final List<Certification> certifications;

  // Experience
  final int experienceWithClient;
  final String? lastWorkedAtPlant; // ISO
  final double rating;

  // Availability & Restrictions
  final WorkerStatus status;
  final String? currentAssignment;
  final int hoursThisWeek;
  final String? lastShiftEnd; // Timestamp
  final int consecutiveDays;

  // Client Preferences
  final bool preferredByClient;
  final bool blacklistedByClient;

  // Skills
  final List<String> skills;

  WorkerAvailability copyWith({
    double? distanceToPlant,
    WorkerStatus? status,
    int? hoursThisWeek,
  }) {
    return WorkerAvailability(
      id: id,
      name: name,
      avatar: avatar,
      role: role,
      phone: phone,
      location: location,
      lat: lat,
      lng: lng,
      distanceToPlant: distanceToPlant ?? this.distanceToPlant,
      certifications: certifications,
      experienceWithClient: experienceWithClient,
      rating: rating,
      status: status ?? this.status,
      hoursThisWeek: hoursThisWeek ?? this.hoursThisWeek,
      consecutiveDays: consecutiveDays,
      preferredByClient: preferredByClient,
      blacklistedByClient: blacklistedByClient,
      skills: skills,
      lastWorkedAtPlant: lastWorkedAtPlant,
      lastShiftEnd: lastShiftEnd,
      currentAssignment: currentAssignment,
    );
  }
}

class UrgentRequest {
  UrgentRequest({
    required this.id,
    required this.type,
    required this.client,
    required this.plant,
    required this.plantLocation,
    required this.requiredRole,
    required this.requiredCertifications,
    required this.shift,
    required this.startDateTime,
    required this.estimatedHours,
    required this.priority,
    required this.createdAt,
    required this.timeToResolve,
    this.reason,
  });

  factory UrgentRequest.fromJson(Map<String, dynamic> json) {
    // Mapping from tb_servicios + tb_cuadrillas join
    final crew = json['tb_cuadrillas'] ?? {};
    final plantData = json['tb_planta'] ?? {};
    final loc = plantData['tb_locacion'] ?? {};
    final plantLat = (loc['latitud'] as num?)?.toDouble() ?? 0.0;
    final plantLng = (loc['longitud'] as num?)?.toDouble() ?? 0.0;

    final serviceType = json['tb_tipo_servicio']?['nombre_tipo_servicio'] ?? '';
    var type = RequestType.spot;
    if (serviceType.toString().toLowerCase().contains('reemplazo')) {
      type = RequestType.replacement;
    }

    final date = DateTime.parse(json['fecha_ejecucion']);
    final created = DateTime.parse(json['fecha_solicitud']);
    final minutesElapsed = DateTime.now().difference(created).inMinutes;
    // Asumimos SLA de 4 horas (240 min)
    final timeRemaining = 240 - minutesElapsed;

    return UrgentRequest(
      id: json['id_servicio'].toString(),
      type: type,
      client: 'CMPC', // Hardcoded or derived/joined
      plant: plantData['nombre_planta'] ?? 'Planta Desconocida',
      plantLocation: {'lat': plantLat, 'lng': plantLng},
      requiredRole: WorkerRole
          .operario, // Default, logic should infer from crew composition
      requiredCertifications: [], // Need logic to determine this
      shift: date.hour >= 20 || date.hour < 8 ? ShiftType.noche : ShiftType.dia,
      startDateTime: json['fecha_ejecucion'],
      estimatedHours: 9,
      priority: RequestPriority.high,
      reason: crew['motivo_emergencia'] ?? 'Solicitud Operativa',
      createdAt: json['fecha_solicitud'],
      timeToResolve: timeRemaining > 0 ? timeRemaining : 0, // Minutes Remaining
    );
  }
  final String id;
  final RequestType type;
  final String client;
  final String plant;
  final Map<String, double> plantLocation; // {lat, lng}
  final WorkerRole requiredRole;
  final List<String> requiredCertifications;
  final ShiftType shift;
  final String startDateTime;
  final int estimatedHours;
  final RequestPriority priority;
  final String? reason;
  final String createdAt;
  final int timeToResolve; // minutes

  DateTime get date => DateTime.parse(startDateTime);
}

class ScoreBreakdown {
  // 0-15

  ScoreBreakdown({
    this.availability = 0,
    this.experience = 0,
    this.certifications = 0,
    this.location = 0,
    this.clientPreference = 0,
  });
  double availability; // 0-25
  double experience; // 0-25
  double certifications; // 0-20
  double location; // 0-15
  double clientPreference;
}

class MatchScore {
  MatchScore({
    required this.worker,
    required this.totalScore,
    required this.breakdown,
    required this.alerts,
    required this.canAssign,
    required this.blockingReasons,
  });
  final WorkerAvailability worker;
  final int totalScore; // 0-100
  final ScoreBreakdown breakdown;
  final List<String> alerts;
  final bool canAssign;
  final List<String> blockingReasons;
}
