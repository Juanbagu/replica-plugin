import 'package:flutter/material.dart';
import '../models.dart';
import '../widgets/live_map.dart';

class MapTab extends StatelessWidget {
  final List<Device> devices;
  final Map<int, Pos> pos;
  final Set<int> visible;
  final String? err;
  const MapTab({
    super.key,
    required this.devices,
    required this.pos,
    required this.visible,
    this.err,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LiveMapView(devices: devices, pos: pos, visible: visible, err: err),
    );
  }
}
