import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:crew_management/ui/utils/app_feedback.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WorkerFormDialog extends StatefulWidget {
  // Null para crear, objeto para editar

  const WorkerFormDialog({super.key, this.worker});
  final Map<String, dynamic>? worker;

  @override
  State<WorkerFormDialog> createState() => _WorkerFormDialogState();
}

class _WorkerFormDialogState extends State<WorkerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _rutController = TextEditingController();
  final _namesController = TextEditingController();
  final _surnamesController = TextEditingController();

  int? _selectedRoleId;
  int? _selectedCommuneId;
  int? _selectedStatusId;
  bool _isLoading = false;

  List<Map<String, dynamic>> _roles = [];
  List<Map<String, dynamic>> _communes = [];
  List<Map<String, dynamic>> _statuses = [];

  @override
  void initState() {
    super.initState();
    _loadDropdowns();
    if (widget.worker != null) {
      _populateForm();
    }
  }

  void _populateForm() {
    final w = widget.worker!;
    _rutController.text = w['run_trabajador'] as String? ?? '';
    _namesController.text = w['nombres_trabajador'] as String? ?? '';
    _surnamesController.text = w['apellidos_trabajador'] as String? ?? '';
    _selectedRoleId = w['id_cargo'] as int?;
    _selectedCommuneId = w['id_comuna'] as int?;
    _selectedStatusId = w['id_estado_trabajador'] as int?;
  }

  Future<void> _loadDropdowns() async {
    try {
      final roles = await SupabaseService().getRoles();
      final communes = await SupabaseService().getCommunes();
      final statuses = await SupabaseService().getWorkerStatuses();

      // Filtrar roles duplicados por nombre
      final uniqueRoles = <String, Map<String, dynamic>>{};
      for (final role in roles) {
        uniqueRoles[role['nombre_cargo'] as String] = role;
      }

      if (mounted) {
        setState(() {
          _roles = uniqueRoles.values.toList();
          _communes = communes;
          _statuses = statuses;
          // Si es nuevo trabajador, setear estado por defecto (Activo = 1)
          if (widget.worker == null && statuses.isNotEmpty) {
            _selectedStatusId = 1;
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading dropdowns: $e');
    }
  }

  Future<void> _saveWorker() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoleId == null ||
        _selectedCommuneId == null ||
        _selectedStatusId == null) {
      AppFeedback.showWarning(context, 'Completa todos los campos requeridos');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final workerData = {
        'run_trabajador': _rutController.text.trim(),
        'nombres_trabajador': _namesController.text.trim(),
        'apellidos_trabajador': _surnamesController.text.trim(),
        'id_cargo': _selectedRoleId,
        'id_comuna': _selectedCommuneId,
        'id_estado_trabajador': _selectedStatusId,
      };

      if (widget.worker == null) {
        // Crear
        await SupabaseService().createWorker(workerData);
        if (mounted) {
          AppFeedback.showSuccess(context, 'Trabajador creado exitosamente');
        }
      } else {
        // Editar
        await SupabaseService().updateWorker(
          widget.worker!['run_trabajador'] as String,
          workerData,
        );
        if (mounted) {
          AppFeedback.showSuccess(
            context,
            'Trabajador actualizado exitosamente',
          );
        }
      }

      if (mounted) Navigator.pop(context, true); // Retorna true si hubo cambios
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error guardando trabajador: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.worker != null;

    return AlertDialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        isEditing ? 'Editar Trabajador' : 'Nuevo Trabajador',
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTextField(
                  'RUT',
                  _rutController,
                  enabled: !isEditing,
                ), // RUT no editable al editar
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField('Nombres', _namesController),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField('Apellidos', _surnamesController),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDropdown(
                  'Cargo',
                  _roles,
                  _selectedRoleId,
                  (val) => setState(() => _selectedRoleId = val),
                  'nombre_cargo',
                  'id_cargo',
                ),
                const SizedBox(height: 16),
                _buildDropdown(
                  'Comuna',
                  _communes,
                  _selectedCommuneId,
                  (val) => setState(() => _selectedCommuneId = val),
                  'nombre_comuna',
                  'id_comuna',
                ),
                const SizedBox(height: 16),
                _buildDropdown(
                  'Estado',
                  _statuses,
                  _selectedStatusId,
                  (val) => setState(() => _selectedStatusId = val),
                  'nombre_estado',
                  'id_estado_trabajador',
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancelar',
            style: GoogleFonts.outfit(color: AppTheme.textGrey),
          ),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _saveWorker,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.neonBlue,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  'Guardar',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool enabled = true,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      style: GoogleFonts.outfit(color: Theme.of(context).colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
          ),
        ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
      ),
      validator: (value) => value == null || value.isEmpty ? 'Requerido' : null,
    );
  }

  Widget _buildDropdown(
    String label,
    List<Map<String, dynamic>> items,
    int? selectedValue,
    Function(int?) onChanged,
    String labelKey,
    String valueKey,
  ) {
    return DropdownButtonFormField<int>(
      initialValue: selectedValue,
      dropdownColor: Theme.of(context).cardColor,
      style: GoogleFonts.outfit(color: Theme.of(context).colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
      ),
      items: items.map((item) {
        return DropdownMenuItem<int>(
          value: item[valueKey] as int?,
          child: Text((item[labelKey] as String?) ?? ''),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}
