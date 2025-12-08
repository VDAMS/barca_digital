class Worker {
  Worker({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.isActive,
    this.comuna,
    this.lat,
    this.lng,
  });

  factory Worker.fromJson(Map<String, dynamic> json) {
    return Worker(
      id: json['run_trabajador'] as String? ?? '',
      firstName: json['nombres_trabajador'] as String? ?? '',
      lastName: json['apellidos_trabajador'] as String? ?? '',
      role: (json['cargo']?['nombre_cargo'] as String?) ??
          'Unknown', // Nested via join
      comuna: json['comuna']?['nombre_comuna'] as String?, // Nested via join
      lat: json['comuna']?['latitud'] != null
          ? (json['comuna']['latitud'] as num).toDouble()
          : null,
      lng: json['comuna']?['longitud'] != null
          ? (json['comuna']['longitud'] as num).toDouble()
          : null,
      isActive: json['id_estado_trabajador'] == 1, // Assuming 1 is Active
    );
  }
  final String id; // run_trabajador
  final String firstName;
  final String lastName;
  final String role;
  final String? comuna;
  final double? lat;
  final double? lng;
  final bool isActive;
}
