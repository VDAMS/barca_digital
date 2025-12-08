import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfService {
  static Future<void> generateTctPdf(Map<String, dynamic> crewData) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('dd/MM/yyyy');
    DateTime date;
    try {
      date = DateTime.parse(
        (crewData['fecha_programada'] as String?) ??
            DateTime.now().toIso8601String(),
      );
    } catch (e) {
      date = DateTime.now();
    }
    final formattedDate = dateFormat.format(date);

    final plantData = crewData['tb_planta'] as Map<String, dynamic>?;
    final plantName = plantData?['nombre_planta'] ?? 'Planta Desconocida';
    final crewName = crewData['nombre_cuadrilla'] ?? 'Sin Nombre';
    final workers = crewData['tb_cuadrilla_trabajador'] as List<dynamic>? ?? [];

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'BARCA SPA',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  pw.Text(
                    'TOMA DE CONOCIMIENTO DE TURNO (TCT)',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),

              // Info Block
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(border: pw.Border.all()),
                child: pw.Column(
                  children: [
                    pw.Row(
                      children: [
                        pw.Expanded(child: pw.Text('Planta: $plantName')),
                        pw.Expanded(child: pw.Text('Fecha: $formattedDate')),
                      ],
                    ),
                    pw.SizedBox(height: 5),
                    pw.Row(
                      children: [
                        pw.Expanded(child: pw.Text('Cuadrilla: $crewName')),
                        pw.Expanded(
                          child: pw.Text(
                            'Turno: ${date.hour > 12 ? "Noche" : "Día"}',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Workers Table
              pw.Text(
                'Personal Asignado:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 5),
              pw.TableHelper.fromTextArray(
                context: context,
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                headers: ['Nombre', 'RUT', 'Cargo', 'Firma'],
                data: workers.map((w) {
                  final worker = w['tb_trabajadores'] ?? {};
                  final firstName = worker['nombres_trabajador'] ?? '';
                  final lastName = worker['apellidos_trabajador'] ?? '';
                  final name = '$firstName $lastName'.trim();
                  final rut = worker['run_trabajador'] ?? 'S/R';
                  final role = w['rol_en_cuadrilla'] ?? 'Operario';
                  return [
                    if (name.isEmpty) 'Sin Nombre' else name,
                    rut,
                    role,
                    '',
                  ];
                }).toList(),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(2),
                  3: const pw.FlexColumnWidth(2),
                },
              ),

              pw.Spacer(),

              // Signatures
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                children: [
                  pw.Column(
                    children: [
                      pw.Container(
                        width: 150,
                        height: 1,
                        color: PdfColors.black,
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text('Firma Supervisor'),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Container(
                        width: 150,
                        height: 1,
                        color: PdfColors.black,
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text('Firma Prevencionista'),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Center(
                child: pw.Text(
                  'Generado automáticamente por App Barca',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'TCT_${plantName}_$formattedDate.pdf',
    );
  }
}
