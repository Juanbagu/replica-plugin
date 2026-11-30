import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../traccar.dart';
import '../models.dart';
import '../time_es.dart';
import 'history_screen.dart';
import 'install_screen.dart';
import '../widgets/info_row.dart';
import 'tech_sheet_screen.dart';
import 'geofence_screen.dart';

class DeviceScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  final Pos? initialPos; // última posición ya conocida (para no partir de "—")
  const DeviceScreen(
      {super.key, required this.api, required this.device, this.initialPos});
  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  Pos? _p;
  String? _err;
  Timer? _timer;
  String _freq = '30 s';
  bool _sending = false;
  late String _name; // nombre editable por el usuario
  bool _renaming = false;

  static const _freqCmd = {
    '10 s': 'TIMER,10#',
    '30 s': 'TIMER,30#',
    '1 min': 'TIMER,60#',
    '5 min': 'TIMER,300#',
  };

  @override
  void initState() {
    super.initState();
    _name = widget.device.name;
    _p = widget.initialPos; // arranca con la última posición conocida
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  /// Deja que el usuario ponga al equipo el nombre que quiera.
  Future<void> _rename() async {
    final controller = TextEditingController(text: _name);
    final nuevo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nombre del equipo'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
              labelText: 'Nombre', border: OutlineInputBorder()),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Guardar')),
        ],
      ),
    );
    final name = nuevo?.trim();
    if (name == null || name.isEmpty || name == _name || _renaming) return;
    setState(() => _renaming = true);
    try {
      await widget.api.renameDevice(widget.device, name);
      if (mounted) setState(() => _name = name);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo cambiar el nombre: $e')));
      }
    } finally {
      if (mounted) setState(() => _renaming = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final m = await widget.api.positionsFor([widget.device.id]);
      final np = m[widget.device.id];
      // No borra la última posición conocida si un sondeo viene sin datos.
      if (np != null && mounted) setState(() => _p = np);
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
  }

  Future<void> _applyFreq() async {
    setState(() => _sending = true);
    try {
      await widget.api.sendCommand(widget.device.id, _freqCmd[_freq]!);
      await widget.api.saveDeviceAttributes(widget.device, {'frecuencia': _freq});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Frecuencia $_freq enviada (${_freqCmd[_freq]})')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('No se pudo enviar: $e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Abre Google Maps con navegación hasta la última posición válida del equipo.
  Future<void> _navigate() async {
    final p = _p;
    if (p == null || !p.valid || p.lat == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Sin posición GPS válida todavía; no se puede guiar.')));
      return;
    }
    final uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lon}&travelmode=driving');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    final p = _p;
    final title = _name.isEmpty ? d.uniqueId : _name;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Cambiar nombre',
            icon: _renaming
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.edit_outlined),
            onPressed: _renaming ? null : _rename,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cobertura', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('GPS: ${p == null ? '—' : (p.valid ? '${p.sats ?? '?'} satélites' : 'sin señal GPS')}'),
                  Text('GSM: ${p?.attr['rssi'] != null ? 'señal ${p!.attr['rssi']}' : (d.status == 'online' ? 'en línea' : 'sin cobertura')}'),
                ],
              ),
            ),
          ),
          InfoRow(label: 'Estado', value: d.status == 'online' ? 'En línea' : 'Sin conexión'),
          InfoRow(label: 'Velocidad', value: p == null ? '—' : '${p.kmh.round()} km/h'),
          InfoRow(label: 'Batería', value: p?.attr['battery'] != null ? '${p!.attr['battery']} V' : '—'),
          InfoRow(label: 'En movimiento', value: p == null ? '—' : (p.motion ? 'Sí' : 'No')),
          InfoRow(label: 'Última señal', value: p?.whenUtc != null ? stamp(p!.whenUtc!) : '—'),
          InfoRow(label: 'Coordenadas', value: (p != null && p.valid) ? '${p.lat.toStringAsFixed(5)}, ${p.lon.toStringAsFixed(5)}' : 'esperando GPS'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _navigate,
            icon: const Icon(Icons.navigation_outlined),
            label: const Text('Cómo llegar · Google Maps'),
          ),
          const SizedBox(height: 16),
          const Text('Frecuencia del recorrido', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _freqCmd.keys
                .map((k) => ChoiceChip(
                      label: Text(k),
                      selected: _freq == k,
                      onSelected: (_) => setState(() => _freq = k),
                    ))
                .toList(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FilledButton.tonal(
              onPressed: _sending ? null : _applyFreq,
              child: Text('Aplicar: ${_freqCmd[_freq]}'),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => HistoryScreen(api: widget.api, device: d))),
            icon: const Icon(Icons.route),
            label: const Text('Historial de recorrido'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => InstallScreen(api: widget.api, device: d))),
            icon: const Icon(Icons.build_outlined),
            label: const Text('Instalación (ficha del coche)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => TechSheetScreen(api: widget.api, device: d))),
            icon: const Icon(Icons.info_outline),
            label: const Text('Ficha técnica, estado y comandos'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => GeofenceScreen(api: widget.api, device: d, position: p))),
            icon: const Icon(Icons.radio_button_unchecked),
            label: const Text('Geocercas'),
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Error: $_err', style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }
}
