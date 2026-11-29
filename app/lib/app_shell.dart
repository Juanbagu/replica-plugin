import 'dart:async';
import 'package:flutter/material.dart';
import 'traccar.dart';
import 'models.dart';
import 'notifier.dart';
import 'screens/map_tab.dart';
import 'screens/devices_tab.dart';
import 'screens/alerts_tab.dart';
import 'screens/panel_tab.dart';
import 'screens/settings_tab.dart';

/// Contenedor con la barra inferior y el estado compartido (dispositivos,
/// posiciones y qué balizas se ven en el mapa).
class AppShell extends StatefulWidget {
  final Traccar api;
  const AppShell({super.key, required this.api});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;
  List<Device> devices = [];
  Map<int, Pos> pos = {};
  Set<int> visible = {}; // ids que se muestran en el mapa
  bool _firstLoad = true;
  String? err;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final devs = await widget.api.devices();
      final p = await widget.api.positionsFor(devs.map((d) => d.id).toList());
      if (!mounted) return;
      setState(() {
        devices = devs;
        pos = p;
        err = null;
        if (_firstLoad) {
          visible = devs.map((d) => d.id).toSet(); // por defecto, todas visibles
          _firstLoad = false;
        }
      });
      Notifier.process(devs, p); // avisa de arranques/paradas/cobertura
    } catch (e) {
      if (mounted) setState(() => err = '$e');
    }
  }

  void toggleVisible(int id) {
    setState(() {
      if (visible.contains(id)) {
        visible.remove(id);
      } else {
        visible.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      MapTab(devices: devices, pos: pos, visible: visible, err: err),
      DevicesTab(
          api: widget.api,
          devices: devices,
          pos: pos,
          visible: visible,
          onToggle: toggleVisible),
      AlertsTab(api: widget.api, devices: devices),
      PanelTab(api: widget.api, devices: devices),
      const SettingsTab(),
    ];
    return Scaffold(
      body: SafeArea(child: tabs[_tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Mapa'),
          NavigationDestination(
              icon: Icon(Icons.gps_fixed), label: 'Equipos'),
          NavigationDestination(
              icon: Icon(Icons.notifications_outlined), label: 'Alertas'),
          NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined), label: 'Panel'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined), label: 'Ajustes'),
        ],
      ),
    );
  }
}
