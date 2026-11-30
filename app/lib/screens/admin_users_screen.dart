import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../traccar.dart';
import '../models.dart';
import '../device_commands.dart';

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
  final _apn = TextEditingController();
  final _devPass = TextEditingController(text: '123456');
  final _adminPhone = TextEditingController();
  final _devPhone = TextEditingController(); // nº de la SIM de la baliza
  String _modelId = 'gt06';
  String _operador = 'Movistar';
  bool _addingDev = false;
  String? _devMsg;
  bool _devOk = false;
  List<SmsCommand> _cmds = [];
  String _lastDevName = ''; // para guardar contacto tras el alta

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
    _apn.text = kOperadores[_operador] ?? '';
    _loadAll();
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    _devName.dispose();
    _imei.dispose();
    _apn.dispose();
    _devPass.dispose();
    _adminPhone.dispose();
    _devPhone.dispose();
    super.dispose();
  }

  /// Abre la app de mensajes con el nº de la baliza y el comando ya escritos.
  Future<void> _sendSms(String command) async {
    final phone = _devPhone.text.trim();
    final uri = Uri(
        scheme: 'sms',
        path: phone,
        queryParameters: {'body': command});
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No se pudo abrir la app de mensajes.')));
      }
    }
  }

  /// Abre la pantalla de nuevo contacto con el nombre y el teléfono ya puestos.
  Future<void> _saveContact() async {
    final phone = _devPhone.text.trim();
    if (phone.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Pon el nº de teléfono de la baliza primero.')));
      }
      return;
    }
    final intent = AndroidIntent(
      action: 'android.intent.action.INSERT',
      type: 'vnd.android.cursor.dir/contact',
      arguments: {
        'name': _lastDevName.isEmpty ? 'Baliza' : _lastDevName,
        'phone': phone,
      },
    );
    try {
      await intent.launch();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No se pudo abrir la agenda de contactos.')));
      }
    }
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
      _cmds = [];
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
      // Genera los comandos SMS para configurar el equipo.
      final model = modelById(_modelId);
      final host = Uri.parse(widget.api.base).host;
      String? ip;
      if (_modelId != 'gt06') {
        // La familia Coban/H02 suele exigir IP en el comando adminip.
        try {
          final res = await InternetAddress.lookup(host);
          final v4 = res.firstWhere((a) => a.type == InternetAddressType.IPv4,
              orElse: () => res.first);
          ip = v4.address;
        } catch (_) {}
      }
      final cmds = _apn.text.trim().isEmpty
          ? <SmsCommand>[]
          : buildSmsCommands(
              modelId: _modelId,
              host: host,
              ip: ip,
              port: model.port,
              apn: _apn.text.trim(),
              pass: _devPass.text.trim(),
              adminPhone: _adminPhone.text.trim(),
            );
      if (!mounted) return;
      setState(() {
        _devOk = true;
        _lastDevName = name.isEmpty ? imei : name;
        _devMsg = _apn.text.trim().isEmpty
            ? 'Baliza añadida: $_lastDevName. Indica el APN para generar los comandos SMS.'
            : 'Baliza añadida: $_lastDevName. Envía estos comandos al número de la baliza, en orden:';
        _cmds = cmds;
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

  Widget _cmdRow(SmsCommand c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.label,
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
                SelectableText(c.sms,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 14)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copiar',
            icon: const Icon(Icons.copy, size: 20),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: c.sms));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Comando copiado'),
                  duration: Duration(seconds: 1)));
            },
          ),
          IconButton(
            tooltip: 'Enviar por SMS',
            icon: const Icon(Icons.send, size: 20, color: Color(0xFF2BA84A)),
            onPressed: () => _sendSms(c.sms),
          ),
        ],
      ),
    );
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
          DropdownButtonFormField<String>(
            value: _modelId,
            decoration: const InputDecoration(
                labelText: 'Modelo de baliza', border: OutlineInputBorder()),
            items: kModels
                .map((m) =>
                    DropdownMenuItem(value: m.id, child: Text(m.label)))
                .toList(),
            onChanged: (v) => setState(() => _modelId = v ?? 'gt06'),
          ),
          const SizedBox(height: 10),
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
          const SizedBox(height: 10),
          TextField(
              controller: _devPhone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Nº de teléfono de la baliza (SIM)',
                  hintText: 'al que se mandan los SMS',
                  border: OutlineInputBorder())),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _operador,
            decoration: const InputDecoration(
                labelText: 'Operadora de la SIM', border: OutlineInputBorder()),
            items: kOperadores.keys
                .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                .toList(),
            onChanged: (v) {
              setState(() {
                _operador = v ?? 'Movistar';
                final apn = kOperadores[_operador] ?? '';
                if (apn.isNotEmpty) _apn.text = apn; // autocompleta el APN
              });
            },
          ),
          const SizedBox(height: 10),
          TextField(
              controller: _apn,
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'APN (editable)',
                  hintText: 'se rellena según la operadora',
                  border: OutlineInputBorder())),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                  controller: _devPass,
                  decoration: const InputDecoration(
                      labelText: 'Clave equipo',
                      hintText: '123456',
                      border: OutlineInputBorder())),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                  controller: _adminPhone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'Nº admin (opcional)',
                      hintText: '0034…',
                      border: OutlineInputBorder())),
            ),
          ]),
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
          if (_cmds.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: const Color(0x112BA84A),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        'Comandos SMS · ${modelById(_modelId).label}  (puerto ${modelById(_modelId).port})',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text(
                        'Envíalos uno a uno, en orden, desde el móvil autorizado al número de la SIM de la baliza. El equipo debería responder (apn ok, adminip ok, gprs ok…). La clave por defecto es 123456.',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 10),
                    ..._cmds.map(_cmdRow),
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      onPressed: _saveContact,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Guardar en contactos'),
                    ),
                  ],
                ),
              ),
            ),
          ],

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
