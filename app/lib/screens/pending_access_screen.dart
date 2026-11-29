import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../boot.dart';

/// Usuario identificado en Supabase cuyo acceso a los datos en vivo todavía no
/// está habilitado (se sirve de forma segura por función de servidor — siguiente paso).
class PendingAccessScreen extends StatelessWidget {
  const PendingAccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('GeoFleet')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_user_outlined,
                  size: 56, color: Color(0xFF2BA84A)),
              const SizedBox(height: 14),
              Text('Has entrado como $email',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Tu acceso a los equipos lo está terminando de preparar tu administrador. Podrás ver aquí las balizas que te asigne.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (!context.mounted) return;
                  Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const RootGate()),
                      (r) => false);
                },
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
