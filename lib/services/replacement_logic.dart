import 'dart:math' as math;

import 'package:crew_management/models/replacement_models.dart';

// If you have Phosphor or other icon packages, import them.
// Using Material Icons for now as fallback.

/// Helper to parse ISO strings safely
DateTime? parseIso(String? iso) => iso != null ? DateTime.tryParse(iso) : null;

class ReplacementLogic {
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    // Haversine implementation
    const p = 0.017453292519943295; // Math.PI / 180
    final a = 0.5 -
        (math.cos((lat2 - lat1) * p) / 2) +
        math.cos(lat1 * p) *
            math.cos(lat2 * p) *
            (1 - math.cos((lon2 - lon1) * p)) /
            2;
    return 12742 * math.asin(math.sqrt(a)); // 2 * R; R = 6371 km
  }

  static MatchScore calculateMatchScore(
    WorkerAvailability worker,
    UrgentRequest request,
  ) {
    final breakdown = ScoreBreakdown();
    final alerts = <String>[];
    final blockingReasons = <String>[];

    // ===== 1. DISPONIBILIDAD (0-25) =====
    if (worker.status == WorkerStatus.available) {
      breakdown.availability = 25;
    } else if (worker.status == WorkerStatus.assigned) {
      blockingReasons.add('Ya está asignado a otro servicio');
    } else if (worker.status == WorkerStatus.onLeave) {
      blockingReasons.add('Está con licencia/vacaciones');
    } else if (worker.status == WorkerStatus.blocked) {
      blockingReasons.add('Bloqueado por restricciones');
    }

    // Restricción 45h semanales
    final hoursAfter = worker.hoursThisWeek + request.estimatedHours;
    if (hoursAfter > 45) {
      blockingReasons.add('Excedería 45h semanales (${hoursAfter}h)');
      breakdown.availability = 0;
    } else if (hoursAfter > 40) {
      alerts.add('Cerca del límite (${hoursAfter}h/45h)');
      breakdown.availability *= 0.7; // Penalización
    }

    // Restricción 12h descanso
    if (worker.lastShiftEnd != null) {
      final lastShift = parseIso(worker.lastShiftEnd)!;
      final nextShift = parseIso(request.startDateTime)!;

      // More precise calculation using minutes / 60
      final diffHoursPrecise = nextShift.difference(lastShift).inMinutes / 60.0;

      if (diffHoursPrecise < 12) {
        blockingReasons.add(
          'Requiere descanso (solo ${diffHoursPrecise.toStringAsFixed(1)}h desde último turno)',
        );
        breakdown.availability = 0;
      }
    }

    // Días consecutivos
    if (worker.consecutiveDays >= 6) {
      alerts.add('${worker.consecutiveDays} días consecutivos trabajados');
      breakdown.availability *= 0.8;
    }

    // ===== 2. EXPERIENCIA (0-25) =====
    if (worker.experienceWithClient > 30) {
      breakdown.experience = 25;
    } else if (worker.experienceWithClient > 15) {
      breakdown.experience = 20;
    } else if (worker.experienceWithClient > 5) {
      breakdown.experience = 15;
    } else {
      breakdown.experience = 10;
    }

    // Bonus reciente
    if (worker.lastWorkedAtPlant != null) {
      final lastWorked = parseIso(worker.lastWorkedAtPlant)!;
      final daysSince = DateTime.now().difference(lastWorked).inDays;
      if (daysSince <= 7) {
        breakdown.experience += 5;
      }
    }

    // Rating (0-5)
    breakdown.experience += worker.rating;
    if (breakdown.experience > 25) breakdown.experience = 25;

    // ===== 3. CERTIFICACIONES (0-20) =====
    // Check required
    var hasAllCerts = true;
    for (final reqCert in request.requiredCertifications) {
      // Find if worker has this cert and is valid
      final found = worker.certifications.any(
        (c) => c.name == reqCert && c.status != CertStatus.expired,
      );
      if (!found) {
        hasAllCerts = false;
        // Could track which one is missing
      }
    }

    if (!hasAllCerts) {
      // Find missing names
      final missing = request.requiredCertifications
          .where(
            (req) => !worker.certifications
                .any((c) => c.name == req && c.status != CertStatus.expired),
          )
          .join(', ');

      blockingReasons.add('Falta certificación: $missing');
    } else {
      breakdown.certifications = 20;

      // Check expiring
      final expiring = worker.certifications
          .where((c) => c.status == CertStatus.expiringSoon);
      if (expiring.isNotEmpty) {
        alerts.add('Certificación por vencer: ${expiring.first.name}');
      }
    }

    // ===== 4. UBICACIÓN (0-15) =====
    if (worker.distanceToPlant <= 10) {
      breakdown.location = 15;
    } else if (worker.distanceToPlant <= 20) {
      breakdown.location = 12;
    } else if (worker.distanceToPlant <= 40) {
      breakdown.location = 8;
    } else {
      breakdown.location = 5;
      alerts.add('Lejos de la planta (${worker.distanceToPlant}km)');
    }

    // ===== 5. CLIENTE (0-15) =====
    if (worker.blacklistedByClient) {
      blockingReasons.add('No autorizado por cliente');
    } else if (worker.preferredByClient) {
      breakdown.clientPreference = 15;
    } else {
      breakdown.clientPreference = 7;
    }

    // Total
    final total = breakdown.availability +
        breakdown.experience +
        breakdown.certifications +
        breakdown.location +
        breakdown.clientPreference;

    return MatchScore(
      worker: worker,
      totalScore: total.round(),
      breakdown: breakdown,
      alerts: alerts,
      canAssign: blockingReasons.isEmpty,
      blockingReasons: blockingReasons,
    );
  }
}
