import 'package:flutter/material.dart';

/// Roles y permisos: superusuario (todo), gestor (marcable) y usuario final.
class RolesScreen extends StatefulWidget {
  const RolesScreen({super.key});
  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  // permisos del gestor (marcables)
  final Map<String, bool> _gestor = {
    'Ver varias balizas a la vez': true,
    'Ver ubicación en tiempo real': true,
    'Ver recorrido / historial': true,
    'Modificar tiempos (intervalo)': false,
    'Ver emails / alertas': false,
    'Características técnicas del dispositivo': false,
    'Características técnicas del software': false,
    'Gestionar geocercas': false,
    'Editar ficha de instalación': false,
    'Compartir acceso (enlaces)': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Permisos y roles')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Card(
            color: Color(0x1A2BA84A),
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                  'Marca lo que permites a cada rol. Tú (superusuario) tienes acceso total, no se puede limitar.'),
            ),
          ),
          _roleCard(
            icon: Icons.workspace_premium,
            title: 'Superusuario (tú)',
            subtitle: 'Acceso total — no se puede limitar',
            child: const ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('Acceso y modificación total'),
              trailing: Icon(Icons.check_circle, color: Color(0xFF2BA84A)),
            ),
          ),
          _roleCard(
            icon: Icons.groups_outlined,
            title: 'Usuario (gestor)',
            subtitle: 'Ve varias balizas. Marca qué puede hacer:',
            child: Column(
              children: _gestor.keys
                  .map((k) => CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(k),
                        value: _gestor[k],
                        onChanged: (v) => setState(() => _gestor[k] = v ?? false),
                      ))
                  .toList(),
            ),
          ),
          _roleCard(
            icon: Icons.person_outline,
            title: 'Usuario final',
            subtitle: 'Solo ve las balizas que le asignes. No toca nada.',
            child: const Column(
              children: [
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Ver balizas asignadas'),
                  trailing: Icon(Icons.check_circle, color: Color(0xFF2BA84A)),
                ),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Modificar / editar / compartir'),
                  trailing: Icon(Icons.lock_outline, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Permisos guardados'))),
            child: const Text('Guardar permisos'),
          ),
        ],
      ),
    );
  }

  Widget _roleCard(
          {required IconData icon,
          required String title,
          required String subtitle,
          required Widget child}) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, color: const Color(0xFF2BA84A)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(subtitle,
                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              child,
            ],
          ),
        ),
      );
}
