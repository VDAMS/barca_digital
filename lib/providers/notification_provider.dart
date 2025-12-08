import 'package:crew_management/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationProvider with ChangeNotifier {
  NotificationProvider() {
    subscribeToRealtime();
  }
  final List<Map<String, dynamic>> _alerts = [];
  bool _hasUnread = false;
  bool _isSubscribed = false;

  List<Map<String, dynamic>> get alerts => _alerts;
  bool get hasUnread => _hasUnread;

  Future<void> loadAlerts() async {
    try {
      // Cargar datos en paralelo
      final results = await Future.wait([
        SupabaseService().getAssignments(),
        SupabaseService().getWorkers(),
      ]);

      final assignments = List<Map<String, dynamic>>.from(results[0]);
      final workers = List<Map<String, dynamic>>.from(results[1]);

      await _generateAlerts(assignments, workers);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading alerts: $e');
    }
  }

  void subscribeToRealtime() {
    if (_isSubscribed) return;

    final client = Supabase.instance.client;
    debugPrint('🔌 Intentando suscribir a Realtime...');

    // Usar un solo canal para todas las alertas
    final channel = client.channel('realtime_alerts');

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tb_servicios',
          callback: (payload) {
            debugPrint(
              '🔔 Realtime: Cambio en tb_servicios - ${payload.eventType}',
            );
            loadAlerts();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tb_turno_trabajador',
          callback: (payload) {
            debugPrint(
              '🔔 Realtime: Cambio en tb_turno_trabajador - ${payload.eventType}',
            );
            loadAlerts();
          },
        )
        .subscribe((status, error) {
      debugPrint('📡 Estado de Suscripción: $status');
      if (error != null) {
        debugPrint('❌ Error de Suscripción: $error');
      }
    });

    _isSubscribed = true;

    // Fallback: Polling cada 30 segundos por si Realtime falla
    _startPolling();
  }

  void _startPolling() {
    Future.delayed(const Duration(seconds: 30), () {
      if (!_isSubscribed) return; // Stop if disposed (logic needed)
      debugPrint('🔄 Polling: Verificando alertas...');
      loadAlerts();
      _startPolling();
    });
  }

  Future<void> _generateAlerts(
    List<Map<String, dynamic>> assignments,
    List<Map<String, dynamic>> workers,
  ) async {
    _alerts.clear();
    final now = DateTime.now();

    // 1. Alertas de Servicios (SPOT y Asignaciones)
    for (final item in assignments) {
      final isSpot = item['tb_cuadrillas']?['es_spot'] == true;
      final plantName =
          item['tb_planta']?['nombre_planta'] ?? 'Planta Desconocida';
      final date =
          DateTime.tryParse(item['fecha_solicitud'] ?? '') ?? DateTime.now();
      final timeAgo = _timeAgo(date);

      if (isSpot) {
        _alerts.add({
          'type': 'SPOT',
          'title': 'Alerta SPOT Detectada',
          'message': 'Servicio SPOT en $plantName requiere atención.',
          'time': timeAgo,
          'action': 'Ver Detalle',
          'data': item,
          'timestamp': date,
        });
      } else {
        _alerts.add({
          'type': 'ASSIGNMENT',
          'title': 'Nueva Asignación',
          'message': 'Cuadrilla asignada a $plantName.',
          'time': timeAgo,
          'action': null,
          'data': item,
          'timestamp': date,
        });
      }
    }

    // 2. Alertas de Trabajadores (Certificaciones y Turnos)
    // Limitamos a los primeros 20 para no saturar en esta demo, pero en prod sería paginado o backend-side
    for (final w in workers.take(20)) {
      final workerId = w['run_trabajador'];
      final workerName =
          '${w['nombres_trabajador']} ${w['apellidos_trabajador']}';

      // A. Certificaciones Críticas
      final certs =
          await SupabaseService().getWorkerCertifications(workerId as String);
      for (final cert in certs) {
        if (cert['es_critico'] == true) {
          final expirationDate =
              DateTime.tryParse(cert['fecha_vencimiento'] as String? ?? '') ??
                  now;
          final daysUntil = expirationDate.difference(now).inDays;

          if (daysUntil < 0) {
            _alerts.add({
              'type': 'CRITICAL',
              'title': 'Certificación Vencida',
              'message': '$workerName tiene ${cert['nombre']} vencida.',
              'time': 'Vencida',
              'action': 'Gestionar',
              'timestamp': now, // Prioridad alta
            });
          } else if (daysUntil < 30) {
            _alerts.add({
              'type': 'WARNING',
              'title': 'Certificación por Vencer',
              'message':
                  '$workerName: ${cert['nombre']} vence en $daysUntil días.',
              'time': 'En $daysUntil días',
              'action': 'Gestionar',
              'timestamp': now.subtract(const Duration(hours: 1)),
            });
          }
        }
      }

      // B. Límite de Turnos (HU001)
      final shifts =
          await SupabaseService().getWorkerWeeklyShiftCount(workerId, now);
      if (shifts >= 4) {
        _alerts.add({
          'type': 'WARNING',
          'title': 'Límite de Turnos',
          'message': '$workerName ha alcanzado 4 turnos esta semana.',
          'time': 'Semana Actual',
          'action': 'Revisar',
          'timestamp': now.subtract(const Duration(hours: 2)),
        });
      }
    }

    // Ordenar por fecha (más reciente primero)
    _alerts.sort(
      (a, b) =>
          (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime),
    );

    _hasUnread = _alerts.isNotEmpty;
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 0) return 'Hace ${diff.inDays}d';
    if (diff.inHours > 0) return 'Hace ${diff.inHours}h';
    if (diff.inMinutes > 0) return 'Hace ${diff.inMinutes}m';
    return 'Hace un momento';
  }

  void markAsRead() {
    _hasUnread = false;
    notifyListeners();
  }
}
