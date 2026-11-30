import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'boot.dart';
import 'notifier.dart';
import 'background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  await Notifier.init();
  await initBackgroundService();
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
