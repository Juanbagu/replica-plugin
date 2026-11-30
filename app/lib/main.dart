import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'boot.dart';
import 'notifier.dart';
import 'background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  // Nada de esto debe impedir que la app abra: si falla, se ignora.
  try {
    await Notifier.init();
  } catch (_) {}
  try {
    await initBackgroundService();
  } catch (_) {}
  runApp(const GeoFleetApp());
}

class GeoFleetApp extends StatelessWidget {
  const GeoFleetApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeoFleet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2BA84A),
        useMaterial3: true,
      ),
      home: const RootGate(),
    );
  }
}
