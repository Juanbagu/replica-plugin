import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../traccar.dart';
import '../models.dart';

/// Gestión de usuarios y balizas (solo superadmin):
/// - Crea usuarios (email, contraseña, rol) con la función segura admin-create-user.
/// - Lista todos los usuarios dados de alta.
/// - Asigna balizas a cada usuario y muestra qué usuario corresponde a cada baliza.
class AdminUsersScreen extends StatefulWidget {
  final Traccar api;
  final List<Device> devices; // balizas de Traccar (ya cargadas)
  const AdminUsersScreen({super.key, required this.api, required this.devices});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  String _role = 'final';
  bool _creating = false;
  String? _msg;
  bool _ok = false;

  // Alta de balizas
  final _devName = TextEditingController();
  final _imei = TextEditingController();
  bool _addingDev = false;
  String? _devMsg;
  bool _devOk = false;

  bool _loading = true;
  String? _loadErr;
  List<Map<String, dynamic>> _supaDevices = []; // id(uuid), traccar_id, name, unique_id
  List<Map<String, dynamic>> _users = []; // id, email, full_name, role
  // device_id(uuid) -> set de user_id
  Map<String, Set<String>> _byDevice = {};

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    _devName.dispose();
    _imei.dispose();
    super.dispose();
  }

  /// Crea una baliza nueva en Traccar y la sincroniza en Supabase para asignarla.
  Future<void> _addDevice() async {
    final imei = _imei.text.trim();
    final name = _devName.text.trim();
    if (imei.isEmpty) {
      setState(() {
        _devOk = false;
        _devMsg = 'Pon el IMEI de la baliza.';
      });
      return;
    }
    setState(() {
      _addingDev = true;
      _devMsg = null;
    });
    try {
      await widget.api.createDevice(name.isEmpty ? imei : name, imei);
      // Relee las balizas de Traccar y las sincroniza en Supabase.
      final devs = await widget.api.devices();
      if (devs.isNotEmpty) {
        await _db.from('devices').upsert(
            devs
                .map((d) => {
                      'traccar_id': d.id,
                      'unique_id': d.uniqueId,
                      'name': d.name,
                    })
                .toList(),
            onConflict: 'traccar_id');
      }
      if (!mounted) return;
      setState(() {
        _devOk = true;
        _devMsg = 'Baliza añadida: ${name.isEmpty ? imei : name}.';
        _devName.clear();
        _imei.clear();
      });
      await _loadAll();
    } catch (e) {
      if (mounted) {
        setState(() {
          _devOk = false;
          _devMsg = 'No se pudo añadir: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _addingDev = false);
    }
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _loadErr = null;
    });
    try {
      // Sincroniza las balizas de Traccar en Supabase (para poder asignarlas)
      if (widget.devices.isNotEmpty) {
        final rows = widget.devices
            .map((d) => {
                  'traccar_id': d.id,
                  'unique_id': d.uniqueId,
                  'name': d.name,
                })
            .toList();
        await _db.from('devices').upsert(rows, onConflict: 'traccar_id');
      }
      final sd = await _db
          .from('devices')
          .select('id, traccar_id, name, unique_id')
          .order('name');
      final us = await _db
          .from('profiles')
          .select('id, email, full_name, role')
          .order('created_at');
      final asg =
          await _db.from('device_assignments').select('user_id, device_id');

      final byDevice = <String, Set<String>>{};
      for (final a in (asg as List)) {
        final dev = a['device_id'] as String;
        final usr = a['user_id'] as String;
        byDevice.putIfAbsent(dev, () => <String>{}).add(usr);
      }
      if (!mounted) return;
      setState(() {
        _supaDevices = List<Map<String, dynamic>>.from(sd as List);
        _users = List<Map<String, dynamic>>.from(us as List);
        _byDevice = byDevice;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadErr = '$e';
          _loading = false;
        });
      }
    }
  }

  String _emailOf(String userId) {
    final u = _users.firstWhere((e) => e['id'] == userId, orElse: () => {});
    return (u['full_name'] as String?)?.isNotEmpty == true
        ? u['full_name'] as String
        : (u['email'] as String? ?? userId);
  }

  Future<void> _create() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    if (email.isEmpty || pass.length < 8) {
      setState(() {
        _ok = false;
        _msg = 'Pon un email y una contraseña de al menos 8 caracteres.';
      });
      return;
    }
    setState(() {
      _creating = true;
      _msg = null;
    });
    try {
      await _db.functions.invoke('admin-create-user', body: {
        'email': email,
        'password': pass,
        'role': _role,
        'full_name': _name.text.trim(),
      });
      setState(() {
        _ok = true;
        _msg = 'Usuario creado: $email. Dale ese email y contraseña para que entre.';
        _email.clear();
        _pass.clear();
        _name.clear();
      });
      await _loadAll();
    } on FunctionException catch (e) {
      final d = e.details;
      final msg = (d is Map && d['error'] != null)
          ? d['error'].toString()
          : 'No se pudo crear (código ${e.status}).';
      setState(() {
        _ok = false;
        _msg = msg;
      });
    } catch (e) {
      setState(() {
        _ok = false;
        _msg = 'Error: $e';
      });
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _assignFor(Map<String, dynamic> user) async {
    final userId = user['id'] as String;
    final selected = <String>{
      for (final e in _byDevice.entries)
        if (e.value.contains(userId)) e.key
    };
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (ctx) {
        final local = Set<String>.from(selected);
        return StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: Text('Balizas de ${_emailOf(userId)}'),
            content: SizedBox(
              width: double.maxFinite,
              child: _supaDevices.isEmpty
                  ? const Text('No hay balizas sincronizadas todavía.')
                  : ListView(
                      shrinkWrap: true,
                      children: _supaDevices.map((d) {
                        final id = d['id'] as String;
                        final name = (d['name'] as String?)?.isNotEmpty == true
                            ? d['name'] as String
                            : (d['unique_id'] as String? ?? 'baliza');
                        return CheckboxListTile(
                          dense: true,
                          title: Text(name),
                          value: local.contains(id),
                          onChanged: (v) => setD(() {
                            if (v == true) {
                              local.add(id);
                            } else {
                              local.remove(id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, local),
                  child: const Text('Guardar')),
            ],
          ),
        );
      },
    );
    if (result == null) return;
    final toAdd = result.difference(selected);
    final toRemove = selected.difference(result);
    try {
      for (final devId in toAdd) {
        await _db.from('device_assignments').insert({'user_id': userId, 'device_id': devId});
      }
      for (final devId in toRemove) {
        await _db
            .from('device_assignments')
            .delete()
            .eq('user_id', userId)
            .eq('device_id', devId);
      }
      await _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('No se pudo guardar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final otros = _users.where((u) => u['role'] != 'superadmin').toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios y balizas'),
        actions: [
          IconButton(onPressed: _loadAll, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ----- Añadir baliza -----
          const Text('Añadir baliza',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
              'Da de alta un equipo nuevo con su IMEI. Después podrás asignarlo a un usuario.',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 12),
          TextField(
              controller: _devName,
              decoration: const InputDecoration(
                  labelText: 'Nombre de la baliza (opcional)',
                  border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: _imei,
              keyboardType: TextInputType.number,
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'IMEI', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          if (_devMsg != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_devMsg!,
                  style: TextStyle(
                      color: _devOk ? const Color(0xFF157A43) : Colors.red)),
            ),
          FilledButton.icon(
            onPressed: _addingDev ? null : _addDevice,
            icon: _addingDev
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.add_location_alt_outlined),
            label: const Text('Añadir baliza'),
          ),

          const Divider(height: 32),

          // ----- Crear usuario -----
          const Text('Dar de alta un usuario',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
              'Creas la cuenta y le pasas el email y la contraseña. Entrará con un solo login.',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 12),
          TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Nombre', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'Email', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: _pass,
              decoration: const InputDecoration(
                  labelText: 'Contraseña (mín. 8)', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Final'),
                value: 'final',
                groupValue: _role,
                onChanged: (v) => setState(() => _role = v!),
              ),
            ),
            Expanded(
              child: RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Gestor'),
                value: 'gestor',
                groupValue: _role,
                onChanged: (v) => setState(() => _role = v!),
              ),
            ),
          ]),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_msg!,
                  style: TextStyle(
                      color: _ok ? const Color(0xFF157A43) : Colors.red)),
            ),
          FilledButton(
            onPressed: _creating ? null : _create,
            child: _creating
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Crear usuario'),
          ),

          const Divider(height: 32),

          // ----- Usuarios -----
          const Text('Usuarios dados de alta',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator())),
          if (_loadErr != null)
            Text('Error: $_loadErr', style: const TextStyle(color: Colors.red)),
          if (!_loading && otros.isEmpty)
            const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Todavía no has dado de alta a nadie.')),
          ...otros.map((u) {
            final uid = u['id'] as String;
            final nAsig = _byDevice.values.where((s) => s.contains(uid)).length;
            return Card(
              child: ListTile(
                leading: Icon(
                    u['role'] == 'gestor' ? Icons.manage_accounts : Icons.person_outline),
                title: Text((u['full_name'] as String?)?.isNotEmpty == true
                    ? u['full_name'] as String
                    : (u['email'] as String? ?? '')),
                subtitle: Text(
                    '${u['email']} · ${u['role'] == 'gestor' ? 'Gestor' : 'Final'} · $nAsig balizas'),
                trailing: TextButton(
                    onPressed: () => _assignFor(u),
                    child: const Text('Asignar')),
              ),
            );
          }),

          const Divider(height: 32),

          // ----- Balizas y su usuario -----
          const Text('Balizas y quién las ve',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          if (!_loading && _supaDevices.isEmpty)
            const Padding(
                padding: EdgeInsets.all(8),
                child: Text('No hay balizas sincronizadas.')),
          ..._supaDevices.map((d) {
            final id = d['id'] as String;
            final name = (d['name'] as String?)?.isNotEmpty == true
                ? d['name'] as String
                : (d['unique_id'] as String? ?? 'baliza');
            final users = _byDevice[id] ?? <String>{};
            final who = users.isEmpty
                ? 'Sin asignar (la ven todos por ahora)'
                : users.map(_emailOf).join(', ');
            return Card(
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.gps_fixed),
                title: Text(name),
                subtitle: Text(who,
                    style: TextStyle(
                        color: users.isEmpty ? Colors.grey : null)),
              ),
            );
          }),
        ],
      ),
    );
  }
}
