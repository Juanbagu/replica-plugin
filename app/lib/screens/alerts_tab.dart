import 'package:flutter/material.dart';
import '../models.dart';

/// Alertas por baliza: eliges la baliza y marcas qué avisos quieres de ella.
class AlertsTab extends StatefulWidget {
  final List<Device> devices;
  const AlertsTab({super.key, required this.devices});
  @override
  State<AlertsTab> createState() => _AlertsTabState();
}

class _AlertsTabState extends State<AlertsTab> {
  static const _types = [
    'Arranque (se pone en marcha)',
    'Parada',
    'Exceso de velocidad',
    'Entra en geocerca',
    'Sale de geocerca',
    'Movimiento no autorizado',
    'Batería baja',
    'Sin cobertura (deja de reportar)',
    'SOS / botón de pánico',
    'En línea / fuera de línea',
  ];

  int? _devId;
  // estado de avisos por dispositivo
  final Map<int, List<bool>> _state = {};

  List<bool> _for(int id) =>
      _state.putIfAbsent(id, () => List<bool>.generate(_types.length, (i) => i != 9));

  @override
  Widget build(BuildContext context) {
    final devs = widget.devices;
    _devId ??= devs.isNotEmpty ? devs.first.id : null;
    final sel = _devId;
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas'), automaticallyImplyLeading: false),
      body: devs.isEmpty
          ? const Center(child: Text('Cargando…'))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const Card(
                  color: Color(0x1A2BA84A),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                        '🔔 Elige la baliza y marca qué notificaciones quieres de ella. Cada baliza guarda las suyas.'),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: sel,
                  decoration: const InputDecoration(
                      labelText: 'Baliza', border: OutlineInputBorder()),
                  items: devs
                      .map((d) => DropdownMenuItem(
                          value: d.id,
                          child: Text(d.name.isEmpty ? d.uniqueId : d.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _devId = v),
                ),
                const SizedBox(height: 8),
                if (sel != null)
                  ...List.generate(_types.length, (i) {
                    final st = _for(sel);
                    return SwitchListTile(
                      dense: true,
                      title: Text(_types[i]),
                      value: st[i],
                      onChanged: (v) => setState(() => st[i] = v),
                    );
                  }),
              ],
            ),
    );
  }
}
