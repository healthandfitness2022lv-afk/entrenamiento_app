import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../screens/report_brand_screen.dart';
import '../services/report_brand_service.dart';
import '../services/training_review_service.dart';
import '../services/weekly_report_loader.dart';
import '../services/weekly_report_pdf_service.dart';
import '../theme/app_theme.dart';

/// Hoja inferior del informe semanal: compartir PDF, compartir imagen o
/// configurar la marca.
class WeeklyReportShareSheet extends StatefulWidget {
  final String athleteId;
  final String athleteName;
  final DateTime weekStart;
  final TrainingReviewCalculator calc;

  const WeeklyReportShareSheet({
    super.key,
    required this.athleteId,
    required this.athleteName,
    required this.weekStart,
    required this.calc,
  });

  static Future<void> show(
    BuildContext context, {
    required String athleteId,
    required String athleteName,
    required DateTime weekStart,
    required TrainingReviewCalculator calc,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (_) => WeeklyReportShareSheet(
            athleteId: athleteId,
            athleteName: athleteName,
            weekStart: weekStart,
            calc: calc,
          ),
    );
  }

  @override
  State<WeeklyReportShareSheet> createState() => _WeeklyReportShareSheetState();
}

class _WeeklyReportShareSheetState extends State<WeeklyReportShareSheet> {
  bool _busy = false;

  Future<void> _share({required bool asImage}) async {
    setState(() => _busy = true);
    try {
      final brand = await ReportBrandService.load();
      final data = await WeeklyReportLoader.load(
        athleteId: widget.athleteId,
        athleteName: widget.athleteName,
        weekStart: widget.weekStart,
        calc: widget.calc,
      );

      final XFile file;
      if (asImage) {
        final png = await WeeklyReportPdfService.buildPng(
          data: data,
          brand: brand,
        );
        file = XFile.fromData(
          png,
          mimeType: 'image/png',
          name: WeeklyReportPdfService.fileName(data, 'png'),
        );
      } else {
        final pdf = await WeeklyReportPdfService.buildPdf(
          data: data,
          brand: brand,
        );
        file = XFile.fromData(
          pdf,
          mimeType: 'application/pdf',
          name: WeeklyReportPdfService.fileName(data, 'pdf'),
        );
      }

      // XFile.fromData en vez de escribir a disco: funciona igual en web y en
      // Android/iOS (mismo criterio que la exportación de Cumplimiento).
      await Share.shareXFiles([
        file,
      ], text: 'Informe semanal · ${widget.athleteName}');

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo generar el informe: $e')),
      );
    }
  }

  Future<void> _openBrand() async {
    final navigator = Navigator.of(context);
    navigator.pop();
    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => const ReportBrandScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Informe semanal',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Generando informe...'),
                  ],
                ),
              )
            else ...[
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Compartir PDF'),
                subtitle: const Text('Hoja A4 con tu marca'),
                onTap: () => _share(asImage: false),
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Compartir imagen'),
                subtitle: const Text('Tarjeta vertical para WhatsApp'),
                onTap: () => _share(asImage: true),
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Configurar marca'),
                subtitle: const Text('Nombre, color y logo'),
                onTap: _openBrand,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
