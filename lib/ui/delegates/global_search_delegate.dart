import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlobalSearchDelegate extends SearchDelegate {
  final SupabaseService _supabaseService = SupabaseService();

  @override
  String get searchFieldLabel => 'Buscar servicios, trabajadores...';

  @override
  TextStyle? get searchFieldStyle =>
      GoogleFonts.outfit(color: Colors.white, fontSize: 18);

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: const Color(0xFF0F172A), // Slate 900
        iconTheme: const IconThemeData(color: Colors.white),
        toolbarHeight: 80,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: GoogleFonts.outfit(color: Colors.white54),
        border: InputBorder.none,
      ),
      textTheme: theme.textTheme.copyWith(
        titleLarge: GoogleFonts.outfit(color: Colors.white),
      ),
      scaffoldBackgroundColor: const Color(0xFF0F172A),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear, color: Colors.white54),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back, color: Colors.white),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    if (query.length < 2) {
      return Center(
        child: Text(
          'Escribe al menos 2 caracteres',
          style: GoogleFonts.outfit(color: Colors.white54),
        ),
      );
    }

    return FutureBuilder<Map<String, List<dynamic>>>(
      future: _performSearch(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.neonBlue),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: GoogleFonts.outfit(color: AppTheme.errorRed),
            ),
          );
        }

        final results = snapshot.data ?? {};
        final workers = results['workers'] ?? [];
        final shifts = results['shifts'] ?? [];

        if (workers.isEmpty && shifts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.search_off, size: 48, color: Colors.white24),
                const SizedBox(height: 16),
                Text(
                  'No se encontraron resultados para "$query"',
                  style: GoogleFonts.outfit(color: Colors.white54),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (workers.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'TRABAJADORES',
                  style: GoogleFonts.outfit(
                    color: AppTheme.neonBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              ...workers
                  .map((w) => _buildWorkerResult(w as Map<String, dynamic>)),
              const SizedBox(height: 24),
            ],
            if (shifts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'SERVICIOS',
                  style: GoogleFonts.outfit(
                    color: AppTheme.neonBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              ...shifts
                  .map((s) => _buildShiftResult(s as Map<String, dynamic>)),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.search, size: 48, color: Colors.white10),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'Busca trabajadores, plantas o servicios',
            style: GoogleFonts.outfit(color: Colors.white24),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkerResult(Map<String, dynamic> worker) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.neonBlue.withOpacity(0.2),
          child: Text(
            (worker['nombre'] ?? 'U')[0],
            style: GoogleFonts.outfit(color: AppTheme.neonBlue),
          ),
        ),
        title: Text(
          '${worker['nombre']} ${worker['apellido']}',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        subtitle: Text(
          'RUT: ${worker['rut']}',
          style: GoogleFonts.outfit(color: Colors.white54),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white24),
        onTap: () {
          // TODO: Navigate to worker detail
        },
      ),
    );
  }

  Widget _buildShiftResult(Map<String, dynamic> shift) {
    final date = DateTime.parse(shift['fecha_inicio']);
    final crew = shift['tb_cuadrillas'] ?? {};
    final services = crew['tb_servicios'] as List?;
    final serviceName = (services != null && services.isNotEmpty)
        ? services[0]['nombre_servicio']
        : 'Servicio';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.neonGreen.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.calendar_today,
            size: 16,
            color: AppTheme.neonGreen,
          ),
        ),
        title: Text(
          serviceName,
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        subtitle: Text(
          date.toString().substring(0, 10),
          style: GoogleFonts.outfit(color: Colors.white54),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white24),
        onTap: () {
          // TODO: Navigate to shift detail
        },
      ),
    );
  }

  Future<Map<String, List<dynamic>>> _performSearch(String query) async {
    // This assumes SupabaseService has methods or we access supabase directly
    // Since SupabaseService logic is complex, we might need to query directly or add a search method there.
    // For now, let's implement a basic search using the existing service methods if possible,
    // or direct client access if the service exposes it.

    // NOTE: In a real app, this should be an optimized RPC or optimized query.
    // Here we will fetch and filter for simplicity if no search method exists.

    try {
      // We will add a 'searchGlobal' method to SupabaseService or similiar
      return await _supabaseService.searchGlobal(query);
    } catch (e) {
      // Fallback or error
      print('Search error: $e');
      return {};
    }
  }
}
