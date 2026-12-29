import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../constants/app_constants.dart';
import '../database/app_database.dart';

class PdfReportService {
  PdfReportService._();

  static Future<void> generateAndPreviewDoctorReport(int profileId) async {
    final db = AppDatabase.instance;
    final profiles = await db.getProfiles();
    final profile = profiles.firstWhere(
      (p) => p['id'] == profileId,
      orElse: () => {'name': 'Patient', 'blood_group': 'N/A', 'gender': 'N/A', 'dob': ''},
    );

    final bpLogs = await db.getVitals(profileId, type: 'bp', limit: 30);
    final sugarLogs = await db.getVitals(profileId, type: 'sugar', limit: 30);
    final meds = await db.getMedicines(profileId);
    final symptoms = await db.getSymptoms(profileId, limit: 15);

    double avgSys = 0;
    double avgDia = 0;
    if (bpLogs.isNotEmpty) {
      avgSys = bpLogs
              .map((e) => (e['value_primary'] as num).toDouble())
              .reduce((a, b) => a + b) /
          bpLogs.length;
      avgDia = bpLogs
              .map((e) => (e['value_secondary'] as num?)?.toDouble() ?? 0.0)
              .reduce((a, b) => a + b) /
          bpLogs.length;
    }

    double avgSugar = 0;
    if (sugarLogs.isNotEmpty) {
      avgSugar = sugarLogs
              .map((e) => (e['value_primary'] as num).toDouble())
              .reduce((a, b) => a + b) /
          sugarLogs.length;
    }

    final doc = pw.Document();
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
          ),
          child: pw.Text(
            AppConstants.disclaimerEn,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'CarePulse Health OS — Doctor Visit Summary',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#0F766E'),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Generated: $dateStr', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#CCFBF1'),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'Blood: ${profile['blood_group']}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Patient: ${profile['name']} (${profile['relation']})'),
                pw.Text('Gender: ${profile['gender']}'),
                pw.Text('Allergies: ${profile['allergies']}'),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Vitals Summary (Recent Logs)',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Metric', 'Records', 'Average'],
            data: [
              [
                'Blood Pressure (mmHg)',
                '${bpLogs.length}',
                bpLogs.isEmpty ? 'No data' : '${avgSys.toStringAsFixed(0)}/${avgDia.toStringAsFixed(0)} mmHg',
              ],
              [
                'Blood Sugar (mmol/L)',
                '${sugarLogs.length}',
                sugarLogs.isEmpty ? 'No data' : '${avgSugar.toStringAsFixed(1)} mmol/L',
              ],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#0F766E')),
            cellPadding: const pw.EdgeInsets.all(8),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Active Medications (${meds.length})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (meds.isEmpty)
            pw.Text('No active medications recorded.')
          else
            ...meds.map((m) => pw.Bullet(
                  text:
                      '${m['name']} — ${m['dosage']} (${m['instructions']}) | Stock: ${m['stock_qty']}',
                )),
          pw.SizedBox(height: 16),
          pw.Text(
            'Recent Symptoms (${symptoms.length})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (symptoms.isEmpty)
            pw.Text('No recent symptoms logged.')
          else
            ...symptoms.map((s) => pw.Bullet(
                  text:
                      '${s['symptom_name']} (${s['body_part']}) — Severity ${s['severity']}/10 on ${s['recorded_at'].toString().substring(0, 10)}',
                )),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }
}
