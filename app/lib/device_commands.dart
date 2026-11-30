/// Generador de comandos SMS para configurar cada modelo de baliza contra el
/// servidor. Los puertos son los que Traccar usa por protocolo; los comandos
/// están sacados de la documentación de cada familia de equipos.
///
/// Importante: la sintaxis exacta puede variar según el firmware del equipo.
/// Hay que enviarlos desde el móvil autorizado y comprobar la respuesta del
/// equipo (apn ok, adminip ok, gprs ok...). Clave por defecto: 123456.

class SmsCommand {
  final String label; // para qué sirve
  final String sms; // texto exacto a enviar
  const SmsCommand(this.label, this.sms);
}

class DeviceModel {
  final String id;
  final String label;
  final String protocol;
  final int port;
  const DeviceModel(this.id, this.label, this.protocol, this.port);
}

/// Modelos soportados. gt06 usa dominio; el resto (familia Coban/H02) usan IP.
const List<DeviceModel> kModels = [
  DeviceModel('gt06', 'GT06 / AT4 (Concox)', 'gt06', 5023),
  DeviceModel('gps103', 'Coban TK103 / GPS103', 'gps103', 5001),
  DeviceModel('h02', 'H02 genérico', 'h02', 5013),
  DeviceModel('lkgps', 'LKGPS (LK209 / LK210)', 'h02', 5013),
  DeviceModel('tkstar', 'TKSTAR (TK905 / TK909)', 'h02', 5013),
];

DeviceModel modelById(String id) =>
    kModels.firstWhere((m) => m.id == id, orElse: () => kModels.first);

/// Operadoras de España y su APN de datos. El campo APN queda editable por si
/// algún firmware o tarifa usa otro valor. "Otra" deja escribirlo a mano.
const Map<String, String> kOperadores = {
  'Movistar': 'movistar.es',
  'Vodafone': 'airtelwap.es',
  'Orange': 'orangeworld',
  'Yoigo': 'internet',
  'MásMóvil': 'internet',
  'Digi': 'internet.digimobil.es',
  'O2': 'telefonica.es',
  'Simyo': 'orangeworld',
  'Lowi': 'airtelwap.es',
  'Pepephone': 'internet',
  'Lebara': 'gprsmov.lebaramobile.es',
  'Finetwork': 'fi.omv.es',
  'Otra (escribir)': '',
};

/// Devuelve los comandos SMS exactos para el modelo elegido.
/// [host] es el dominio (p.ej. demo.traccar.org) e [ip] su IP resuelta, que
/// la familia Coban/H02 suele exigir en el comando adminip.
List<SmsCommand> buildSmsCommands({
  required String modelId,
  required String host,
  String? ip,
  required int port,
  required String apn,
  String apnUser = '',
  String apnPass = '',
  String pass = '123456',
  String adminPhone = '',
}) {
  final p = pass.trim().isEmpty ? '123456' : pass.trim();
  if (modelId == 'gt06') {
    final apnCmd =
        apnUser.isNotEmpty ? 'APN,$apn,$apnUser,$apnPass#' : 'APN,$apn#';
    return [
      SmsCommand('APN (datos móviles)', apnCmd),
      SmsCommand('Servidor', 'SERVER,1,$host,$port,0#'),
    ];
  }
  // Familia Coban / H02 / LKGPS / TKSTAR: comandos "<orden><clave> <valor>".
  // adminip suele necesitar IP, no dominio.
  final target = (ip != null && ip.isNotEmpty) ? ip : host;
  return [
    if (adminPhone.isNotEmpty)
      SmsCommand('Número administrador', 'admin$p $adminPhone'),
    SmsCommand('APN (datos móviles)', 'apn$p $apn'),
    if (apnUser.isNotEmpty) SmsCommand('Usuario APN', 'apnuser$p $apnUser'),
    if (apnPass.isNotEmpty) SmsCommand('Clave APN', 'apnpasswd$p $apnPass'),
    SmsCommand('Servidor (IP y puerto)', 'adminip$p $target $port'),
    SmsCommand('Activar GPRS', 'gprs$p'),
    SmsCommand('Comprobar estado', 'check$p'),
  ];
}
