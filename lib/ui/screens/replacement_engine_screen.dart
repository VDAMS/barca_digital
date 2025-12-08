import 'package:crew_management/models/replacement_models.dart';
import 'package:crew_management/services/replacement_logic.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/layout/main_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

// --- THEME CONSTANTS (Premium Dark) ---
class BarcaColors {
  // Primary
  static const blue = Color(0xFF0EA5E9); // Neon Blue (Brighter for Dark Mode)
  static const blueDark = Color(0xFF1E40AF);
  static const teal = Color(0xFF14B8A6); // Teal 500

  // Neutral - Dark Mode
  static const background = Color(0xFF0F172A); // Slate 900
  static const surface = Color(0xFF1E293B); // Slate 800
  static const textPrimary = Color(0xFFF8FAFC); // Slate 50
  static const textSecondary = Color(0xFF94A3B8); // Slate 400
  static const border = Color(0xFF334155); // Slate 700

  // Status
  static const success = Color(0xFF10B981); // Emerald
  static const warning = Color(0xFFF59E0B); // Amber
  static const error = Color(0xFFEF4444); // Red
  static const purple = Color(0xFFD946EF); // Fuchsia (Neon)

  // Status Backgrounds (Subtle Dark)
  static const successBg = Color(0xFF064E3B); // Emerald 900
  static const warningBg = Color(0xFF451A03); // Amber 950
  static const errorBg = Color(0xFF450A0A); // Red 950
  static const purpleBg = Color(0xFF4A044E); // Fuchsia 950
  static const blueBg = Color(0xFF0C4A6E); // Sky 900
}

class BarcaShadows {
  static final List<BoxShadow> soft = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
  static final List<BoxShadow> hover = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}

// --- REPLACEMENT ENGINE SCREEN ---

// --- SCREEN --

class ReplacementEngineScreen extends StatefulWidget {
  const ReplacementEngineScreen({super.key});

  @override
  State<ReplacementEngineScreen> createState() =>
      _ReplacementEngineScreenState();
}

class _ReplacementEngineScreenState extends State<ReplacementEngineScreen> {
  // State
  List<UrgentRequest> requests = [];
  List<WorkerAvailability> allWorkers = [];
  bool isLoading = true;
  String? error;

  UrgentRequest? selectedRequest;
  Set<String> notifyingWorkers = {};
  Set<String> notifiedWorkers = {};
  String? confirmedWorkerId;
  String? confirmingWorkerId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final reqsData = await SupabaseService().getOpenSpotRequests();
      final workersData = await SupabaseService().getWorkersForReplacement();

      setState(() {
        requests = reqsData.map(UrgentRequest.fromJson).toList();
        allWorkers = workersData.map(WorkerAvailability.fromJson).toList();

        if (requests.isNotEmpty) {
          selectedRequest = requests[0];
          _calculateMatches(); // Initial calculation
        }
        isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  List<MatchScore> _matches = [];

  // Debug Stats
  int _dropRole = 0;
  int _dropEligibility = 0;
  String _lastDropReason = '';

  // Async Matching with Validation
  Future<void> _calculateMatches() async {
    if (selectedRequest == null) {
      if (mounted) setState(() => _matches = []);
      return;
    }

    final req = selectedRequest!;
    final plantLat = req.plantLocation['lat'] ?? 0.0;
    final plantLng = req.plantLocation['lng'] ?? 0.0;
    final targetDate = req.date; 

    final validMatches = <MatchScore>[];
    
    // Reset counters
    _dropRole = 0;
    _dropEligibility = 0;
    _lastDropReason = '';

    for (final w in allWorkers) {
      // 1. Basic filter by role
      if (w.role != req.requiredRole) {
         _dropRole++;
         continue;
      }

      // 2. HU001/HU002/HU011 Validation
      final eligibility =
          await SupabaseService().validateWorkerEligibility(w.id, targetDate);
      if (!eligibility['isEligible']) {
        _dropEligibility++;
        _lastDropReason = '${w.name}: ${eligibility['reason']}';
        continue;
      }

      // 3. Calc Distance
      final dist =
          ReplacementLogic.calculateDistance(w.lat, w.lng, plantLat, plantLng);
      final wWithDist =
          w.copyWith(distanceToPlant: double.parse(dist.toStringAsFixed(1)));

      // 4. Score
      validMatches.add(ReplacementLogic.calculateMatchScore(wWithDist, req));
    }

    validMatches.sort((a, b) {
      if (a.canAssign && !b.canAssign) return -1;
      if (!a.canAssign && b.canAssign) return 1;
      return b.totalScore.compareTo(a.totalScore);
    });

    if (mounted) {
      setState(() {
        _matches = validMatches;
      });
    }
  }

  // Helper getter to keep older code working if they access matches (renamed to avoid conflict)
  List<MatchScore> get matches => _matches;

  // Real Notification Flow
  Future<void> _notifyWorker(String workerId) async {
    setState(() => notifyingWorkers.add(workerId));

    // Real call to Supabase Edge Function
    // We assume the message is standard for now
    final success = await SupabaseService().notifyWorker(workerId,
        'Tienes una oferta de turno urgente. Responde SI para aceptar.');

    if (mounted) {
      setState(() {
        notifyingWorkers.remove(workerId);
        if (success) {
          notifiedWorkers.add(workerId);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Notificación enviada por WhatsApp'),
              backgroundColor: BarcaColors.successBg,
              showCloseIcon: true,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Error al enviar notificación'),
                backgroundColor: BarcaColors.error,
                showCloseIcon: true),
          );
        }
      });
    }
  }

  void _showAcceptanceDialog(String workerId) {
    if (matches.isEmpty) return; // Safety check
    try {
      final match = matches.firstWhere((m) => m.worker.id == workerId);
      final worker = match.worker;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: BarcaColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: BarcaColors.border)),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: BarcaColors.success, size: 28),
              SizedBox(width: 8),
              Text('¡Match Encontrado!',
                  style: TextStyle(color: BarcaColors.textPrimary)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('El trabajador ${worker.name} ha aceptado el turno.',
                  style: const TextStyle(
                      fontSize: 16, color: BarcaColors.textPrimary)),
              const SizedBox(height: 12),
              _WorkerMiniCard(worker: worker),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar',
                  style: TextStyle(color: BarcaColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => confirmedWorkerId = workerId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BarcaColors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirmar Asignación'),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint('Error showing dialog: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      selectedIndex: 6,
      child: ColoredBox(
        color: BarcaColors.background,
        child: Row(
          children: [
            // LEFT PANEL: REQUEST LIST (Master)
            Container(
              width: 350,
              decoration: const BoxDecoration(
                color: BarcaColors.surface,
                border: Border(right: BorderSide(color: BarcaColors.border)),
              ),
              child: Column(
                children: [
                  _buildSidebarHeader(),
                  Expanded(
                    child: isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                                color: BarcaColors.blue))
                        : requests.isEmpty
                            ? const Center(
                                child: Text('No hay solicitudes pendientes',
                                    style: TextStyle(
                                        color: BarcaColors.textSecondary)))
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: requests.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, index) {
                                  final req = requests[index];
                                  return _RequestListItem(
                                    request: req,
                                    isSelected: selectedRequest?.id == req.id,
                                    onTap: () => setState(() {
                                      selectedRequest = req;
                                      confirmedWorkerId =
                                          null; // Reset on switch
                                      notifiedWorkers.clear();
                                      _calculateMatches(); // Recalculate on switch
                                    }),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),

            // RIGHT PANEL: CONTENT (Detail)
            Expanded(
              child: selectedRequest == null
                  ? const Center(child: Text('Seleccione una solicitud'))
                  : _buildRightPanel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: BarcaColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: BarcaColors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.bolt_rounded,
                          color: BarcaColors.blue, size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Flexible(
                        child: Text('Motor de\nReemplazos',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                height: 1.1))),
                  ],
                ),
              ),
              // [ACTION] Botón para crear solicitud real
              Tooltip(
                message: 'Nueva Solicitud Urgente',
                child: IconButton(
                  icon: const Icon(Icons.add_circle_outline,
                      color: BarcaColors.blue),
                  onPressed: () async {
                    final success = await showDialog<bool>(
                      context: context,
                      builder: (_) => const _CreateUrgentRequestDialog(),
                    );
                    if (success ?? false) {
                      _loadData(); // Recargar datos
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Solicitud creada y procesada')));
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(
              hintText: 'Buscar solicitud...',
              hintStyle: const TextStyle(color: BarcaColors.textSecondary),
              prefixIcon: const Icon(Icons.search,
                  size: 20, color: BarcaColors.textSecondary),
              filled: true,
              fillColor: BarcaColors.background,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(),
            ),
            style:
                const TextStyle(fontSize: 14, color: BarcaColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildRightPanel() {
    final req = selectedRequest!;
    final topCandidates = matches;

    return Column(
      children: [
        // Detail Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          decoration: const BoxDecoration(
            color: BarcaColors.surface,
            border: Border(bottom: BorderSide(color: BarcaColors.border)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _StatusChip(
                        label: req.type == RequestType.spot
                            ? 'Servicio SPOT'
                            : 'Reemplazo',
                        color: req.type == RequestType.spot
                            ? BarcaColors.purple
                            : BarcaColors.blue,
                        bgColor: req.type == RequestType.spot
                            ? BarcaColors.purpleBg
                            : BarcaColors.blueBg,
                      ),
                      const SizedBox(width: 8),
                      if (req.priority == RequestPriority.critical)
                        const _StatusChip(
                            label: 'Crítico',
                            color: BarcaColors.error,
                            bgColor: BarcaColors.errorBg),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${req.requiredRole.name.toUpperCase()} en ${req.plant}',
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: BarcaColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 16, color: BarcaColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${DateFormat('dd MMM HH:mm').format(DateTime.parse(req.startDateTime))} (${req.estimatedHours}h)',
                        style: const TextStyle(
                            color: BarcaColors.textSecondary, fontSize: 14),
                      ),
                      const SizedBox(width: 16),
                      const Icon(Icons.business,
                          size: 16, color: BarcaColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(req.client,
                          style: const TextStyle(
                              color: BarcaColors.textSecondary, fontSize: 14)),
                    ],
                  ),
                ],
              ),
              // Main Action
              if (confirmedWorkerId != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                      color: BarcaColors.successBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: BarcaColors.success)),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: BarcaColors.success),
                      SizedBox(width: 8),
                      Text('CUBIERTO',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: BarcaColors.success)),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(req.timeToResolve / 60).floor()}h ${req.timeToResolve % 60}m restantes',
                      style: const TextStyle(
                          color: BarcaColors.error,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text('SLA de Respuesta',
                        style: TextStyle(
                            fontSize: 12, color: BarcaColors.textSecondary)),
                  ],
                ),
            ],
          ),
        ),

        // Main Content Area (Candidates)
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (confirmedWorkerId != null)
                  _ConfirmedState(
                      worker: allWorkers
                          .firstWhere((w) => w.id == confirmedWorkerId))
                else ...[
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Resultados de Búsqueda Inteligente',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: BarcaColors.textPrimary)),
                      SizedBox(height: 4),
                      Text('Ordenados por compatibilidad y distancia',
                          style: TextStyle(color: BarcaColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (topCandidates.isEmpty)
                    _buildEmptyState()
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: topCandidates.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (_, index) {
                        final match = topCandidates[index];
                        return _CandidateCard(
                          match: match,
                          rank: index + 1,
                          isNotifying:
                              notifyingWorkers.contains(match.worker.id),
                          isNotified: notifiedWorkers.contains(match.worker.id),
                          onNotify: () => _notifyWorker(match.worker.id),
                        )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: (100 * index).ms)
                            .slideX(begin: 0.1, end: 0);
                      },
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          const Icon(Icons.person_off_outlined, size: 60, color: BarcaColors.border),
          const SizedBox(height: 16),
          const Text('No se encontraron candidatos',
              style: TextStyle(fontSize: 16, color: BarcaColors.textSecondary)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: BarcaColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: BarcaColors.border),
            ),
            child: Text(
              'Debug Info:\nTotal Workers: ${allWorkers.length}\nRole Mismatch: $_dropRole\nIneligible: $_dropEligibility\nLast Reason: $_lastDropReason',
              style: const TextStyle(fontSize: 10, color: BarcaColors.textSecondary, fontFamily: 'monospace'),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

// --- WIDGETS ---

class _RequestListItem extends StatelessWidget {
  const _RequestListItem(
      {required this.request, required this.isSelected, required this.onTap});
  final UrgentRequest request;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCritical = request.priority == RequestPriority.critical;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? BarcaColors.blue.withOpacity(0.1)
              : BarcaColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected ? BarcaColors.blue : Colors.transparent),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatusChip(
                  label:
                      request.type == RequestType.spot ? 'SPOT' : 'Reemplazo',
                  color: request.type == RequestType.spot
                      ? BarcaColors.purple
                      : BarcaColors.blue,
                  bgColor: Colors.transparent,
                  isSmall: true,
                ),
                if (isCritical)
                  const Icon(Icons.warning_rounded,
                      size: 16, color: BarcaColors.error),
              ],
            ),
            const SizedBox(height: 8),
            Text(request.plant,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? BarcaColors.blue
                        : BarcaColors.textPrimary)),
            Text(request.requiredRole.name.toUpperCase(),
                style: const TextStyle(
                    fontSize: 12, color: BarcaColors.textSecondary)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.timer,
                    size: 12, color: BarcaColors.textSecondary),
                const SizedBox(width: 4),
                Text('${request.timeToResolve}m',
                    style: const TextStyle(
                        fontSize: 12, color: BarcaColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard(
      {required this.match,
      required this.rank,
      required this.isNotifying,
      required this.isNotified,
      required this.onNotify});
  final MatchScore match;
  final int rank;
  final bool isNotifying;
  final bool isNotified;
  final VoidCallback onNotify;

  @override
  Widget build(BuildContext context) {
    final worker = match.worker;
    final score = match.totalScore;

    // Determine Color based on score
    final scoreColor = score >= 80
        ? BarcaColors.success
        : (score >= 60 ? BarcaColors.warning : Colors.grey);

    return Container(
      decoration: BoxDecoration(
        color: BarcaColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: BarcaShadows.soft,
        border: Border.all(color: BarcaColors.border),
      ),
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left: Rank & Avatar
          Column(
            children: [
              Text('#$rank',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: BarcaColors.textSecondary,
                      fontSize: 16)),
              const SizedBox(height: 8),
              CircleAvatar(
                radius: 28,
                backgroundColor: scoreColor.withOpacity(0.1),
                child: Text(worker.avatar,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: scoreColor)),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: scoreColor, borderRadius: BorderRadius.circular(10)),
                child: Text('$score%',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(width: 24),

          // Center: Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(worker.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: BarcaColors.textPrimary)),
                        Text(
                            '${worker.role.name.toUpperCase()} • ${worker.location}',
                            style: const TextStyle(
                                color: BarcaColors.textSecondary)),
                      ],
                    ),
                    // Action Button
                    ElevatedButton.icon(
                      onPressed: isNotifying || isNotified ? null : onNotify,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isNotified ? BarcaColors.success : BarcaColors.blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        disabledBackgroundColor: isNotified
                            ? BarcaColors.successBg
                            : Colors.grey[100],
                        disabledForegroundColor:
                            isNotified ? BarcaColors.success : Colors.grey,
                      ),
                      icon: isNotifying
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: BarcaColors.blue))
                          : Icon(isNotified ? Icons.check : Icons.send,
                              size: 18),
                      label: Text(
                        isNotifying
                            ? 'Enviando...'
                            : (isNotified ? 'Notificado' : 'Notificar'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Score Factors (Why?)
                Row(
                  children: [
                    _FactorBadge(
                        icon: Icons.check_circle,
                        text: 'Disponible',
                        isGood: match.breakdown.availability > 0),
                    const SizedBox(width: 12),
                    _FactorBadge(
                        icon: Icons.verified,
                        text: 'Certificaciones',
                        isGood: match.breakdown.certifications == 20),
                    const SizedBox(width: 12),
                    _FactorBadge(
                        icon: Icons.near_me,
                        text: '${worker.distanceToPlant}km',
                        isGood: worker.distanceToPlant < 20),
                    const SizedBox(width: 12),
                    if (worker.preferredByClient)
                      const _FactorBadge(
                          icon: Icons.star,
                          text: 'Preferido Cliente',
                          isGood: true,
                          colorOverride: BarcaColors.warning),
                  ],
                ),

                if (match.alerts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: BarcaColors.warningBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withOpacity(0.3)),
                    ),
                    child: Text(match.alerts.join(', '),
                        style:
                            TextStyle(color: Colors.orange[800], fontSize: 12)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmedState extends StatelessWidget {
  const _ConfirmedState({required this.worker});
  final WorkerAvailability worker;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: BarcaColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BarcaColors.success, width: 2),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
                color: BarcaColors.successBg, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded,
                size: 40, color: BarcaColors.success),
          ),
          const SizedBox(height: 20),
          const Text('¡Problema Resuelto!',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: BarcaColors.success)),
          const SizedBox(height: 8),
          Text(
            'Se ha asignado a ${worker.name} para este servicio.',
            style:
                const TextStyle(fontSize: 16, color: BarcaColors.textSecondary),
          ),
          const SizedBox(height: 32),
          _WorkerMiniCard(worker: worker),
        ],
      ),
    );
  }
}

class _WorkerMiniCard extends StatelessWidget {
  const _WorkerMiniCard({required this.worker});
  final WorkerAvailability worker;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BarcaColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
              backgroundColor: BarcaColors.border,
              child: Text(worker.avatar,
                  style: const TextStyle(color: BarcaColors.textPrimary))),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(worker.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: BarcaColors.textPrimary)),
              Text(worker.phone,
                  style: const TextStyle(color: BarcaColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(
      {required this.label,
      required this.color,
      required this.bgColor,
      this.isSmall = false});
  final String label;
  final Color color;
  final Color bgColor;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 8 : 12, vertical: isSmall ? 2 : 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: isSmall ? 10 : 12)),
    );
  }
}

class _FactorBadge extends StatelessWidget {
  const _FactorBadge(
      {required this.icon,
      required this.text,
      required this.isGood,
      this.colorOverride});
  final IconData icon;
  final String text;
  final bool isGood;
  final Color? colorOverride;

  @override
  Widget build(BuildContext context) {
    final color = colorOverride ??
        (isGood ? BarcaColors.teal : BarcaColors.textSecondary);
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(text,
            style: TextStyle(
                color: color,
                fontWeight: isGood ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13)),
      ],
    );
  }
}

class _CreateUrgentRequestDialog extends StatefulWidget {
  const _CreateUrgentRequestDialog();

  @override
  State<_CreateUrgentRequestDialog> createState() =>
      _CreateUrgentRequestDialogState();
}

class _CreateUrgentRequestDialogState
    extends State<_CreateUrgentRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  List<Map<String, dynamic>> _activeCrews = [];
  bool _isLoading = false;
  int? _selectedCrewId;
  int? _selectedPlantId;
  String? _selectedPlantName;
  String _selectedRole = 'Operario';

  @override
  void initState() {
    super.initState();
    _loadCrews();
  }

  Future<void> _loadCrews() async {
    final crews = await SupabaseService().getActiveCrews();
    if (mounted) {
      setState(() {
        _activeCrews = crews;
        // Optional: Pre-select first
        if (_activeCrews.isNotEmpty) {
          _selectCrew(_activeCrews[0]);
        }
      });
    }
  }

  void _selectCrew(Map<String, dynamic> crew) {
    setState(() {
      _selectedCrewId = crew['id_cuadrilla'];
      // Extract plant info from joined service
      final services = crew['tb_servicios'] as List;
      if (services.isNotEmpty) {
        final s = services[0];
        _selectedPlantId = s['id_planta'];
        _selectedPlantName =
            s['tb_planta']?['nombre_planta'] ?? 'Planta Desconocida';
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _selectedCrewId == null) return;

    setState(() => _isLoading = true);
    try {
      await SupabaseService().createReplacementRequest(
        originalCrewId: _selectedCrewId!,
        plantId: _selectedPlantId!,
        roleName: _selectedRole,
        reason: _reasonController.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BarcaColors.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BarcaColors.border)),
      title: const Row(
        children: [
          Icon(Icons.report_problem_rounded,
              color:
                  BarcaColors.warningBg), // Using warning color for visual cue
          SizedBox(width: 10),
          Text('Reportar Ausencia / Reemplazo',
              style: TextStyle(color: BarcaColors.textPrimary, fontSize: 18)),
        ],
      ),
      content: SizedBox(
        width: 450,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Seleccione la Cuadrilla Afectada:',
                  style: TextStyle(
                      color: BarcaColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: _selectedCrewId,
                dropdownColor: BarcaColors.surface,
                isExpanded: true,
                style: const TextStyle(color: BarcaColors.textPrimary),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: BarcaColors.background,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: _activeCrews.map((c) {
                  final services = c['tb_servicios'] as List;
                  final plant = services.isNotEmpty
                      ? services[0]['tb_planta']['nombre_planta']
                      : 'Sin Planta';
                  return DropdownMenuItem(
                    value: c['id_cuadrilla'] as int,
                    child: Text('${c['nombre_cuadrilla']} ($plant)',
                        overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (val) {
                  final crew =
                      _activeCrews.firstWhere((c) => c['id_cuadrilla'] == val);
                  _selectCrew(crew);
                },
                hint: const Text('Cargando cuadrillas...',
                    style: TextStyle(color: BarcaColors.textSecondary)),
              ),
              if (_selectedPlantName != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.business,
                        size: 16, color: BarcaColors.blue),
                    const SizedBox(width: 8),
                    Text('Planta: $_selectedPlantName',
                        style: const TextStyle(
                            color: BarcaColors.blue,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                dropdownColor: BarcaColors.surface,
                style: const TextStyle(color: BarcaColors.textPrimary),
                decoration: const InputDecoration(
                    labelText: 'Rol a Reemplazar',
                    labelStyle: TextStyle(color: BarcaColors.textSecondary)),
                items: ['Operario', 'Conductor', 'Supervisor', 'Ayudante']
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(r),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedRole = val!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _reasonController,
                style: const TextStyle(color: BarcaColors.textPrimary),
                decoration: const InputDecoration(
                    labelText: 'Motivo de la Falta',
                    labelStyle: TextStyle(color: BarcaColors.textSecondary)),
                validator: (v) => v?.isEmpty ?? true ? 'Ingrese motivo' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar',
                style: TextStyle(color: BarcaColors.textSecondary))),
        ElevatedButton.icon(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
              backgroundColor: BarcaColors.blue, foregroundColor: Colors.white),
          icon: _isLoading
              ? const SizedBox.shrink()
              : const Icon(Icons.search_rounded),
          label: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Buscar Reemplazo'),
        ),
      ],
    );
  }
}
