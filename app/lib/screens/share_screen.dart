import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models.dart';

/// Compartir acceso con un enlace temporal.
class ShareScreen extends StatefulWidget {
  final List<Device> devices;
  const ShareScreen({super.key, required this.devices});
  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final Set<int> _sel = {};
  bool _history = false;
  String _dur = '24 horas';
  String? _link;

  @override
  void initState() {
    super.initState();
    if (widget.devices.isNotEmpty) _sel.add(widget.devices.first.id);
  }

  @override
  Widget build(BuildContext context) {
    const durs = ['1 hora', '24 horas', '7 días', '30 días'];
    return Scaffold(
      appBar: AppBar(title: const Text('Compartir acceso')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Card(
            color: Color(0x1A2BA84A),
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                  'Genera un enlace temporal para ver las balizas marcadas durante el tiempo que elijas. Cuando caduca, deja de funcionar.'),
            ),
          ),
          const SizedBox(height: 8),
          const Text('Balizas a compartir',
              style: TextStyle(fontWeight: FontWeight.bold)),
          ...widget.devices.map((d) => CheckboxListTile(
                dense: true,
                title: Text(d.name.isEmpty ? d.uniqueId : d.name),
                value: _sel.contains(d.id),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _sel.add(d.id);
                  } else {
                    _sel.remove(d.id);
                  }
                }),
              )),
          const SizedBox(height: 8),
          const Text('Duración del enlace',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: durs
                .map((x) => ChoiceChip(
                      label: Text(x),
                      selected: _dur == x,
                      onSelected: (_) => setState(() => _dur = x),
                    ))
                .toList(),
          ),
          SwitchListTile(
            title: const Text('Incluir recorrido / historial'),
            value: _history,
            onChanged: (v) => setState(() => _history = v),
          ),
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: _sel.isEmpty
                ? null
                : () => setState(() => _link =
                    'https://geofleet.app/v/${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}'),
            icon: const Icon(Icons.link),
            label: const Text('Generar enlace'),
          ),
          if (_link != null) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Enlace generado',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    SelectableText(_link!,
                        style: const TextStyle(
                            fontFamily: 'monospace', color: Color(0xFF2BA84A))),
                    const SizedBox(height: 6),
                    Text(
                        'Caduca en $_dur · ${_sel.length} baliza(s) · historial: ${_history ? 'sí' : 'no'}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _link!));
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Enlace copiado')));
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copiar enlace'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
