import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'traccar.dart';
import 'app_shell.dart';
import 'screens/auth_screen.dart';
import 'screens/traccar_setup_screen.dart';
import 'screens/pending_access_screen.dart';

/// Puerta de entrada: con UN solo login de Supabase, la app decide a dónde entrar.
/// - Sin sesión → acceso de Supabase.
/// - Superadmin → coge sola la sesión de Traccar guardada (login único); si aún
///   no está configurada, la configura una única vez.
/// - Resto de usuarios → de momento, acceso en preparación (el acceso seguro a
///   los datos en vivo se sirve por función de servidor, el siguiente paso).
class RootGate extends StatefulWidget {
  const RootGate({super.key});
  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = Supabase.instance.client;
    Widget next;
    if (client.auth.currentSession == null) {
      next = const AuthScreen();
    } else {
      final uid = client.auth.currentUser!.id;
      String role = 'final';
      try {
        final prof = await client
            .from('profiles')
            .select('role')
            .eq('id', uid)
            .maybeSingle();
        role = (prof?['role'] as String?) ?? 'final';
      } catch (_) {}

      if (role == 'superadmin') {
        Map<String, dynamic>? tc;
        try {
          tc = await client
              .from('traccar_credentials')
              .select()
              .eq('id', 1)
              .maybeSingle();
        } catch (_) {}
        if (tc != null) {
          next = AppShell(api: Traccar(tc['base_url'] as String, tc['auth'] as String));
        } else {
          next = const TraccarSetupScreen();
        }
      } else {
        next = const PendingAccessScreen();
      }
    }
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
