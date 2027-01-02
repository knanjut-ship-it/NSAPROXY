import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_wireguard_tunnel/flutter_wireguard_tunnel.dart';

const supabaseUrl = 'https://jfeuqafkplaupfblvybn.supabase.co';
const supabaseAnonKey =
    'sb_publishable_IAGb-4w89Tldj8jopn0OFQ_e0YYdZpj';

final supabase = Supabase.instance.client;

const bg = Color(0xFF050814);
const panel = Color(0xFF0B1324);
const blue = Color(0xFF315CFF);
const cyan = Color(0xFF00C9F2);
const purple = Color(0xFF743BEE);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const NsaProxyApp());
}

class NsaProxyApp extends StatelessWidget {
  const NsaProxyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NSA PROXY',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF0A1222),
          indicatorColor: purple,
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            color: states.contains(WidgetState.selected) ? Colors.white : Colors.white54,
            fontSize: 10,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
          )),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? Colors.white : Colors.white54,
          )),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF243650)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: blue, width: 1.5),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (supabase.auth.currentSession == null) {
          return const AuthPage();
        }
        return const HomePage();
      },
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool isRegister = false;
  bool busy = false;
  bool obscure = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> submit() async {
    final mail = email.text.trim();
    final pass = password.text;

    if (mail.isEmpty || pass.isEmpty) {
      message('Email dan password wajib diisi.');
      return;
    }

    if (pass.length < 6) {
      message('Password minimal 6 karakter.');
      return;
    }

    if (isRegister && pass != confirmPassword.text) {
      message('Konfirmasi password tidak sama.');
      return;
    }

    setState(() => busy = true);

    try {
      if (isRegister) {
        final result = await supabase.auth.signUp(
          email: mail,
          password: pass,
        );

        if (result.session == null) {
          message(
            'Pendaftaran berhasil. Periksa email untuk konfirmasi akun.',
          );
        }
      } else {
        await supabase.auth.signInWithPassword(
          email: mail,
          password: pass,
        );
      }
    } on AuthException catch (e) {
      message(e.message);
    } catch (e) {
      message('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resetPassword() async {
    final mail = email.text.trim();

    if (mail.isEmpty) {
      message('Isi email terlebih dahulu.');
      return;
    }

    try {
      await supabase.auth.resetPasswordForEmail(mail);
      message('Link reset password dikirim jika email terdaftar.');
    } catch (e) {
      message('Gagal mengirim link reset: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 28),
                  const BrandMark(),
                  const SizedBox(height: 34),
                  Text(
                    isRegister ? 'BUAT AKUN' : 'SELAMAT DATANG',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isRegister
                        ? 'Daftar untuk mulai menggunakan NSA PROXY'
                        : 'Masuk ke akun NSA PROXY kamu',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: password,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() => obscure = !obscure);
                        },
                        icon: Icon(
                          obscure
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                      ),
                    ),
                  ),
                  if (isRegister) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: confirmPassword,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Ulangi password',
                        prefixIcon: Icon(Icons.lock_reset),
                      ),
                    ),
                  ],
                  if (!isRegister)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: resetPassword,
                        child: const Text('Lupa password?'),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: blue,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: busy
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            isRegister ? 'DAFTAR SEKARANG' : 'MASUK',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () {
                            setState(() => isRegister = !isRegister);
                          },
                    child: Text(
                      isRegister
                          ? 'Sudah punya akun? Masuk'
                          : 'Belum punya akun? Daftar',
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'NSA PROXY • SECURE CONNECTION',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 11,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 92,
          width: 92,
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: blue.withValues(alpha: .7)),
            boxShadow: [
              BoxShadow(
                color: blue.withValues(alpha: .22),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(
            Icons.shield_moon_outlined,
            size: 48,
            color: cyan,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'NSA PROXY',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
        const Text(
          'FAST • PRIVATE • SECURE',
          style: TextStyle(
            color: cyan,
            fontSize: 10,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const tunnel = WireGuardTunnel();
  final config = TextEditingController();
  final ip = TextEditingController();
  final manualCountry = TextEditingController();
  final manualCity = TextEditingController();
  final manualIsp = TextEditingController();
  final manualAsn = TextEditingController();
  final manualPostal = TextEditingController();
  final pk = TextEditingController();
  final addr = TextEditingController(text: '10.66.66.2/32');
  final dns = TextEditingController(text: '1.1.1.1');
  final pub = TextEditingController(text: 'KV4ZOQOGsIAJMFYLpLNEG6IQ0skqNTC1uqhzitXfbyg=');
  final endpoint = TextEditingController(text: '38.101.58.198:30002');
  final allowed = TextEditingController(text: '0.0.0.0/0');
  int page = 0;
  bool pageForward = true;
  String selectedHuntMode = 'NUSA Otomatis';
  int huntLimit = 5;
  bool connected = false, busy = false, ipBusy = false, loading = true, trialBusy = false;
  Map<String, dynamic>? ipResult, subscription;
  List<Map<String, dynamic>> huntResults = [];
  String? ipError, loadError;
  List<Map<String, dynamic>> plans = [];
  final List<Map<String, dynamic>> history = [];
  final List<Map<String, String>> profiles = [];
  User get user => supabase.auth.currentUser!;
  bool get isAdmin => user.appMetadata['role'] == 'admin';
  bool get unlimitedServers => isAdmin || user.appMetadata['server_limit'] == 'unlimited';

  @override
  void initState() { super.initState(); loadData(); refreshTunnel(); loadProfiles(); }

  @override
  void dispose() {
    config.dispose(); ip.dispose(); manualCountry.dispose(); manualCity.dispose();
    manualIsp.dispose(); manualAsn.dispose(); manualPostal.dispose();
    pk.dispose(); addr.dispose(); dns.dispose();
    pub.dispose(); endpoint.dispose(); allowed.dispose(); super.dispose();
  }

  void say(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating));
  }

  Future<void> loadProfiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('nsa_proxy_profiles_v1');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final restored = decoded.whereType<Map>().map((item) => Map<String, String>.from(item))
          .where((item) => (item['config'] ?? '').trim().isNotEmpty).toList();
        if (mounted) setState(() { profiles..clear()..addAll(restored); });
      }
    } catch (e) { say('Profil tersimpan tidak dapat dibaca: $e'); }
  }

  Future<void> saveProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nsa_proxy_profiles_v1', jsonEncode(profiles));
  }

  void loadProfile(int index) {
    if (index < 0 || index >= profiles.length) return;
    config.text = profiles[index]['config'] ?? '';
    setState(() => page = 3);
    say('Profil dimuat ke konfigurasi aktif.');
  }

  Future<void> renameProfile(int index) async {
    if (index < 0 || index >= profiles.length) return;
    final c = TextEditingController(text: profiles[index]['name'] ?? '');
    final name = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('Ubah nama profil'),
      content: TextField(controller: c, autofocus: true, maxLength: 32),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
        FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('SIMPAN')),
      ],
    ));
    c.dispose();
    if (name == null || name.isEmpty) return;
    setState(() => profiles[index]['name'] = name);
    await saveProfiles();
  }

  Future<void> deleteProfile(int index) async {
    if (index < 0 || index >= profiles.length) return;
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Hapus profil?'),
      content: const Text('Profil akan dihapus dari perangkat ini.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('BATAL')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('HAPUS')),
      ],
    ));
    if (ok != true) return;
    setState(() => profiles.removeAt(index));
    await saveProfiles();
  }

  Future<void> importConfigFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['conf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final value = (file.bytes != null
          ? utf8.decode(file.bytes!)
          : await File(file.path!).readAsString()).trim();
      WireGuardConfig.parse(value);
      config.text = value;
      final existing = profiles.indexWhere((p) => (p['config'] ?? '').trim() == value);
      if (existing >= 0) profiles.removeAt(existing);
      final profileName = file.name.toLowerCase().endsWith('.conf')
          ? file.name.substring(0, file.name.length - 5)
          : file.name;
      profiles.insert(0, {
        'name': profileName,
        'endpoint': file.name,
        'config': value,
      });
      await saveProfiles();
      if (mounted) setState(() {});
      say('Profil WireGuard berhasil diimpor dan disimpan di perangkat. Tidak perlu impor ulang.');
    } catch (e) {
      say('Gagal mengimpor profil WireGuard: $e');
    }
  }

  Future<void> copyActiveConfig() async {
    if (config.text.trim().isEmpty) { say('Belum ada konfigurasi untuk disalin.'); return; }
    await Clipboard.setData(ClipboardData(text: config.text.trim()));
    say('Konfigurasi disalin.');
  }

  void validateActiveConfig() {
    if (config.text.trim().isEmpty) { say('Masukkan konfigurasi terlebih dahulu.'); return; }
    try {
      WireGuardConfig.parse(config.text.trim());
      say('Format konfigurasi valid. Pastikan endpoint server aktif.');
    } catch (e) { say('Konfigurasi belum valid: $e'); }
  }

  Future<void> refreshTunnel() async {
    try {
      final s = await tunnel.state();
      if (mounted) setState(() => connected = s == WireGuardState.up);
    } catch (_) { if (mounted) setState(() => connected = false); }
  }

  Future<void> connectToggle() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (connected) {
        await tunnel.stop();
        if (mounted) setState(() => connected = false);
        say('Koneksi VPN diputus.');
      } else {
        if (config.text.trim().isEmpty) {
          await loadProfiles();
          if (profiles.isNotEmpty) config.text = profiles.first['config'] ?? '';
        }
        if (config.text.trim().isEmpty) { say('Belum ada profil WireGuard tersimpan. Profil perlu disiapkan satu kali.'); return; }
        final activeConfig = config.text.trim();
        final c = WireGuardConfig.parse(activeConfig);
        final savedIndex = profiles.indexWhere((p) => (p['config'] ?? '').trim() == activeConfig);
        if (savedIndex < 0) {
          profiles.insert(0, {
            'name': 'Profil WireGuard',
            'endpoint': '',
            'config': activeConfig,
          });
          await saveProfiles();
        }
        if (!await tunnel.prepare()) { say('Izin VPN Android belum diberikan.'); return; }
        await tunnel.start(c);
        final s = await tunnel.state();
        if (mounted) setState(() => connected = s == WireGuardState.up);
        say(connected ? 'NSA PROXY terhubung.' : 'Koneksi belum berhasil.');
      }
    } on WireGuardException catch (e) { say('WireGuard ' + e.code + ': ' + e.message); }
    catch (e) { say('Koneksi gagal: ' + e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> connectToCandidate(String candidateIp) async {
    if (busy) return;

    var raw = config.text.trim();
    if (raw.isEmpty && profiles.isNotEmpty) {
      raw = (profiles.first['config'] ?? '').trim();
    }
    if (raw.isEmpty) {
      say('Belum ada profil WireGuard. Siapkan profil valid satu kali terlebih dahulu.');
      return;
    }

    final lines = raw.split('\n');
    final endpointIndex = lines.indexWhere(
      (line) => line.trimLeft().startsWith('Endpoint'),
    );
    if (endpointIndex < 0 || !lines[endpointIndex].contains('=')) {
      say('Endpoint WireGuard tidak ditemukan di profil.');
      return;
    }

    final oldEndpoint = lines[endpointIndex].split('=').last.trim();
    final colon = oldEndpoint.lastIndexOf(':');
    if (colon < 0 || colon == oldEndpoint.length - 1) {
      say('Format endpoint WireGuard tidak valid.');
      return;
    }
    final port = oldEndpoint.substring(colon + 1);
    final host = candidateIp.contains(':') ? '[$candidateIp]' : candidateIp;
    lines[endpointIndex] = 'Endpoint = $host:$port';
    final candidateConfig = lines.join('\n');

    setState(() => busy = true);
    try {
      final parsed = WireGuardConfig.parse(candidateConfig);
      if (connected) {
        await tunnel.stop();
        if (mounted) setState(() => connected = false);
      }
      if (!await tunnel.prepare()) {
        say('Izin VPN Android belum diberikan.');
        return;
      }
      await tunnel.start(parsed);
      final state = await tunnel.state();
      if (mounted) {
        setState(() {
          connected = state == WireGuardState.up;
          if (connected) config.text = candidateConfig;
        });
      }
      say(connected
          ? 'Percobaan koneksi ke $candidateIp berhasil dimulai.'
          : 'Koneksi ke $candidateIp belum berhasil.');
    } on WireGuardException catch (e) {
      say('WireGuard \${e.code}: \${e.message}');
    } catch (e) {
      say('Gagal mencoba $candidateIp: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void submitManualCriteria() {
    final country = manualCountry.text.trim();
    final city = manualCity.text.trim();
    if (country.isEmpty || city.isEmpty) {
      setState(() {
        ipResult = null;
        ipError = 'Negara dan kota wajib diisi untuk Mode Manual.';
      });
      return;
    }
    setState(() {
      ipResult = null;
      ipError = 'Kriteria manual tersimpan di formulir: $city, $country. Mesin pencarian berdasarkan negara/kota/ISP/ASN/kode pos belum tersedia di API, jadi belum ada IP hasil yang bisa ditampilkan.';
    });
  }

  Future<void> lookup({bool own = false}) async {
    var target = ip.text.trim();
    final forceIpv4 = selectedHuntMode == 'Ubah IPv6';
    if (!own && !forceIpv4 && InternetAddress.tryParse(target) == null) {
      setState(() { ipError = 'Masukkan alamat IPv4 atau IPv6 yang valid.'; ipResult = null; });
      return;
    }

    setState(() { ipBusy = true; ipError = null; ipResult = null; huntResults = []; });
    if (!own && !forceIpv4) {
      final apiClient = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      try {
        final req = await apiClient.postUrl(Uri.parse('https://api.nusa-proxy.web.id/hunt'))
            .timeout(const Duration(seconds: 12));
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        req.headers.set(HttpHeaders.acceptHeader, 'application/json');
        req.write(jsonEncode({
          'ip': target,
          'count': huntLimit,
          'mode': selectedHuntMode,
        }));
        final response = await req.close().timeout(const Duration(seconds: 20));
        final body = await response.transform(utf8.decoder).join();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('API NUSA HTTP ${response.statusCode}: ${body.substring(0, body.length > 180 ? 180 : body.length)}');
        }
        final decoded = jsonDecode(body);
        if (decoded is! Map || decoded['results'] is! List) {
          throw const FormatException('Format hasil /hunt tidak valid.');
        }
        final found = (decoded['results'] as List)
            .whereType<Map>()
            .map((x) => Map<String, dynamic>.from(x))
            .toList();
        if (found.length != huntLimit) {
          throw Exception('Server mengembalikan ${found.length} dari ${huntLimit} IP yang diminta. Belum cukup kandidat valid.');
        }
        if (mounted) setState(() {
          huntResults = found;
          ipResult = found.first;
          ip.text = target;
          for (final item in found.reversed) {
            history.removeWhere((x) => x['ip'] == item['ip']);
            history.insert(0, Map<String, dynamic>.from(item));
          }
          if (history.length > 20) history.removeRange(20, history.length);
        });
      } catch (e) {
        if (mounted) setState(() => ipError = 'Pencarian NUSA gagal: ${e.toString().replaceFirst('Exception: ', '')}');
      } finally {
        apiClient.close(force: true);
        if (mounted) setState(() => ipBusy = false);
      }
      return;
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);

    Future<Map<String, dynamic>> request(Uri uri, String provider) async {
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      req.headers.set(HttpHeaders.userAgentHeader, 'NSA-PROXY/1.0');
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != HttpStatus.ok) {
        throw HttpException('$provider HTTP ${res.statusCode}');
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map) throw const FormatException('Format respons IP tidak valid');
      final data = Map<String, dynamic>.from(decoded);

      if (provider == 'ipwho.is') {
        if (data['success'] == false || data['ip'] == null) {
          throw Exception(data['message']?.toString() ?? 'Data IP tidak ditemukan');
        }
        final connection = data['connection'] is Map
            ? Map<String, dynamic>.from(data['connection'])
            : <String, dynamic>{};
        final location = data['timezone'] is Map
            ? Map<String, dynamic>.from(data['timezone'])
            : <String, dynamic>{};
        return {
          'ip': data['ip'],
          'city': data['city'],
          'region': data['region'],
          'country_name': data['country'],
          'postal': data['postal'],
          'org': connection['isp'] ?? connection['org'],
          'asn': connection['asn'],
          'network': connection['domain'],
          'currency': (data['currency'] is Map) ? data['currency']['code'] : null,
          'latitude': data['latitude'],
          'longitude': data['longitude'],
          'timezone': location['id'],
        };
      }

      if (data['error'] == true || data['ip'] == null) {
        throw Exception(data['reason']?.toString() ?? 'Data IP tidak ditemukan');
      }
      return {
        'ip': data['ip'],
        'city': data['city'],
        'region': data['region'],
        'country_name': data['country_name'],
        'postal': data['postal'],
        'org': data['org'],
        'asn': data['asn'],
        'network': data['network'],
        'currency': data['currency'],
        'latitude': data['latitude'],
        'longitude': data['longitude'],
        'timezone': data['timezone'],
      };
    }

    try {
      if (forceIpv4) {
        final ipv4Response = await client
            .getUrl(Uri.https('api4.ipify.org', '/', {'format': 'json'}))
            .timeout(const Duration(seconds: 12));
        ipv4Response.headers.set(HttpHeaders.acceptHeader, 'application/json');
        final ipv4Reply = await ipv4Response.close().timeout(const Duration(seconds: 15));
        final ipv4Body = await ipv4Reply.transform(utf8.decoder).join();
        if (ipv4Reply.statusCode != HttpStatus.ok) {
          throw HttpException('Layanan IPv4 HTTP ${ipv4Reply.statusCode}');
        }
        final ipv4Data = jsonDecode(ipv4Body);
        final detectedIpv4 = ipv4Data is Map ? ipv4Data['ip']?.toString() : null;
        final parsedIpv4 = detectedIpv4 == null ? null : InternetAddress.tryParse(detectedIpv4);
        if (parsedIpv4 == null || parsedIpv4.type != InternetAddressType.IPv4) {
          throw Exception('Layanan tidak mengembalikan IPv4 publik yang valid.');
        }
        target = detectedIpv4!;
      }

      final encodedTarget = Uri.encodeComponent(target);
      final endpoints = (own && !forceIpv4)
          ? <MapEntry<Uri, String>>[
              MapEntry(Uri.https('ipwho.is', '/'), 'ipwho.is'),
              MapEntry(Uri.https('ipapi.co', '/json/'), 'ipapi.co'),
            ]
          : <MapEntry<Uri, String>>[
              MapEntry(Uri.https('ipwho.is', '/$encodedTarget'), 'ipwho.is'),
              MapEntry(Uri.https('ipapi.co', '/$encodedTarget/json/'), 'ipapi.co'),
            ];

      Map<String, dynamic>? result;
      final errors = <String>[];
      for (final endpoint in endpoints) {
        try {
          result = await request(endpoint.key, endpoint.value);
          break;
        } catch (e) {
          errors.add('${endpoint.value}: ${e.toString()}');
        }
      }
      if (result == null) {
        throw Exception('Semua layanan IP gagal. Periksa koneksi internet lalu coba lagi.');
      }

      if (mounted) setState(() {
        ipResult = result;
        ip.text = result!['ip']?.toString() ?? target;
        history.removeWhere((x) => x['ip'] == result!['ip']);
        history.insert(0, Map<String, dynamic>.from(result!));
        if (history.length > 20) history.removeLast();
      });
    } catch (e) {
      if (mounted) setState(() => ipError = 'Pencarian gagal: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => ipBusy = false);
    }
  }

  Future<void> loadData() async {
    setState(() { loading = true; loadError = null; });
    try {
      final p = await supabase.from('plans').select('id,name,price,duration_minutes').order('duration_minutes');
      final s = await supabase.from('subscriptions')
          .select('id,status,started_at,expires_at,plans(name,price,duration_minutes)')
          .eq('user_id', user.id).order('started_at', ascending: false).limit(1);
      plans = List<Map<String, dynamic>>.from(p);
      subscription = s.isEmpty ? null : Map<String, dynamic>.from(s.first);
    } catch (e) { loadError = e.toString(); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> trial() async {
    if (trialBusy) return;
    setState(() => trialBusy = true);
    try {
      await supabase.functions.invoke('start-trial', body: <String, dynamic>{});
      say('Trial berhasil dimulai.');
      await loadData();
    } on FunctionException catch (e) { say('Trial gagal: ' + (e.details?.toString() ?? e.reasonPhrase ?? e.toString())); }
    catch (e) { say('Trial gagal: ' + e.toString()); }
    finally { if (mounted) setState(() => trialBusy = false); }
  }

  bool get active {
    final d = DateTime.tryParse(subscription?['expires_at']?.toString() ?? '');
    return subscription?['status'] == 'active' && d != null && d.isAfter(DateTime.now());
  }

  Future<void> makeConfig() async {
    if ([pk.text.trim(), addr.text.trim(), pub.text.trim(), endpoint.text.trim()].any((x) => x.isEmpty)) {
      say('Private Key, Address, Public Key, dan Endpoint wajib diisi.'); return;
    }
    final generated = '[Interface]\nPrivateKey = ' + pk.text.trim() +
      '\nAddress = ' + addr.text.trim() + '\nDNS = ' + dns.text.trim() +
      '\n\n[Peer]\nPublicKey = ' + pub.text.trim() +
      '\nEndpoint = ' + endpoint.text.trim() + '\nAllowedIPs = ' + allowed.text.trim() +
      '\nPersistentKeepalive = 25';
    try { WireGuardConfig.parse(generated); }
    catch (e) { say('Data konfigurasi belum valid: $e'); return; }
    config.text = generated;
    profiles.insert(0, {'name': 'Profil ' + (profiles.length + 1).toString(), 'endpoint': endpoint.text.trim(), 'config': generated});
    await saveProfiles();
    if (!mounted) return;
    setState(() => page = 3);
    say('Konfigurasi valid dan tersimpan.');
  }

  Widget card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF1B2A45))),
    child: child,
  );

  Widget title(String a, String b) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(a, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5), Text(b, style: const TextStyle(color: Colors.white54)),
    ]),
  );

  Widget info(String a, dynamic b) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 105, child: Text(a, style: const TextStyle(color: Colors.white54, fontSize: 12))),
      Expanded(child: SelectableText(b?.toString().isNotEmpty == true ? b.toString() : '-', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );

  Widget field(String label, TextEditingController c, {String? hint}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(controller: c, autocorrect: false, enableSuggestions: false, decoration: InputDecoration(labelText: label, hintText: hint)),
  );

  Widget quick(IconData icon, String name, String desc, int target) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => page = target),
      child: card(Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: blue.withValues(alpha: .15), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: cyan)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(desc, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ])),
        const Icon(Icons.chevron_right, color: Colors.white38),
      ])),
    ),
  );

  Widget home() {
    return RefreshIndicator(onRefresh: loadData, child: ListView(padding: const EdgeInsets.all(18), children: [
      Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('NSA PROXY', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1)),
          Text('PRIVATE NETWORK • SECURE ACCESS', style: TextStyle(color: cyan, fontSize: 9, letterSpacing: 1.2)),
        ])),
        const Icon(Icons.shield_outlined, color: cyan, size: 34),
      ]),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF4936B8), Color(0xFF241C65), Color(0xFF101A38)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF6657D8).withValues(alpha: .65)),
          boxShadow: [BoxShadow(color: purple.withValues(alpha: .18), blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('STATUS KONEKSI', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1))),
            Icon(Icons.circle, size: 9, color: connected ? Colors.greenAccent : Colors.orangeAccent),
            const SizedBox(width: 6),
            Text(connected ? 'ONLINE' : 'OFFLINE', style: TextStyle(color: connected ? Colors.greenAccent : Colors.orangeAccent, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 18),
          Text(connected ? 'Terlindungi' : 'Siap terhubung?', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(connected ? 'Tunnel WireGuard sedang berjalan.' : 'Pilih profil WireGuard untuk memulai.', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: busy ? null : connectToggle, icon: Icon(connected ? Icons.power_settings_new : Icons.bolt), label: Text(busy ? 'MENGHUBUNGKAN...' : connected ? 'PUTUSKAN KONEKSI' : 'HUBUNGKAN SEKARANG'),
            style: FilledButton.styleFrom(backgroundColor: purple, minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          )),
        ]),
      ),
      const SizedBox(height: 14),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('AKUN & LANGGANAN', style: TextStyle(color: cyan, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
        const SizedBox(height: 9),
        Text(user.email ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
        if (isAdmin) ...[
          const SizedBox(height: 8),
          Row(children: const [Icon(Icons.verified_user, color: cyan, size: 17), SizedBox(width: 6), Text('ADMIN • SERVER UNLIMITED', style: TextStyle(color: cyan, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .7))]),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Icon(active ? Icons.verified : Icons.info_outline, size: 18, color: active ? Colors.greenAccent : Colors.orangeAccent),
          const SizedBox(width: 7),
          Text(active ? 'PAKET AKTIF' : 'BELUM ADA PAKET AKTIF', style: const TextStyle(fontSize: 12)),
        ]),
        if (!active) SizedBox(width: double.infinity, child: OutlinedButton(onPressed: trialBusy ? null : trial, child: Text(trialBusy ? 'MEMPROSES...' : 'MULAI TRIAL 20 MENIT'))),
        if (loadError != null) Text(loadError!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 10)),
      ])),
      const SizedBox(height: 20),
      const Text('AKSES CEPAT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
      const SizedBox(height: 10),
      quick(Icons.radar, 'IP Hunt', 'Deteksi IP publik dan jaringan', 1),
      quick(Icons.vpn_lock_outlined, 'Connect VPN', 'Hubungkan profil tersimpan otomatis', 3),
    ]));
  }

  Widget ipPage() => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      title('PILIH METODE NUSA MATCH', 'Pilih satu mode untuk memeriksa IP target.'),
      const Text('8 MODE HUNTING', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      const Text('Pilih mode pemeriksaan yang sesuai kebutuhan.', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 16),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.42,
        children: [
          _huntModeCard(Icons.auto_awesome, 'NUSA Otomatis', 'Paling mirip', 'NUSA Otomatis'),
          _huntModeCard(Icons.bolt, 'NUSA Presisi', 'Paling ketat', 'NUSA Presisi'),
          _huntModeCard(Icons.my_location, 'Incar Kota', 'Satu kota', 'Incar Kota'),
          _huntModeCard(Icons.hub, 'Incar Jaringan', 'Satu ASN', 'Incar Jaringan'),
          _huntModeCard(Icons.public, 'Badai negara', 'Satu negara', 'Badai negara'),
          _huntModeCard(Icons.settings, 'Mode manual', 'Atur sendiri', 'Mode manual'),
          _huntModeCard(Icons.swap_horiz, 'Ubah IPv6', 'IPv6 to IPv4', 'Ubah IPv6'),
          _huntModeCard(Icons.dns, 'Hosting/VPN', 'IP server', 'Hosting/VPN'),
        ],
      ),
      const SizedBox(height: 18),
      card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TARGET IP', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 8),
          if (selectedHuntMode == 'Mode manual') ...[
            const Text('KRITERIA IP YANG DICARI', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
            const SizedBox(height: 8),
            field('1. Negara *', manualCountry, hint: 'Contoh: Indonesia'),
            field('2. Kota *', manualCity, hint: 'Contoh: Jakarta'),
            field('3. ISP (opsional)', manualIsp, hint: 'Contoh: Telkom Indonesia'),
            field('4. ASN (opsional)', manualAsn, hint: 'Contoh: AS7713'),
            field('5. Kode pos (opsional)', manualPostal, hint: 'Contoh: 10110'),
          ] else if (selectedHuntMode == 'Ubah IPv6') ...[
            const Text('MODE IPv4 PAKSA', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
            const SizedBox(height: 6),
            const Text('Aplikasi menghubungi layanan IPv4-only untuk mendeteksi alamat IPv4 publik yang benar-benar terlihat dari koneksi saat ini. Tidak perlu memasukkan alamat IPv6.', style: TextStyle(color: Colors.white60, fontSize: 12)),
          ] else ...[
            field('Alamat IP target', ip, hint: 'Contoh: 8.8.8.8'),
          ],
          const Text('JUMLAH HASIL', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            children: [1, 5, 10, 15].map((n) => ChoiceChip(
              label: Text('$n IP'),
              selected: huntLimit == n,
              onSelected: (_) => setState(() => huntLimit = n),
              selectedColor: blue,
              backgroundColor: const Color(0xFF101D31),
              labelStyle: TextStyle(color: huntLimit == n ? Colors.white : Colors.white70),
            )).toList(),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: ipBusy ? null : () {
                if (selectedHuntMode == 'Mode manual') {
                  submitManualCriteria();
                } else {
                  lookup();
                }
              },
              icon: const Icon(Icons.radar),
              label: Text(ipBusy ? 'MEMERIKSA...' : selectedHuntMode == 'Mode manual' ? 'CARI BERDASARKAN KRITERIA' : selectedHuntMode == 'Ubah IPv6' ? 'PAKSA DETEKSI IPv4' : 'MULAI PENCARIAN'),
              style: FilledButton.styleFrom(
                backgroundColor: purple,
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Mode dipilih: $selectedHuntMode', style: const TextStyle(color: cyan, fontSize: 11)),
          const Text(
            'Pilih jumlah kandidat 1, 5, 10, atau 15. Hasil dicocokkan berdasarkan data jaringan yang tersedia; bukan jaminan host aktif.',
            style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.4),
          ),
        ],
      )),
      if (ipError != null) Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(ipError!, style: const TextStyle(color: Colors.orangeAccent)),
      ),
      if (ipResult != null) ...[
        const SizedBox(height: 14),
        card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('HASIL PEMERIKSAAN', style: TextStyle(color: cyan, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SelectableText(ipResult!['ip']?.toString() ?? '-', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
            const Divider(color: Color(0xFF263B58), height: 22),
            info('Mode', selectedHuntMode),
            info('Lokasi', (ipResult!['city'] ?? '-').toString() + ', ' + (ipResult!['country_name'] ?? '-').toString()),
            info('Provider / ISP', ipResult!['org']),
            info('ASN', ipResult!['asn']),
            info('Network', ipResult!['network']),
            info('Jenis IP', (ipResult!['ip']?.toString().contains(':') ?? false) ? 'IPv6' : 'IPv4'),
            if (huntResults.isNotEmpty) ...[
              const Divider(color: Color(0xFF263B58), height: 22),
              Text('KANDIDAT IP (${huntResults.length})', style: const TextStyle(color: cyan, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Alamat berasal dari jaringan yang diumumkan di routing internet; bukan jaminan host aktif atau tersedia untuk koneksi VPN.', style: TextStyle(color: Colors.white54, fontSize: 10)),
              ...huntResults.asMap().entries.map((entry) {
                final item = entry.value;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(radius: 13, child: Text('${entry.key + 1}', style: const TextStyle(fontSize: 11))),
                  title: SelectableText(item['ip']?.toString() ?? '-'),
                  subtitle: Text('${item["city"] ?? "-"}, ${item["country_name"] ?? "-"} • ${item["org"] ?? "ISP tidak diketahui"}', style: const TextStyle(fontSize: 10)),
                  trailing: IconButton(
                    tooltip: 'Pakai IP ini sebagai target',
                    icon: const Icon(Icons.north_west, color: cyan, size: 18),
                    onPressed: () => setState(() => ip.text = item['ip']?.toString() ?? ''),
                  ),
                );
              }),
            ],
          ],
        )),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: busy ? null : () async {
              if (config.text.trim().isEmpty && profiles.isNotEmpty) {
                config.text = profiles.first['config'] ?? '';
              }
              await connectToggle();
            },
            icon: Icon(connected ? Icons.power_settings_new : Icons.vpn_key),
            label: Text(busy ? 'MENGHUBUNGKAN...' : connected ? 'PUTUSKAN KONEKSI' : 'HUBUNGKAN VPN'),
            style: FilledButton.styleFrom(backgroundColor: purple, minimumSize: const Size.fromHeight(50)),
          ),
        ),
      ],
      const SizedBox(height: 20),
      card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DETEKSI IP SAYA', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 7),
          const Text('Periksa alamat IP publik koneksi perangkat ini.', style: TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: ipBusy ? null : () => lookup(own: true),
              icon: const Icon(Icons.radar),
              label: const Text('HUNT IP SAYA'),
            ),
          ),
        ],
      )),
      const SizedBox(height: 18),
      const Text('RIWAYAT PENCARIAN', style: TextStyle(fontWeight: FontWeight.w900)),
      if (history.isEmpty) const Text('Belum ada riwayat.', style: TextStyle(color: Colors.white54)),
      ...history.map((x) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.language, color: cyan),
        title: Text(x['ip']?.toString() ?? '-'),
        subtitle: Text((x['city'] ?? '-').toString() + ', ' + (x['country_name'] ?? '-').toString()),
        onTap: () { ip.text = x['ip']?.toString() ?? ''; lookup(); },
      )),
    ],
  );

  Widget _huntModeCard(IconData icon, String name, String subtitle, String value) {
    final selected = selectedHuntMode == value;
    return InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: () => setState(() => selectedHuntMode = value),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF123047) : const Color(0xFF0D1B2D),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected ? cyan : const Color(0xFF1B2A45),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: cyan, size: 25),
            const SizedBox(height: 10),
            Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 11)),
            if (selected) const Align(
              alignment: Alignment.bottomRight,
              child: Icon(Icons.check_circle, color: cyan, size: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget serverPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('SERVER & LOKASI', 'Simpan endpoint server milikmu dan pilih profil yang akan digunakan.'),
    card(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.public, color: cyan, size: 34), SizedBox(height: 10),
      Text('DIREKTORI SERVER', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      SizedBox(height: 7),
      Text('Direktori server online akan dihubungkan setelah sumber API resmi tersedia. Belum ada server publik yang diverifikasi, jadi aplikasi tidak menampilkan server palsu.', style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5)),
    ])),
    const SizedBox(height: 20),
    Row(children: [
      const Expanded(child: Text('PROFIL TERSIMPAN', style: TextStyle(fontWeight: FontWeight.w900))),
      if (unlimitedServers) const Text('UNLIMITED', style: TextStyle(color: cyan, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
    ]),
    if (profiles.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('Belum ada profil. Buat melalui menu Racik.', style: TextStyle(color: Colors.white54))),
    ...profiles.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      return Padding(padding: const EdgeInsets.only(top: 9), child: card(Row(children: [
        const Icon(Icons.dns_outlined, color: cyan), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item['name'] ?? 'Profil', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(item['endpoint'] ?? '-', style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ])),
        IconButton(tooltip: 'Muat', onPressed: () => loadProfile(index), icon: const Icon(Icons.file_open_outlined, color: Colors.white70)),
        IconButton(tooltip: 'Ubah nama', onPressed: () => renameProfile(index), icon: const Icon(Icons.edit_outlined, color: cyan)),
        IconButton(tooltip: 'Hubungkan', onPressed: busy ? null : () async { config.text = item['config'] ?? ''; setState(() => page = 3); await connectToggle(); }, icon: const Icon(Icons.play_circle_outline, color: Colors.greenAccent)),
        IconButton(tooltip: 'Hapus', onPressed: () => deleteProfile(index), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
      ])));
    }),
    const SizedBox(height: 14),
    FilledButton.icon(onPressed: () => setState(() => page = 4), icon: const Icon(Icons.add), label: const Text('TAMBAH PROFIL SERVER')),
  ]);

  Widget connectPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('KONEKSI VPN', 'Profil cukup diimpor satu kali, lalu tersimpan di perangkat.'),
    OutlinedButton.icon(
      onPressed: busy ? null : importConfigFile,
      icon: const Icon(Icons.file_open_outlined),
      label: const Text('IMPOR FILE WIREGUARD (.CONF) — SEKALI SAJA'),
    ),
    if (profiles.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Text('Profil tersimpan: ${profiles.length}', style: const TextStyle(color: Colors.greenAccent, fontSize: 12)),
      ),
    card(Column(children: [
      Icon(connected ? Icons.shield : Icons.shield_outlined, size: 76, color: connected ? Colors.greenAccent : cyan),
      const SizedBox(height: 10),
      Text(connected ? 'CONNECTED' : 'DISCONNECTED', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
      Text(connected ? 'Tunnel WireGuard sedang aktif.' : 'Siap menggunakan profil tersimpan.', style: const TextStyle(color: Colors.white60, fontSize: 12)),
    ])),
    const SizedBox(height: 14),
    SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: busy ? null : connectToggle, icon: Icon(connected ? Icons.power_settings_new : Icons.vpn_key), label: Text(busy ? 'MEMPROSES...' : connected ? 'PUTUSKAN KONEKSI' : 'HUBUNGKAN VPN'), style: FilledButton.styleFrom(backgroundColor: connected ? Colors.red.shade700 : blue, minimumSize: const Size.fromHeight(52)))),
    const SizedBox(height: 10),
    const Text('Profil WireGuard tetap tersimpan di aplikasi. Pengaturan lanjutan disembunyikan dari menu utama.', style: TextStyle(color: Colors.white38, fontSize: 11)),
  ]);

  Widget toolsPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('RACIK KONFIGURASI', 'Susun profil WireGuard dari data server yang kamu miliki.'),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('INTERFACE / PERANGKAT', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
      const SizedBox(height: 13),
      field('Private Key', pk), field('Address', addr, hint: '10.0.0.2/32'), field('DNS', dns, hint: '1.1.1.1'),
      const Divider(height: 25, color: Color(0xFF263B58)),
      const Text('PEER / SERVER', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
      const SizedBox(height: 13),
      field('Public Key server', pub), field('Endpoint (host:port)', endpoint, hint: 'vpn.example.com:51820'),
      field('Allowed IPs', allowed),
      SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: makeConfig, icon: const Icon(Icons.build_circle_outlined), label: const Text('BUAT KONFIGURASI'), style: FilledButton.styleFrom(backgroundColor: blue, minimumSize: const Size.fromHeight(50)))),
    ])),
    const SizedBox(height: 10),
    const Text('Key dan endpoint harus berasal dari server WireGuard yang sah. Aplikasi tidak membuat server atau kredensial otomatis.', style: TextStyle(color: Colors.white38, fontSize: 11)),
  ]);

  Widget accountPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('AKUN SAYA', 'Pengaturan akun dan informasi langganan.'),
    card(Column(children: [
      const CircleAvatar(radius: 34, backgroundColor: Color(0xFF16365B), child: Icon(Icons.person, size: 38, color: cyan)),
      const SizedBox(height: 12),
      SelectableText(user.email ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 14),
      Row(children: [
        const Expanded(child: Text('Status langganan', style: TextStyle(color: Colors.white60))),
        Text(active ? 'AKTIF' : 'TIDAK AKTIF', style: TextStyle(color: active ? Colors.greenAccent : Colors.orangeAccent, fontWeight: FontWeight.bold)),
      ]),
      if (subscription?['expires_at'] != null) info('Berakhir', subscription!['expires_at']),
    ])),
    const SizedBox(height: 20),
    Row(children: [const Expanded(child: Text('PAKET TERSEDIA', style: TextStyle(fontWeight: FontWeight.w900))), IconButton(onPressed: loadData, icon: const Icon(Icons.refresh, color: cyan))]),
    if (loading) const Center(child: CircularProgressIndicator())
    else if (loadError != null) Text(loadError!, style: const TextStyle(color: Colors.orangeAccent))
    else if (plans.isEmpty) const Text('Belum ada paket tersedia.', style: TextStyle(color: Colors.white54))
    else ...plans.map((p) => Padding(padding: const EdgeInsets.only(bottom: 9), child: card(Row(children: [
      const Icon(Icons.workspace_premium_outlined, color: cyan), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p['name']?.toString() ?? 'Paket', style: const TextStyle(fontWeight: FontWeight.bold)),
        Text((p['duration_minutes'] ?? '-').toString() + ' menit', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ])),
      Text('Rp ' + (p['price'] ?? '-').toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
    ])))),
    ListTile(leading: const Icon(Icons.refresh, color: cyan), title: const Text('Perbarui data akun'), onTap: loadData),
    ListTile(leading: const Icon(Icons.logout, color: Colors.redAccent), title: const Text('Keluar dari akun'), onTap: () => supabase.auth.signOut()),
  ]);

  @override
  Widget build(BuildContext context) {
    final pages = [home(), ipPage(), serverPage(), connectPage(), toolsPage(), accountPage()];
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          reverseDuration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            final slide = Tween<Offset>(
              begin: Offset(pageForward ? .10 : -.10, .015),
              end: Offset.zero,
            ).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: slide,
                child: ScaleTransition(
                  scale: Tween<double>(begin: .985, end: 1).animate(animation),
                  child: child,
                ),
              ),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(page),
            child: pages[page],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: NavigationBar(
        selectedIndex: page == 0 ? 0 : page == 1 ? 1 : page == 3 ? 2 : 3,
        onDestinationSelected: (i) {
          final target = [0, 1, 3, 5][i];
          setState(() {
            pageForward = target >= page;
            page = target;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.radar), label: 'IP Hunt'),
          NavigationDestination(icon: Icon(Icons.vpn_lock_outlined), selectedIcon: Icon(Icons.vpn_lock), label: 'Connect'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
        ],
          ),
        ),
      ),
    );
  }
}
, caseSensitive: false), ''),
        'endpoint': file.name,
        'config': value,
      });
      await saveProfiles();
      if (mounted) setState(() {});
      say('Profil WireGuard berhasil diimpor dan disimpan di perangkat. Tidak perlu impor ulang.');
    } catch (e) {
      say('Gagal mengimpor profil WireGuard: $e');
    }
  }

  Future<void> copyActiveConfig() async {
    if (config.text.trim().isEmpty) { say('Belum ada konfigurasi untuk disalin.'); return; }
    await Clipboard.setData(ClipboardData(text: config.text.trim()));
    say('Konfigurasi disalin.');
  }

  void validateActiveConfig() {
    if (config.text.trim().isEmpty) { say('Masukkan konfigurasi terlebih dahulu.'); return; }
    try {
      WireGuardConfig.parse(config.text.trim());
      say('Format konfigurasi valid. Pastikan endpoint server aktif.');
    } catch (e) { say('Konfigurasi belum valid: $e'); }
  }

  Future<void> refreshTunnel() async {
    try {
      final s = await tunnel.state();
      if (mounted) setState(() => connected = s == WireGuardState.up);
    } catch (_) { if (mounted) setState(() => connected = false); }
  }

  Future<void> connectToggle() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (connected) {
        await tunnel.stop();
        if (mounted) setState(() => connected = false);
        say('Koneksi VPN diputus.');
      } else {
        if (config.text.trim().isEmpty) {
          await loadProfiles();
          if (profiles.isNotEmpty) config.text = profiles.first['config'] ?? '';
        }
        if (config.text.trim().isEmpty) { say('Belum ada profil WireGuard tersimpan. Profil perlu disiapkan satu kali.'); return; }
        final c = WireGuardConfig.parse(config.text.trim());
        if (!await tunnel.prepare()) { say('Izin VPN Android belum diberikan.'); return; }
        await tunnel.start(c);
        final s = await tunnel.state();
        if (mounted) setState(() => connected = s == WireGuardState.up);
        say(connected ? 'NSA PROXY terhubung.' : 'Koneksi belum berhasil.');
      }
    } on WireGuardException catch (e) { say('WireGuard ' + e.code + ': ' + e.message); }
    catch (e) { say('Koneksi gagal: ' + e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> connectToCandidate(String candidateIp) async {
    if (busy) return;

    var raw = config.text.trim();
    if (raw.isEmpty && profiles.isNotEmpty) {
      raw = (profiles.first['config'] ?? '').trim();
    }
    if (raw.isEmpty) {
      say('Belum ada profil WireGuard. Siapkan profil valid satu kali terlebih dahulu.');
      return;
    }

    final lines = raw.split('\n');
    final endpointIndex = lines.indexWhere(
      (line) => line.trimLeft().startsWith('Endpoint'),
    );
    if (endpointIndex < 0 || !lines[endpointIndex].contains('=')) {
      say('Endpoint WireGuard tidak ditemukan di profil.');
      return;
    }

    final oldEndpoint = lines[endpointIndex].split('=').last.trim();
    final colon = oldEndpoint.lastIndexOf(':');
    if (colon < 0 || colon == oldEndpoint.length - 1) {
      say('Format endpoint WireGuard tidak valid.');
      return;
    }
    final port = oldEndpoint.substring(colon + 1);
    final host = candidateIp.contains(':') ? '[$candidateIp]' : candidateIp;
    lines[endpointIndex] = 'Endpoint = $host:$port';
    final candidateConfig = lines.join('\n');

    setState(() => busy = true);
    try {
      final parsed = WireGuardConfig.parse(candidateConfig);
      if (connected) {
        await tunnel.stop();
        if (mounted) setState(() => connected = false);
      }
      if (!await tunnel.prepare()) {
        say('Izin VPN Android belum diberikan.');
        return;
      }
      await tunnel.start(parsed);
      final state = await tunnel.state();
      if (mounted) {
        setState(() {
          connected = state == WireGuardState.up;
          if (connected) config.text = candidateConfig;
        });
      }
      say(connected
          ? 'Percobaan koneksi ke $candidateIp berhasil dimulai.'
          : 'Koneksi ke $candidateIp belum berhasil.');
    } on WireGuardException catch (e) {
      say('WireGuard \${e.code}: \${e.message}');
    } catch (e) {
      say('Gagal mencoba $candidateIp: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void submitManualCriteria() {
    final country = manualCountry.text.trim();
    final city = manualCity.text.trim();
    if (country.isEmpty || city.isEmpty) {
      setState(() {
        ipResult = null;
        ipError = 'Negara dan kota wajib diisi untuk Mode Manual.';
      });
      return;
    }
    setState(() {
      ipResult = null;
      ipError = 'Kriteria manual tersimpan di formulir: $city, $country. Mesin pencarian berdasarkan negara/kota/ISP/ASN/kode pos belum tersedia di API, jadi belum ada IP hasil yang bisa ditampilkan.';
    });
  }

  Future<void> lookup({bool own = false}) async {
    var target = ip.text.trim();
    final forceIpv4 = selectedHuntMode == 'Ubah IPv6';
    if (!own && !forceIpv4 && InternetAddress.tryParse(target) == null) {
      setState(() { ipError = 'Masukkan alamat IPv4 atau IPv6 yang valid.'; ipResult = null; });
      return;
    }

    setState(() { ipBusy = true; ipError = null; ipResult = null; huntResults = []; });
    if (!own && !forceIpv4) {
      final apiClient = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      try {
        final req = await apiClient.postUrl(Uri.parse('https://api.nusa-proxy.web.id/hunt'))
            .timeout(const Duration(seconds: 12));
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        req.headers.set(HttpHeaders.acceptHeader, 'application/json');
        req.write(jsonEncode({
          'ip': target,
          'count': huntLimit,
          'mode': selectedHuntMode,
        }));
        final response = await req.close().timeout(const Duration(seconds: 20));
        final body = await response.transform(utf8.decoder).join();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('API NUSA HTTP ${response.statusCode}: ${body.substring(0, body.length > 180 ? 180 : body.length)}');
        }
        final decoded = jsonDecode(body);
        if (decoded is! Map || decoded['results'] is! List) {
          throw const FormatException('Format hasil /hunt tidak valid.');
        }
        final found = (decoded['results'] as List)
            .whereType<Map>()
            .map((x) => Map<String, dynamic>.from(x))
            .toList();
        if (found.length != huntLimit) {
          throw Exception('Server mengembalikan ${found.length} dari ${huntLimit} IP yang diminta. Belum cukup kandidat valid.');
        }
        if (mounted) setState(() {
          huntResults = found;
          ipResult = found.first;
          ip.text = target;
          for (final item in found.reversed) {
            history.removeWhere((x) => x['ip'] == item['ip']);
            history.insert(0, Map<String, dynamic>.from(item));
          }
          if (history.length > 20) history.removeRange(20, history.length);
        });
      } catch (e) {
        if (mounted) setState(() => ipError = 'Pencarian NUSA gagal: ${e.toString().replaceFirst('Exception: ', '')}');
      } finally {
        apiClient.close(force: true);
        if (mounted) setState(() => ipBusy = false);
      }
      return;
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);

    Future<Map<String, dynamic>> request(Uri uri, String provider) async {
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      req.headers.set(HttpHeaders.userAgentHeader, 'NSA-PROXY/1.0');
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != HttpStatus.ok) {
        throw HttpException('$provider HTTP ${res.statusCode}');
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map) throw const FormatException('Format respons IP tidak valid');
      final data = Map<String, dynamic>.from(decoded);

      if (provider == 'ipwho.is') {
        if (data['success'] == false || data['ip'] == null) {
          throw Exception(data['message']?.toString() ?? 'Data IP tidak ditemukan');
        }
        final connection = data['connection'] is Map
            ? Map<String, dynamic>.from(data['connection'])
            : <String, dynamic>{};
        final location = data['timezone'] is Map
            ? Map<String, dynamic>.from(data['timezone'])
            : <String, dynamic>{};
        return {
          'ip': data['ip'],
          'city': data['city'],
          'region': data['region'],
          'country_name': data['country'],
          'postal': data['postal'],
          'org': connection['isp'] ?? connection['org'],
          'asn': connection['asn'],
          'network': connection['domain'],
          'currency': (data['currency'] is Map) ? data['currency']['code'] : null,
          'latitude': data['latitude'],
          'longitude': data['longitude'],
          'timezone': location['id'],
        };
      }

      if (data['error'] == true || data['ip'] == null) {
        throw Exception(data['reason']?.toString() ?? 'Data IP tidak ditemukan');
      }
      return {
        'ip': data['ip'],
        'city': data['city'],
        'region': data['region'],
        'country_name': data['country_name'],
        'postal': data['postal'],
        'org': data['org'],
        'asn': data['asn'],
        'network': data['network'],
        'currency': data['currency'],
        'latitude': data['latitude'],
        'longitude': data['longitude'],
        'timezone': data['timezone'],
      };
    }

    try {
      if (forceIpv4) {
        final ipv4Response = await client
            .getUrl(Uri.https('api4.ipify.org', '/', {'format': 'json'}))
            .timeout(const Duration(seconds: 12));
        ipv4Response.headers.set(HttpHeaders.acceptHeader, 'application/json');
        final ipv4Reply = await ipv4Response.close().timeout(const Duration(seconds: 15));
        final ipv4Body = await ipv4Reply.transform(utf8.decoder).join();
        if (ipv4Reply.statusCode != HttpStatus.ok) {
          throw HttpException('Layanan IPv4 HTTP ${ipv4Reply.statusCode}');
        }
        final ipv4Data = jsonDecode(ipv4Body);
        final detectedIpv4 = ipv4Data is Map ? ipv4Data['ip']?.toString() : null;
        final parsedIpv4 = detectedIpv4 == null ? null : InternetAddress.tryParse(detectedIpv4);
        if (parsedIpv4 == null || parsedIpv4.type != InternetAddressType.IPv4) {
          throw Exception('Layanan tidak mengembalikan IPv4 publik yang valid.');
        }
        target = detectedIpv4!;
      }

      final encodedTarget = Uri.encodeComponent(target);
      final endpoints = (own && !forceIpv4)
          ? <MapEntry<Uri, String>>[
              MapEntry(Uri.https('ipwho.is', '/'), 'ipwho.is'),
              MapEntry(Uri.https('ipapi.co', '/json/'), 'ipapi.co'),
            ]
          : <MapEntry<Uri, String>>[
              MapEntry(Uri.https('ipwho.is', '/$encodedTarget'), 'ipwho.is'),
              MapEntry(Uri.https('ipapi.co', '/$encodedTarget/json/'), 'ipapi.co'),
            ];

      Map<String, dynamic>? result;
      final errors = <String>[];
      for (final endpoint in endpoints) {
        try {
          result = await request(endpoint.key, endpoint.value);
          break;
        } catch (e) {
          errors.add('${endpoint.value}: ${e.toString()}');
        }
      }
      if (result == null) {
        throw Exception('Semua layanan IP gagal. Periksa koneksi internet lalu coba lagi.');
      }

      if (mounted) setState(() {
        ipResult = result;
        ip.text = result!['ip']?.toString() ?? target;
        history.removeWhere((x) => x['ip'] == result!['ip']);
        history.insert(0, Map<String, dynamic>.from(result!));
        if (history.length > 20) history.removeLast();
      });
    } catch (e) {
      if (mounted) setState(() => ipError = 'Pencarian gagal: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => ipBusy = false);
    }
  }

  Future<void> loadData() async {
    setState(() { loading = true; loadError = null; });
    try {
      final p = await supabase.from('plans').select('id,name,price,duration_minutes').order('duration_minutes');
      final s = await supabase.from('subscriptions')
          .select('id,status,started_at,expires_at,plans(name,price,duration_minutes)')
          .eq('user_id', user.id).order('started_at', ascending: false).limit(1);
      plans = List<Map<String, dynamic>>.from(p);
      subscription = s.isEmpty ? null : Map<String, dynamic>.from(s.first);
    } catch (e) { loadError = e.toString(); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> trial() async {
    if (trialBusy) return;
    setState(() => trialBusy = true);
    try {
      await supabase.functions.invoke('start-trial', body: <String, dynamic>{});
      say('Trial berhasil dimulai.');
      await loadData();
    } on FunctionException catch (e) { say('Trial gagal: ' + (e.details?.toString() ?? e.reasonPhrase ?? e.toString())); }
    catch (e) { say('Trial gagal: ' + e.toString()); }
    finally { if (mounted) setState(() => trialBusy = false); }
  }

  bool get active {
    final d = DateTime.tryParse(subscription?['expires_at']?.toString() ?? '');
    return subscription?['status'] == 'active' && d != null && d.isAfter(DateTime.now());
  }

  Future<void> makeConfig() async {
    if ([pk.text.trim(), addr.text.trim(), pub.text.trim(), endpoint.text.trim()].any((x) => x.isEmpty)) {
      say('Private Key, Address, Public Key, dan Endpoint wajib diisi.'); return;
    }
    final generated = '[Interface]\nPrivateKey = ' + pk.text.trim() +
      '\nAddress = ' + addr.text.trim() + '\nDNS = ' + dns.text.trim() +
      '\n\n[Peer]\nPublicKey = ' + pub.text.trim() +
      '\nEndpoint = ' + endpoint.text.trim() + '\nAllowedIPs = ' + allowed.text.trim() +
      '\nPersistentKeepalive = 25';
    try { WireGuardConfig.parse(generated); }
    catch (e) { say('Data konfigurasi belum valid: $e'); return; }
    config.text = generated;
    profiles.insert(0, {'name': 'Profil ' + (profiles.length + 1).toString(), 'endpoint': endpoint.text.trim(), 'config': generated});
    await saveProfiles();
    if (!mounted) return;
    setState(() => page = 3);
    say('Konfigurasi valid dan tersimpan.');
  }

  Widget card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF1B2A45))),
    child: child,
  );

  Widget title(String a, String b) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(a, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5), Text(b, style: const TextStyle(color: Colors.white54)),
    ]),
  );

  Widget info(String a, dynamic b) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 105, child: Text(a, style: const TextStyle(color: Colors.white54, fontSize: 12))),
      Expanded(child: SelectableText(b?.toString().isNotEmpty == true ? b.toString() : '-', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );

  Widget field(String label, TextEditingController c, {String? hint}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(controller: c, autocorrect: false, enableSuggestions: false, decoration: InputDecoration(labelText: label, hintText: hint)),
  );

  Widget quick(IconData icon, String name, String desc, int target) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => page = target),
      child: card(Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: blue.withValues(alpha: .15), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: cyan)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(desc, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ])),
        const Icon(Icons.chevron_right, color: Colors.white38),
      ])),
    ),
  );

  Widget home() {
    return RefreshIndicator(onRefresh: loadData, child: ListView(padding: const EdgeInsets.all(18), children: [
      Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('NSA PROXY', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1)),
          Text('PRIVATE NETWORK • SECURE ACCESS', style: TextStyle(color: cyan, fontSize: 9, letterSpacing: 1.2)),
        ])),
        const Icon(Icons.shield_outlined, color: cyan, size: 34),
      ]),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF4936B8), Color(0xFF241C65), Color(0xFF101A38)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF6657D8).withValues(alpha: .65)),
          boxShadow: [BoxShadow(color: purple.withValues(alpha: .18), blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('STATUS KONEKSI', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1))),
            Icon(Icons.circle, size: 9, color: connected ? Colors.greenAccent : Colors.orangeAccent),
            const SizedBox(width: 6),
            Text(connected ? 'ONLINE' : 'OFFLINE', style: TextStyle(color: connected ? Colors.greenAccent : Colors.orangeAccent, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 18),
          Text(connected ? 'Terlindungi' : 'Siap terhubung?', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(connected ? 'Tunnel WireGuard sedang berjalan.' : 'Pilih profil WireGuard untuk memulai.', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: busy ? null : connectToggle, icon: Icon(connected ? Icons.power_settings_new : Icons.bolt), label: Text(busy ? 'MENGHUBUNGKAN...' : connected ? 'PUTUSKAN KONEKSI' : 'HUBUNGKAN SEKARANG'),
            style: FilledButton.styleFrom(backgroundColor: purple, minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          )),
        ]),
      ),
      const SizedBox(height: 14),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('AKUN & LANGGANAN', style: TextStyle(color: cyan, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
        const SizedBox(height: 9),
        Text(user.email ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
        if (isAdmin) ...[
          const SizedBox(height: 8),
          Row(children: const [Icon(Icons.verified_user, color: cyan, size: 17), SizedBox(width: 6), Text('ADMIN • SERVER UNLIMITED', style: TextStyle(color: cyan, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .7))]),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Icon(active ? Icons.verified : Icons.info_outline, size: 18, color: active ? Colors.greenAccent : Colors.orangeAccent),
          const SizedBox(width: 7),
          Text(active ? 'PAKET AKTIF' : 'BELUM ADA PAKET AKTIF', style: const TextStyle(fontSize: 12)),
        ]),
        if (!active) SizedBox(width: double.infinity, child: OutlinedButton(onPressed: trialBusy ? null : trial, child: Text(trialBusy ? 'MEMPROSES...' : 'MULAI TRIAL 20 MENIT'))),
        if (loadError != null) Text(loadError!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 10)),
      ])),
      const SizedBox(height: 20),
      const Text('AKSES CEPAT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
      const SizedBox(height: 10),
      quick(Icons.radar, 'IP Hunt', 'Deteksi IP publik dan jaringan', 1),
      quick(Icons.vpn_lock_outlined, 'Connect VPN', 'Hubungkan profil tersimpan otomatis', 3),
    ]));
  }

  Widget ipPage() => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      title('PILIH METODE NUSA MATCH', 'Pilih satu mode untuk memeriksa IP target.'),
      const Text('8 MODE HUNTING', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      const Text('Pilih mode pemeriksaan yang sesuai kebutuhan.', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 16),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.42,
        children: [
          _huntModeCard(Icons.auto_awesome, 'NUSA Otomatis', 'Paling mirip', 'NUSA Otomatis'),
          _huntModeCard(Icons.bolt, 'NUSA Presisi', 'Paling ketat', 'NUSA Presisi'),
          _huntModeCard(Icons.my_location, 'Incar Kota', 'Satu kota', 'Incar Kota'),
          _huntModeCard(Icons.hub, 'Incar Jaringan', 'Satu ASN', 'Incar Jaringan'),
          _huntModeCard(Icons.public, 'Badai negara', 'Satu negara', 'Badai negara'),
          _huntModeCard(Icons.settings, 'Mode manual', 'Atur sendiri', 'Mode manual'),
          _huntModeCard(Icons.swap_horiz, 'Ubah IPv6', 'IPv6 to IPv4', 'Ubah IPv6'),
          _huntModeCard(Icons.dns, 'Hosting/VPN', 'IP server', 'Hosting/VPN'),
        ],
      ),
      const SizedBox(height: 18),
      card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TARGET IP', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 8),
          if (selectedHuntMode == 'Mode manual') ...[
            const Text('KRITERIA IP YANG DICARI', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
            const SizedBox(height: 8),
            field('1. Negara *', manualCountry, hint: 'Contoh: Indonesia'),
            field('2. Kota *', manualCity, hint: 'Contoh: Jakarta'),
            field('3. ISP (opsional)', manualIsp, hint: 'Contoh: Telkom Indonesia'),
            field('4. ASN (opsional)', manualAsn, hint: 'Contoh: AS7713'),
            field('5. Kode pos (opsional)', manualPostal, hint: 'Contoh: 10110'),
          ] else if (selectedHuntMode == 'Ubah IPv6') ...[
            const Text('MODE IPv4 PAKSA', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
            const SizedBox(height: 6),
            const Text('Aplikasi menghubungi layanan IPv4-only untuk mendeteksi alamat IPv4 publik yang benar-benar terlihat dari koneksi saat ini. Tidak perlu memasukkan alamat IPv6.', style: TextStyle(color: Colors.white60, fontSize: 12)),
          ] else ...[
            field('Alamat IP target', ip, hint: 'Contoh: 8.8.8.8'),
          ],
          const Text('JUMLAH HASIL', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            children: [1, 5, 10, 15].map((n) => ChoiceChip(
              label: Text('$n IP'),
              selected: huntLimit == n,
              onSelected: (_) => setState(() => huntLimit = n),
              selectedColor: blue,
              backgroundColor: const Color(0xFF101D31),
              labelStyle: TextStyle(color: huntLimit == n ? Colors.white : Colors.white70),
            )).toList(),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: ipBusy ? null : () {
                if (selectedHuntMode == 'Mode manual') {
                  submitManualCriteria();
                } else {
                  lookup();
                }
              },
              icon: const Icon(Icons.radar),
              label: Text(ipBusy ? 'MEMERIKSA...' : selectedHuntMode == 'Mode manual' ? 'CARI BERDASARKAN KRITERIA' : selectedHuntMode == 'Ubah IPv6' ? 'PAKSA DETEKSI IPv4' : 'MULAI PENCARIAN'),
              style: FilledButton.styleFrom(
                backgroundColor: purple,
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Mode dipilih: $selectedHuntMode', style: const TextStyle(color: cyan, fontSize: 11)),
          const Text(
            'Pilih jumlah kandidat 1, 5, 10, atau 15. Hasil dicocokkan berdasarkan data jaringan yang tersedia; bukan jaminan host aktif.',
            style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.4),
          ),
        ],
      )),
      if (ipError != null) Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(ipError!, style: const TextStyle(color: Colors.orangeAccent)),
      ),
      if (ipResult != null) ...[
        const SizedBox(height: 14),
        card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('HASIL PEMERIKSAAN', style: TextStyle(color: cyan, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SelectableText(ipResult!['ip']?.toString() ?? '-', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
            const Divider(color: Color(0xFF263B58), height: 22),
            info('Mode', selectedHuntMode),
            info('Lokasi', (ipResult!['city'] ?? '-').toString() + ', ' + (ipResult!['country_name'] ?? '-').toString()),
            info('Provider / ISP', ipResult!['org']),
            info('ASN', ipResult!['asn']),
            info('Network', ipResult!['network']),
            info('Jenis IP', (ipResult!['ip']?.toString().contains(':') ?? false) ? 'IPv6' : 'IPv4'),
            if (huntResults.isNotEmpty) ...[
              const Divider(color: Color(0xFF263B58), height: 22),
              Text('KANDIDAT IP (${huntResults.length})', style: const TextStyle(color: cyan, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Alamat berasal dari jaringan yang diumumkan di routing internet; bukan jaminan host aktif atau tersedia untuk koneksi VPN.', style: TextStyle(color: Colors.white54, fontSize: 10)),
              ...huntResults.asMap().entries.map((entry) {
                final item = entry.value;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(radius: 13, child: Text('${entry.key + 1}', style: const TextStyle(fontSize: 11))),
                  title: SelectableText(item['ip']?.toString() ?? '-'),
                  subtitle: Text('${item["city"] ?? "-"}, ${item["country_name"] ?? "-"} • ${item["org"] ?? "ISP tidak diketahui"}', style: const TextStyle(fontSize: 10)),
                  trailing: IconButton(
                    tooltip: 'Pakai IP ini sebagai target',
                    icon: const Icon(Icons.north_west, color: cyan, size: 18),
                    onPressed: () => setState(() => ip.text = item['ip']?.toString() ?? ''),
                  ),
                );
              }),
            ],
          ],
        )),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: busy ? null : () async {
              if (config.text.trim().isEmpty && profiles.isNotEmpty) {
                config.text = profiles.first['config'] ?? '';
              }
              await connectToggle();
            },
            icon: Icon(connected ? Icons.power_settings_new : Icons.vpn_key),
            label: Text(busy ? 'MENGHUBUNGKAN...' : connected ? 'PUTUSKAN KONEKSI' : 'HUBUNGKAN VPN'),
            style: FilledButton.styleFrom(backgroundColor: purple, minimumSize: const Size.fromHeight(50)),
          ),
        ),
      ],
      const SizedBox(height: 20),
      card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DETEKSI IP SAYA', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 7),
          const Text('Periksa alamat IP publik koneksi perangkat ini.', style: TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: ipBusy ? null : () => lookup(own: true),
              icon: const Icon(Icons.radar),
              label: const Text('HUNT IP SAYA'),
            ),
          ),
        ],
      )),
      const SizedBox(height: 18),
      const Text('RIWAYAT PENCARIAN', style: TextStyle(fontWeight: FontWeight.w900)),
      if (history.isEmpty) const Text('Belum ada riwayat.', style: TextStyle(color: Colors.white54)),
      ...history.map((x) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.language, color: cyan),
        title: Text(x['ip']?.toString() ?? '-'),
        subtitle: Text((x['city'] ?? '-').toString() + ', ' + (x['country_name'] ?? '-').toString()),
        onTap: () { ip.text = x['ip']?.toString() ?? ''; lookup(); },
      )),
    ],
  );

  Widget _huntModeCard(IconData icon, String name, String subtitle, String value) {
    final selected = selectedHuntMode == value;
    return InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: () => setState(() => selectedHuntMode = value),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF123047) : const Color(0xFF0D1B2D),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected ? cyan : const Color(0xFF1B2A45),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: cyan, size: 25),
            const SizedBox(height: 10),
            Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 11)),
            if (selected) const Align(
              alignment: Alignment.bottomRight,
              child: Icon(Icons.check_circle, color: cyan, size: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget serverPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('SERVER & LOKASI', 'Simpan endpoint server milikmu dan pilih profil yang akan digunakan.'),
    card(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.public, color: cyan, size: 34), SizedBox(height: 10),
      Text('DIREKTORI SERVER', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      SizedBox(height: 7),
      Text('Direktori server online akan dihubungkan setelah sumber API resmi tersedia. Belum ada server publik yang diverifikasi, jadi aplikasi tidak menampilkan server palsu.', style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5)),
    ])),
    const SizedBox(height: 20),
    Row(children: [
      const Expanded(child: Text('PROFIL TERSIMPAN', style: TextStyle(fontWeight: FontWeight.w900))),
      if (unlimitedServers) const Text('UNLIMITED', style: TextStyle(color: cyan, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
    ]),
    if (profiles.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('Belum ada profil. Buat melalui menu Racik.', style: TextStyle(color: Colors.white54))),
    ...profiles.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      return Padding(padding: const EdgeInsets.only(top: 9), child: card(Row(children: [
        const Icon(Icons.dns_outlined, color: cyan), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item['name'] ?? 'Profil', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(item['endpoint'] ?? '-', style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ])),
        IconButton(tooltip: 'Muat', onPressed: () => loadProfile(index), icon: const Icon(Icons.file_open_outlined, color: Colors.white70)),
        IconButton(tooltip: 'Ubah nama', onPressed: () => renameProfile(index), icon: const Icon(Icons.edit_outlined, color: cyan)),
        IconButton(tooltip: 'Hubungkan', onPressed: busy ? null : () async { config.text = item['config'] ?? ''; setState(() => page = 3); await connectToggle(); }, icon: const Icon(Icons.play_circle_outline, color: Colors.greenAccent)),
        IconButton(tooltip: 'Hapus', onPressed: () => deleteProfile(index), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
      ])));
    }),
    const SizedBox(height: 14),
    FilledButton.icon(onPressed: () => setState(() => page = 4), icon: const Icon(Icons.add), label: const Text('TAMBAH PROFIL SERVER')),
  ]);

  Widget connectPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('KONEKSI VPN', 'Hubungkan VPN menggunakan profil yang sudah tersimpan.'),
    card(Column(children: [
      Icon(connected ? Icons.shield : Icons.shield_outlined, size: 76, color: connected ? Colors.greenAccent : cyan),
      const SizedBox(height: 10),
      Text(connected ? 'CONNECTED' : 'DISCONNECTED', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
      Text(connected ? 'Tunnel WireGuard sedang aktif.' : 'Siap menggunakan profil tersimpan.', style: const TextStyle(color: Colors.white60, fontSize: 12)),
    ])),
    const SizedBox(height: 14),
    SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: busy ? null : connectToggle, icon: Icon(connected ? Icons.power_settings_new : Icons.vpn_key), label: Text(busy ? 'MEMPROSES...' : connected ? 'PUTUSKAN KONEKSI' : 'HUBUNGKAN VPN'), style: FilledButton.styleFrom(backgroundColor: connected ? Colors.red.shade700 : blue, minimumSize: const Size.fromHeight(52)))),
    const SizedBox(height: 10),
    const Text('Profil WireGuard tetap tersimpan di aplikasi. Pengaturan lanjutan disembunyikan dari menu utama.', style: TextStyle(color: Colors.white38, fontSize: 11)),
  ]);

  Widget toolsPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('RACIK KONFIGURASI', 'Susun profil WireGuard dari data server yang kamu miliki.'),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('INTERFACE / PERANGKAT', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
      const SizedBox(height: 13),
      field('Private Key', pk), field('Address', addr, hint: '10.0.0.2/32'), field('DNS', dns, hint: '1.1.1.1'),
      const Divider(height: 25, color: Color(0xFF263B58)),
      const Text('PEER / SERVER', style: TextStyle(color: cyan, fontWeight: FontWeight.bold, fontSize: 11)),
      const SizedBox(height: 13),
      field('Public Key server', pub), field('Endpoint (host:port)', endpoint, hint: 'vpn.example.com:51820'),
      field('Allowed IPs', allowed),
      SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: makeConfig, icon: const Icon(Icons.build_circle_outlined), label: const Text('BUAT KONFIGURASI'), style: FilledButton.styleFrom(backgroundColor: blue, minimumSize: const Size.fromHeight(50)))),
    ])),
    const SizedBox(height: 10),
    const Text('Key dan endpoint harus berasal dari server WireGuard yang sah. Aplikasi tidak membuat server atau kredensial otomatis.', style: TextStyle(color: Colors.white38, fontSize: 11)),
  ]);

  Widget accountPage() => ListView(padding: const EdgeInsets.all(18), children: [
    title('AKUN SAYA', 'Pengaturan akun dan informasi langganan.'),
    card(Column(children: [
      const CircleAvatar(radius: 34, backgroundColor: Color(0xFF16365B), child: Icon(Icons.person, size: 38, color: cyan)),
      const SizedBox(height: 12),
      SelectableText(user.email ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 14),
      Row(children: [
        const Expanded(child: Text('Status langganan', style: TextStyle(color: Colors.white60))),
        Text(active ? 'AKTIF' : 'TIDAK AKTIF', style: TextStyle(color: active ? Colors.greenAccent : Colors.orangeAccent, fontWeight: FontWeight.bold)),
      ]),
      if (subscription?['expires_at'] != null) info('Berakhir', subscription!['expires_at']),
    ])),
    const SizedBox(height: 20),
    Row(children: [const Expanded(child: Text('PAKET TERSEDIA', style: TextStyle(fontWeight: FontWeight.w900))), IconButton(onPressed: loadData, icon: const Icon(Icons.refresh, color: cyan))]),
    if (loading) const Center(child: CircularProgressIndicator())
    else if (loadError != null) Text(loadError!, style: const TextStyle(color: Colors.orangeAccent))
    else if (plans.isEmpty) const Text('Belum ada paket tersedia.', style: TextStyle(color: Colors.white54))
    else ...plans.map((p) => Padding(padding: const EdgeInsets.only(bottom: 9), child: card(Row(children: [
      const Icon(Icons.workspace_premium_outlined, color: cyan), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p['name']?.toString() ?? 'Paket', style: const TextStyle(fontWeight: FontWeight.bold)),
        Text((p['duration_minutes'] ?? '-').toString() + ' menit', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ])),
      Text('Rp ' + (p['price'] ?? '-').toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
    ])))),
    ListTile(leading: const Icon(Icons.refresh, color: cyan), title: const Text('Perbarui data akun'), onTap: loadData),
    ListTile(leading: const Icon(Icons.logout, color: Colors.redAccent), title: const Text('Keluar dari akun'), onTap: () => supabase.auth.signOut()),
  ]);

  @override
  Widget build(BuildContext context) {
    final pages = [home(), ipPage(), serverPage(), connectPage(), toolsPage(), accountPage()];
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          reverseDuration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            final slide = Tween<Offset>(
              begin: Offset(pageForward ? .10 : -.10, .015),
              end: Offset.zero,
            ).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: slide,
                child: ScaleTransition(
                  scale: Tween<double>(begin: .985, end: 1).animate(animation),
                  child: child,
                ),
              ),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(page),
            child: pages[page],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: NavigationBar(
        selectedIndex: page == 0 ? 0 : page == 1 ? 1 : page == 3 ? 2 : 3,
        onDestinationSelected: (i) {
          final target = [0, 1, 3, 5][i];
          setState(() {
            pageForward = target >= page;
            page = target;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.radar), label: 'IP Hunt'),
          NavigationDestination(icon: Icon(Icons.vpn_lock_outlined), selectedIcon: Icon(Icons.vpn_lock), label: 'Connect'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
        ],
          ),
        ),
      ),
    );
  }
}
