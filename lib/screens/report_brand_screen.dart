import 'package:flutter/material.dart';

import '../models/report_brand.dart';
import '../services/report_brand_service.dart';
import '../theme/app_theme.dart';

/// Configuración de la marca del entrenador para el informe semanal
/// (nombre, color y logo). Se guarda solo en este dispositivo.
class ReportBrandScreen extends StatefulWidget {
  const ReportBrandScreen({super.key});

  @override
  State<ReportBrandScreen> createState() => _ReportBrandScreenState();
}

class _ReportBrandScreenState extends State<ReportBrandScreen> {
  static const List<String> _presets = [
    '#2563EB',
    '#7C3AED',
    '#16A34A',
    '#DC2626',
    '#F59E0B',
    '#0B1220',
  ];

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _hexCtrl = TextEditingController();
  ReportBrand _brand = ReportBrand.defaults;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hexCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final brand = await ReportBrandService.load();
    if (!mounted) return;
    setState(() {
      _brand = brand;
      _nameCtrl.text = brand.name;
      _hexCtrl.text = brand.colorHex;
      _loading = false;
    });
  }

  Color _color(String hex) {
    final normalized = ReportBrand.normalizeHex(hex) ?? ReportBrand.defaultColorHex;
    return Color(int.parse('FF${normalized.substring(1)}', radix: 16));
  }

  void _setColor(String hex) {
    final normalized = ReportBrand.normalizeHex(hex);
    if (normalized == null) return;
    setState(() => _brand = _brand.copyWith(colorHex: normalized));
  }

  Future<void> _save() async {
    final hex = ReportBrand.normalizeHex(_hexCtrl.text);
    if (hex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El color debe ser un código como #2563EB.')),
      );
      return;
    }
    final toSave = _brand.copyWith(name: _nameCtrl.text.trim(), colorHex: hex);
    setState(() => _saving = true);
    try {
      await ReportBrandService.save(toSave);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marca guardada en este dispositivo.')),
      );
      Navigator.of(context).pop(toSave);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar la marca: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Marca del informe')),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildPreview(),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del entrenador o gimnasio',
                      border: OutlineInputBorder(),
                    ),
                    onChanged:
                        (v) => setState(() => _brand = _brand.copyWith(name: v)),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Color',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final hex in _presets)
                        GestureDetector(
                          onTap: () {
                            _hexCtrl.text = hex;
                            _setColor(hex);
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _color(hex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color:
                                    _brand.colorHex == hex
                                        ? Colors.white
                                        : Colors.white24,
                                width: _brand.colorHex == hex ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _hexCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Código de color (#RRGGBB)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _setColor,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Logo',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Ninguno'),
                        selected: _brand.logoMode == BrandLogoMode.none,
                        onSelected:
                            (_) => setState(
                              () =>
                                  _brand = _brand.copyWith(
                                    logoMode: BrandLogoMode.none,
                                  ),
                            ),
                      ),
                      ChoiceChip(
                        label: const Text('Logo de la app'),
                        selected: _brand.logoMode == BrandLogoMode.appLogo,
                        onSelected:
                            (_) => setState(
                              () =>
                                  _brand = _brand.copyWith(
                                    logoMode: BrandLogoMode.appLogo,
                                  ),
                            ),
                      ),
                      // Deshabilitado hasta que se apruebe ADR-004 (selector
                      // de imagen): onSelected null deja el chip inactivo.
                      const ChoiceChip(
                        label: Text('Subir logo'),
                        selected: false,
                        onSelected: null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Subir logo propio: pendiente ADR-004.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Guardar marca'),
                  ),
                ],
              ),
    );
  }

  /// Vista previa de la cabecera del informe con la marca actual.
  Widget _buildPreview() {
    final bg = _color(_brand.colorHex);
    final fg = _color(_brand.onColorHex);
    final name = _nameCtrl.text.trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          if (_brand.logoMode == BrandLogoMode.appLogo) ...[
            Container(
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Image.asset('assets/logo/logo.png', fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Informe semanal' : name,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                if (name.isNotEmpty)
                  Text('Informe semanal', style: TextStyle(color: fg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
