import 'package:crew_management/ui/screens/smart_crew_creator_screen.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:crew_management/ui/screens/mass_crew_planner_screen.dart'; // Import Mass Planner

class AIAssistantWidget extends StatefulWidget {
  const AIAssistantWidget({super.key});

  @override
  State<AIAssistantWidget> createState() => _AIAssistantWidgetState();
}

class _AIAssistantWidgetState extends State<AIAssistantWidget> {
  bool _isOpen = false;
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [
    {
      'isUser': false,
      'text':
          'Hola! Soy tu Copiloto Inteligente 🤖. ¿En qué te puedo ayudar hoy? Di "Necesito gente en Laja" para probar.',
      'action': null,
    },
  ];

  bool _isTyping = false;

  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    final userText = _controller.text;
    setState(() {
      _messages.add({'isUser': true, 'text': userText, 'action': null});
      _controller.clear();
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      // API call to Supabase Edge Function
      final response = await Supabase.instance.client.functions.invoke(
        'crew-ai-agent',
        body: {
          'messages': [
            {'role': 'user', 'content': userText},
          ],
        },
      );

      final data = response.data;

      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add({
            'isUser': false,
            'text': data['content'],
            'action': data['action'], // JSON Object with action data
          });
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add({
            'isUser': false,
            'text': 'Error al conectar con la IA: $e',
            'action': null,
          });
        });
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 24,
      right: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Chat Window
          if (_isOpen) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              width: 380, // Slightly wider for actions
              height: 550,
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppTheme.neonBlue.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.neonBlue.withValues(alpha: 0.1),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          color: AppTheme.neonBlue,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Copiloto IA',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white54,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _isOpen = false),
                        ),
                      ],
                    ),
                  ),

                  // Messages Area
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length + (_isTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _messages.length) {
                          return _buildTypingIndicator();
                        }
                        final msg = _messages[index];
                        return Column(
                          children: [
                            _buildMessageBubble(msg),
                            if (msg['action'] != null) ...[
                              const SizedBox(height: 8),
                              _buildActionBubble(
                                msg['action'] as Map<String, dynamic>,
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        );
                      },
                    ),
                  ),

                  // Input Area
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: AppTheme.textGrey.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            style: GoogleFonts.outfit(color: Colors.white),
                            onSubmitted: (_) => _sendMessage(),
                            decoration: InputDecoration(
                              hintText: 'Ej: "Necesito cuadrilla en Laja"',
                              hintStyle:
                                  GoogleFonts.outfit(color: Colors.white30),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.send_rounded,
                            color: AppTheme.neonBlue,
                          ),
                          onPressed: _sendMessage,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .scale(duration: 300.ms, curve: Curves.easeOutBack)
                .fadeIn(),
          ],

          // Floating Button (FAB)
          FloatingActionButton(
            backgroundColor: AppTheme.neonBlue,
            onPressed: () => setState(() => _isOpen = !_isOpen),
            child: Icon(
              _isOpen ? Icons.keyboard_arrow_down : Icons.auto_awesome,
              color: Colors.white,
              size: 28,
            ),
          ).animate().shimmer(delay: 2.seconds, duration: 1500.ms),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg) {
    final isUser = msg['isUser'] as bool;
    if (msg['text'] == null || msg['text'].toString().isEmpty) {
      return const SizedBox.shrink();
    }

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: isUser
              ? AppTheme.neonBlue
              : AppTheme.backgroundDark.withValues(alpha: 0.5),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
            bottomRight: isUser ? Radius.zero : const Radius.circular(16),
          ),
          border: isUser
              ? null
              : Border.all(color: AppTheme.textGrey.withValues(alpha: 0.2)),
        ),
        child: Text(
          msg['text'] as String,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildActionBubble(Map<String, dynamic> action) {
    if (action['type'] == 'propose_crew') {
      final data = action['data'];
      return Container(
        width: 300,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.neonGreen),
          boxShadow: [
            BoxShadow(
              color: AppTheme.neonGreen.withValues(alpha: 0.1),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified, color: AppTheme.neonGreen, size: 16),
                const SizedBox(width: 8),
                Text(
                  'PROPUESTA INTELIGENTE',
                  style: GoogleFonts.outfit(
                    color: AppTheme.neonGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white12),
            Text(
              data['plant'] as String,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              data['date'] as String,
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            _buildRowIcon(
              Icons.directions_car,
              'Conductor: ${data['driver']['name']}',
              Colors.white,
            ),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                '📍 ${data['driver']['location']} (Score: ${data['driver']['score']})',
                style: GoogleFonts.outfit(
                  color: AppTheme.neonBlue,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...((data['crew'] as List).map(
              (m) => _buildRowIcon(
                Icons.person,
                '${m['role']}: ${m['name']}',
                Colors.white70,
              ),
            )),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonGreen,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Plan aplicado con éxito ✅'),
                    ),
                  );
                },
                child: const Text('Aplicar Planificación'),
              ),
            ),
          ],
        ),
      );
    } else if (action['type'] == 'launch_planner') {
      final data = (action['parameters'] as Map<String, dynamic>?) ?? {};
      final plantName = (data['plant'] as String?) ?? 'Planta Desconocida';
      final dateStr = (data['date'] as String?) ?? '2025-12-08';

      return Container(
        width: 300,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.neonBlue),
          boxShadow: [
            BoxShadow(
              color: AppTheme.neonBlue.withValues(alpha: 0.1),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.rocket_launch,
                  color: AppTheme.neonBlue,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  'INICIAR PLANIFICADOR',
                  style: GoogleFonts.outfit(
                    color: AppTheme.neonBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white12),
            Text(
              'Planificar para $plantName',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              'Fecha: $dateStr',
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonBlue,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _launchSmartPlanner(data),
                child: const Text('Abrir Creador Inteligente 🚀'),
              ),
            ),
          ],
        ),
      );
    } else if (action['type'] == 'launch_batch_planner') {
      final data = (action['parameters'] as Map<String, dynamic>?) ?? {};
      final plantName = (data['plant'] as String?) ?? 'Planta';

      return Container(
        width: 300,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber), // Amber for Batch
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withValues(alpha: 0.1),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month, color: Colors.amber, size: 16),
                const SizedBox(width: 8),
                Text(
                  'PLANIFICADOR MASIVO',
                  style: GoogleFonts.outfit(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white12),
            Text(
              plantName,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              '${data['start_date']} ➡ ${data['end_date']}',
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.black,
                ),
                onPressed: () => _launchBatchPlanner(data),
                child: const Text('Abrir Canvas Semanal 🗓️'),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Future<void> _launchBatchPlanner(Map<String, dynamic> params) async {
    if (mounted) {
      setState(() => _isOpen = false);
      // TODO: Implement MassCrewPlannerScreen
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Funcionalidad "Planificador Masivo" en desarrollo 🚧'),
        ),
      );
      /*
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => MassCrewPlannerScreen(batchConfig: params),
          ),
        );
        */
    }
  }

  Future<void> _launchSmartPlanner(Map<String, dynamic> params) async {
    try {
      final plantName = params['plant'].toString().toLowerCase();
      final plantsResponse =
          await Supabase.instance.client.from('tb_planta').select();
      final plants = List<Map<String, dynamic>>.from(plantsResponse);

      final plant = plants.firstWhere(
        (p) => p['nombre_planta'].toString().toLowerCase().contains(plantName),
        orElse: () => plants.first,
      );

      final plantId = plant['id_planta'];
      DateTime date;
      try {
        date = DateTime.parse(params['date'] as String);
      } catch (e) {
        date = DateTime.now().add(const Duration(days: 1));
      }

      if (mounted) {
        setState(() => _isOpen = false);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => SmartCrewCreatorScreen(
              shiftConfig: {
                'plantId': plantId,
                'date': date,
                'time':
                    params['shift']?.toString().toLowerCase().contains('noc') ??
                            false
                        ? '20:00'
                        : '08:00',
                'isNightShift':
                    params['shift']?.toString().toLowerCase().contains('noc') ??
                        false,
              },
              aiPlan: params,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al lanzar planificador: $e')),
        );
      }
    }
  }

  Widget _buildRowIcon(IconData icon, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white54),
          const SizedBox(width: 8),
          Text(text, style: GoogleFonts.outfit(color: color, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.backgroundDark.withValues(alpha: 0.5),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dot(0),
            const SizedBox(width: 4),
            _dot(1),
            const SizedBox(width: 4),
            _dot(2),
          ],
        ),
      ),
    );
  }

  Widget _dot(int index) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: AppTheme.textGrey,
        shape: BoxShape.circle,
      ),
    ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
          delay: (index * 200).ms,
          duration: 600.ms,
          begin: const Offset(0.5, 0.5),
          end: const Offset(1.2, 1.2),
        );
  }
}
