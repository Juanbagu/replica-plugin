import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../traccar.dart';
import '../models.dart';

class TechSheetScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  const TechSheetScreen({super.key, required this.api, required this.device});
  @override
  State<TechSheetScreen> createState() => _TechSheetScreenState();
}

class _TechSheetScreenState extends State<TechSheetScreen> {
  Pos? _p;
  String? _busyCmd;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final m = await widget.api.positionsFor([widget.device.id]);
      if (mounted) setState(() => _p = m[widget.device.id]);
    } catch (_) {}
  }

  static const _cmds = {
    'Encender GPS': 'GPSON,1#',
    'Apagar GPS': 'GPSON,0#',
    'Encender datos (GPRS)': 'GPRSON,1#',
    'Apagar datos (GPRS)': 'GPRSON,0#',
    'Activar sensor de vibración': 'SHOCK,ON#',
    'Quitar sensor de vibración': 'SHOCK,OFF#',
    'Reportar cada 30 s': 'TIMER,30#',
    'Pedir posición ahora': 'WHERE#',
    'Reiniciar equipo': 'RESET#',
  };

  Future<void> _send(String label, String data) async {
    setState(() => _busyCmd = label);
    try {
      await widget.api.sendCommand(widget.device.id, data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Enviado: $label ($data). Confirma en el equipo.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('No se pudo enviar: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyCmd = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    final p = _p;
    return Scaffold(
      appBar: AppBar(title: const Text('Ficha técnica')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _card('Salud del dispositivo', [
            Row(children: [
              const Expanded(child: Text('Estado general')),
              Chip(
                label: Text(d.status == 'online' ? 'Buena' : 'Revisar'),
                backgroundColor: d.status == 'online'
                    ? const Color(0x332F9E44)
                    : const Color(0x33E8820C),
              ),
            ]),
            const Text('Según lo que reporta el equipo (batería, cobertura, reportes).',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ]),
          _card('Identificación', [
            _kv('Nombre', d.name.isEmpty ? '—' : d.name),
            _kv('IMEI', d.uniqueId),
            _kv('Matrícula', (d.attributes['instMatricula'] as String?)?.isNotEmpty == true
                ? d.attributes['instMatricula'] as String
                : '—'),
            _kv('Operación', (d.attributes['instOperacion'] as String?) ?? '—'),
          ]),
          _card('Estado en vivo', [
            _kv('Conexión', d.status == 'online' ? 'En línea' : 'Sin conexión'),
            _kv('Batería', p?.attr['battery'] != null ? '${p!.attr['battery']} V' : '—'),
            _kv('GPS', p == null ? '—' : (p.valid ? '${p.sats ?? '?'} satélites' : 'sin señal')),
            _kv('GSM (rssi)', '${p?.attr['rssi'] ?? '—'}'),
            _kv('Última señal', p?.serverTime ?? '—'),
          ]),
          _card('Configuración actual', [
            _kvLong('Servidor al que emite', widget.api.base.replaceAll('https://', '')),
            _kv('Protocolo', p?.attr['protocol']?.toString() ?? 'GT06'),
          ]),
          _card('Comandos rápidos', [
            const Text('Se envían al equipo a través del servidor. Pulsa el botón para enviar; el icono copia el texto.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 4),
            ..._cmds.entries.map((e) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.key),
                  subtitle: Text(e.value,
                      style: const TextStyle(
                          fontFamily: 'monospace', color: Color(0xFF2BA84A))),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Copiar',
                        icon: const Icon(Icons.copy, size: 18),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: e.value));
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Copiado: ${e.value}')));
                        },
                      ),
                      FilledButton.tonal(
                        onPressed: _busyCmd != null
                            ? null
                            : () => _send(e.key, e.value),
                        child: _busyCmd == e.key
                            ? const SizedBox(
                                height: 14,
                                width: 14,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Enviar'),
                      ),
                    ],
                  ),
                )),
          ]),
        ],
      ),
    );
  }

  Widget _card(String title, List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...children,
            ],
          ),
        ),
      );

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(flex: 2, child: Text(k, style: const TextStyle(color: Colors.grey))),
            Expanded(
                flex: 3,
                child: Text(v,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );

  Widget _kvLong(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k, style: const TextStyle(color: Colors.grey)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
