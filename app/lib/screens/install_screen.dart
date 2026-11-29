import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../traccar.dart';
import '../models.dart';

/// Ficha de instalación: dónde va oculta la baliza + datos del vehículo.
/// Los datos se guardan en el servidor (atributos del equipo).
class InstallScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  const InstallScreen({super.key, required this.api, required this.device});
  @override
  State<InstallScreen> createState() => _InstallScreenState();
}

class _InstallScreenState extends State<InstallScreen> {
  // puntos del esquema: etiqueta -> (x%, y%)
  static const _spots = <String, Offset>{
    'Parachoques delantero': Offset(0.50, 0.05),
    'Salpicadero': Offset(0.50, 0.20),
    'Consola central': Offset(0.50, 0.40),
    'Bajo asiento del.': Offset(0.50, 0.52),
    'Asiento trasero': Offset(0.50, 0.66),
    'Maletero': Offset(0.50, 0.82),
    'Parachoques trasero': Offset(0.50, 0.95),
    'Paso rueda del. izq.': Offset(0.17, 0.22),
    'Paso rueda del. der.': Offset(0.83, 0.22),
    'Paso rueda tras. izq.': Offset(0.17, 0.78),
    'Paso rueda tras. der.': Offset(0.83, 0.78),
  };

  String? _spot;
  String _color = '';
  DateTime? _fecha;
  String _operacion = 'Flota Juan';
  File? _foto;
  bool _saving = false;
  String? _msg;

  final _matricula = TextEditingController();
  final _cp = TextEditingController();
  final _op = TextEditingController();
  final _desc = TextEditingController();

  @override
  void initState() {
    super.initState();
    final a = widget.device.attributes;
    _spot = a['instSpot'] as String?;
    _color = (a['instColor'] as String?) ?? '';
    final f = a['instFecha'] as String?;
    _fecha = f == null ? null : DateTime.tryParse(f);
    _operacion = (a['instOperacion'] as String?) ?? 'Flota Juan';
    _matricula.text = (a['instMatricula'] as String?) ?? '';
    _cp.text = (a['instCp'] as String?) ?? '';
    _op.text = (a['instNombreOp'] as String?) ?? '';
    _desc.text = (a['instDescripcion'] as String?) ?? '';
  }

  @override
  void dispose() {
    _matricula.dispose();
    _cp.dispose();
    _op.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final x = await ImagePicker().pickImage(
        source: ImageSource.camera, imageQuality: 70, maxWidth: 1280);
    if (x != null) setState(() => _foto = File(x.path));
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _msg = null;
    });
    try {
      await widget.api.saveDeviceAttributes(widget.device, {
        'instSpot': _spot ?? '',
        'instMatricula': _matricula.text.trim(),
        'instCp': _cp.text.trim(),
        'instColor': _color,
        'instNombreOp': _op.text.trim(),
        'instOperacion': _operacion,
        'instFecha': _fecha?.toIso8601String() ?? '',
        'instDescripcion': _desc.text.trim(),
      });
      if (mounted) setState(() => _msg = 'Ficha guardada en el servidor ✓');
    } catch (e) {
      if (mounted) setState(() => _msg = 'No se pudo guardar: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const w = 220.0, h = 360.0;
    return Scaffold(
      appBar: AppBar(title: const Text('Instalación')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('¿Dónde está escondida?',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const Text('Toca el punto del esquema.',
              style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          Center(
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                children: [
                  CustomPaint(size: const Size(w, h), painter: _CarPainter()),
                  ..._spots.entries.map((e) {
                    final sel = _spot == e.key;
                    return Positioned(
                      left: e.value.dx * w - 13,
                      top: e.value.dy * h - 13,
                      child: GestureDetector(
                        onTap: () => setState(() => _spot = e.key),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: sel ? const Color(0xFF2BA84A) : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFF2BA84A), width: 2),
                          ),
                          child: sel
                              ? const Icon(Icons.check, size: 16, color: Colors.white)
                              : null,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: const Color(0x1A2BA84A),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('Oculta en: ${_spot ?? '—'}'),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickPhoto,
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(_foto == null
                ? 'Añadir foto de la instalación'
                : 'Cambiar foto (guardada en este móvil)'),
          ),
          if (_foto != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(_foto!, height: 160, fit: BoxFit.cover),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _matricula,
            decoration: const InputDecoration(
                labelText: 'Matrícula (identifica la baliza en el mapa)',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _cp,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
                labelText: 'C.P. (hasta 6 cifras)', border: OutlineInputBorder()),
          ),
          _colorPicker(),
          const SizedBox(height: 10),
          TextField(
            controller: _op,
            decoration: const InputDecoration(
                labelText: 'Nombre de OP', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _operacion,
            decoration: const InputDecoration(
                labelText: 'Operación / cuenta', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'Flota Juan', child: Text('Flota Juan')),
              DropdownMenuItem(value: 'Taller Norte', child: Text('Taller Norte')),
              DropdownMenuItem(value: 'Ana (conductora)', child: Text('Ana (conductora)')),
              DropdownMenuItem(value: '— sin asignar —', child: Text('— sin asignar —')),
            ],
            onChanged: (v) => setState(() => _operacion = v ?? _operacion),
          ),
          const SizedBox(height: 10),
          ListTile(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: Colors.grey)),
            title: Text(_fecha == null
                ? 'Fecha de instalación'
                : '${_fecha!.day}/${_fecha!.month}/${_fecha!.year}'),
            trailing: const Icon(Icons.calendar_today, size: 18),
            onTap: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: _fecha ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035));
              if (d != null) setState(() => _fecha = d);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _desc,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Descripción', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Guardar ficha de instalación'),
          ),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_msg!, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }

  Widget _colorPicker() {
    const colors = {
      'Blanco': Color(0xFFFFFFFF),
      'Negro': Color(0xFF1B1B1B),
      'Gris': Color(0xFF9AA3A8),
      'Rojo': Color(0xFFE03131),
      'Azul': Color(0xFF2B6CFF),
      'Verde': Color(0xFF2F9E44),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Color: ${_color.isEmpty ? '—' : _color}'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            children: colors.entries.map((e) {
              final sel = _color == e.key;
              return GestureDetector(
                onTap: () => setState(() => _color = e.key),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: e.value,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: sel ? const Color(0xFF2BA84A) : Colors.grey,
                        width: sel ? 3 : 1),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _CarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final body = Paint()..color = const Color(0xFFE8EFE9);
    final line = Paint()
      ..color = const Color(0xFFBFD3C4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final glass = Paint()..color = const Color(0xFFBFE3CC);
    final wheel = Paint()..color = const Color(0xFF8A988D);
    final w = size.width, h = size.height;
    for (final dy in [0.17, 0.72]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.06, h * dy, w * 0.07, h * 0.1), const Radius.circular(4)),
          wheel);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.87, h * dy, w * 0.07, h * 0.1), const Radius.circular(4)),
          wheel);
    }
    final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.04, w * 0.64, h * 0.92), Radius.circular(w * 0.2));
    canvas.drawRRect(rect, body);
    canvas.drawRRect(rect, line);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.28, h * 0.12, w * 0.44, h * 0.09), const Radius.circular(8)),
        glass);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.28, h * 0.78, w * 0.44, h * 0.09), const Radius.circular(8)),
        glass);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
