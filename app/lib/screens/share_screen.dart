import 'package:flutter/material.dart';
import '../models.dart';

/// Compartir acceso con enlace temporal.
/// PENDIENTE: requiere el backend propio (enlaces firmados que caducan y solo
/// muestran las balizas elegidas). No se simula ningún enlace.
class ShareScreen extends StatelessWidget {
  final List<Device> devices;
  const ShareScreen({super.key, required this.devices});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compartir acceso')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            color: Color(0x1A2BA84A),
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                  'Enlace temporal para ver las balizas que elijas, con caducidad y opción de incluir el historial.'),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Pendiente de implementar.\n\n'
                'Necesita el servidor propio con dominio (enlaces que caducan y muestran solo las balizas marcadas). '
                'Hasta entonces no se genera ningún enlace.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Balizas disponibles: ${devices.length}',
              style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
