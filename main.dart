import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_wireguard_tunnel/flutter_wireguard_tunnel.dart';

const supabaseUrl = 'https://jfeuqafkplaupfblvybn.supabase.co';
const supabaseAnonKey =
    'sb_publishable_IAGb-4w89Tldj8jopn0OFQ_e0YYdZpj';

final supabase = Supabase.instance.client;

const bg = Color(0xFF050914);
const panel = Color(0xFF101A2B);
const blue = Color(0xFF168BFF);
const cyan = Color(0xFF00D5FF);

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

  final wireguardConfig = TextEditingController();
  final ipController = TextEditingController();

  bool ipBusy = false;
  Map<String, dynamic>? ipResult;
  String? ipError;

  int tab = 0;

  bool tunnelBusy = false;
  bool tunnelOn = false;

  bool loading = true;
  bool trialBusy = false;
  bool isAdmin = false;

  Map<String, dynamic>? subscription;
  List<Map<String, dynamic>> plans = [];
  String? loadError;

  User get user => supabase.auth.currentUser!;

  @override
  void initState() {
    super.initState();
    loadData();
    refreshTunnelState();
  }

  @override
  void dispose() {
    wireguardConfig.dispose();
    ipController.dispose();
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

  Future<void> refreshTunnelState() async {
    try {
      final state = await tunnel.state();
      if (mounted) {
        setState(() => tunnelOn = state == WireGuardState.up);
      }
    } catch (_) {
      if (mounted) setState(() => tunnelOn = false);
    }
  }

  Future<void> toggleTunnel() async {
    if (tunnelBusy) return;

    setState(() => tunnelBusy = true);

    try {
      if (tunnelOn) {
        await tunnel.stop();
        if (mounted) setState(() => tunnelOn = false);
        message('VPN berhasil diputus.');
      } else {
        final raw = wireguardConfig.text.trim();

        if (raw.isEmpty) {
          message('Masukkan konfigurasi WireGuard (.conf) terlebih dahulu.');
          return;
        }

        final config = WireGuardConfig.parse(raw);
        final permitted = await tunnel.prepare();

        if (!permitted) {
          message('Izin VPN Android belum diberikan.');
          return;
        }

        await tunnel.start(config);
        final state = await tunnel.state();

        if (mounted) {
          setState(() => tunnelOn = state == WireGuardState.up);
        }

        message(
          tunnelOn
              ? 'VPN NSA PROXY tersambung!'
              : 'VPN belum berhasil tersambung.',
        );
      }
    } on WireGuardException catch (e) {
      message('WireGuard ${e.code}: ${e.message}');
    } catch (e) {
      message('Koneksi gagal: $e');
    } finally {
      if (mounted) setState(() => tunnelBusy = false);
    }
  }

  Future<void> lookupIp() async {
    final ip = ipController.text.trim();

    if (InternetAddress.tryParse(ip) == null) {
      setState(() {
        ipError = 'Masukkan alamat IPv4 atau IPv6 yang valid.';
        ipResult = null;
      });
      return;
    }

    setState(() {
      ipBusy = true;
      ipError = null;
      ipResult = null;
    });

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.getUrl(
        Uri.https('ipapi.co', '/$ip/json/'),
      );

      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json',
      );

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Respons server tidak dikenali.');
      }

      if (response.statusCode != 200 || decoded['error'] == true) {
        throw Exception(
          decoded['reason'] ??
              decoded['message'] ??
              'API gagal (${response.statusCode}).',
        );
      }

      if (mounted) setState(() => ipResult = decoded);
    } catch (e) {
      if (mounted) setState(() => ipError = 'Pencarian gagal: $e');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => ipBusy = false);
    }
  }

  Widget ipInfoRow(String label, dynamic value) {
    final text = value == null || value.toString().trim().isEmpty
        ? '-'
        : value.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white54),
            ),
          ),
          Expanded(
            child: SelectableText(
              text,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget ipLookupContent() {
    final data = ipResult;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'IP LOOKUP',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        const Text(
          'Cari informasi alamat IP seperti lokasi, provider, dan ASN.',
          style: TextStyle(color: Colors.white60),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: ipController,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: 'Masukkan alamat IP',
            hintText: 'Contoh: 49.125.47.56',
            prefixIcon: Icon(Icons.travel_explore),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: ipBusy ? null : lookupIp,
          icon: ipBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.search),
          label: Text(ipBusy ? 'MENCARI...' : 'CARI INFORMASI IP'),
          style: FilledButton.styleFrom(
            backgroundColor: blue,
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        if (ipError != null) ...[
          const SizedBox(height: 14),
          Text(
            ipError!,
            style: const TextStyle(color: Colors.orangeAccent),
          ),
        ],
        if (data != null) ...[
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cyan.withValues(alpha: .5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HASIL PENCARIAN',
                  style: TextStyle(
                    color: cyan,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                ipInfoRow('IP Address', data['ip']),
                const Divider(color: Color(0xFF263B58)),
                ipInfoRow('Versi IP', data['version']),
                ipInfoRow('Kota', data['city']),
                ipInfoRow('Provinsi', data['region']),
                ipInfoRow('Kode wilayah', data['region_code']),
                ipInfoRow('Negara', data['country_name']),
                ipInfoRow('Kode negara', data['country_code']),
                ipInfoRow('Benua', data['continent_code']),
                ipInfoRow('Kode pos', data['postal']),
                ipInfoRow('Latitude', data['latitude']),
                ipInfoRow('Longitude', data['longitude']),
                ipInfoRow('Timezone', data['timezone']),
                ipInfoRow('UTC Offset', data['utc_offset']),
                ipInfoRow('Provider / ISP', data['org']),
                ipInfoRow('ASN', data['asn']),
                ipInfoRow('Network', data['network']),
                ipInfoRow('Mata uang', data['currency_name']),
                ipInfoRow('Kode mata uang', data['currency']),
                ipInfoRow('Bahasa', data['languages']),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text(
          'Data lokasi IP hanya perkiraan dan dapat berbeda dari lokasi perangkat sebenarnya. Layanan ipapi.co memiliki batas penggunaan.',
          style: TextStyle(color: Colors.white38, fontSize: 11),
        ),
      ],
    );
  }

  Future<void> loadData() async {
    if (mounted) {
      setState(() {
        loading = true;
        loadError = null;
      });
    }

    try {
      final planRows = await supabase
          .from('plans')
          .select('id,name,price,duration_minutes')
          .order('duration_minutes');

      final subRows = await supabase
          .from('subscriptions')
          .select(
    height: 92,
          width: 92,
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: blue.withValues(alpha: .7),
            ),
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

  final wireguardConfig = TextEditingController();
  final ipController = TextEditingController();

  bool ipBusy = false;
  Map<String, dynamic>? ipResult;
  String? ipError;

  int tab = 0;

  bool tunnelBusy = false;
  bool tunnelOn = false;

  bool loading = true;
  bool trialBusy = false;

  Map<String, dynamic>? subscription;
  List<Map<String, dynamic>> plans = [];
  String? loadError;

  User get user => supabase.auth.currentUser!;

  @override
  void initState() {
    super.initState();
    loadData();
    refreshTunnelState();
  }

  @override
  void dispose() {
    wireguardConfig.dispose();
    ipController.dispose();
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

  Future<void> refreshTunnelState() async {
    try {
      final state = await tunnel.state();

      if (mounted) {
        setState(() {
          tunnelOn = state == WireGuardState.up;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => tunnelOn = false);
      }
    }
  }

  Future<void> toggleTunnel() async {
    if (tunnelBusy) return;

    setState(() => tunnelBusy = true);

    try {
      if (tunnelOn) {
        await tunnel.stop();

        if (mounted) {
          setState(() => tunnelOn = false);
        }

        message('VPN berhasil diputus.');
      } else {
        final raw = wireguardConfig.text.trim();

        if (raw.isEmpty) {
          message(
            'Masukkan konfigurasi WireGuard (.conf) terlebih dahulu.',
          );
          return;
        }

        final config = WireGuardConfig.parse(raw);
        final permitted = await tunnel.prepare();

        if (!permitted) {
          message('Izin VPN Android belum diberikan.');
          return;
        }

        await tunnel.start(config);

        final state = await tunnel.state();

        if (mounted) {
          setState(() {
            tunnelOn = state == WireGuardState.up;
          });
        }

        message(
          tunnelOn
              ? 'VPN NSA PROXY tersambung!'
              : 'VPN belum berhasil tersambung.',
        );
      }
    } on WireGuardException catch (e) {
      message('WireGuard ${e.code}: ${e.message}');
    } catch (e) {
      message('Koneksi gagal: $e');
    } finally {
      if (mounted) {
        setState(() => tunnelBusy = false);
      }
    }
  }

  Future<void> lookupIp() async {
    final ip = ipController.text.trim();

    if (InternetAddress.tryParse(ip) == null) {
      setState(() {
        ipError = 'Masukkan alamat IPv4 atau IPv6 yang valid.';
        ipResult = null;
      });
      return;
    }

    setState(() {
      ipBusy = true;
      ipError = null;
      ipResult = null;
    });

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.getUrl(
        Uri.https('ipapi.co', '/$ip/json/'),
      );

      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json',
      );

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Respons server tidak dikenali.',
        );
      }

      if (response.statusCode != 200 || decoded['error'] == true) {
        throw Exception(
          decoded['reason'] ??
              decoded['message'] ??
              'API gagal (${response.statusCode}).',
        );
      }

      if (mounted) {
        setState(() => ipResult = decoded);
      }
    } catch (e) {
      if (mounted) {
        setState(() => ipError = 'Pencarian gagal: $e');
      }
    } finally {
      client.close(force: true);

      if (mounted) {
        setState(() => ipBusy = false);
      }
    }
  }

  Widget ipInfoRow(String label, dynamic value) {
    final text = value == null || value.toString().trim().isEmpty
        ? '-'
        : value.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white54),
            ),
          ),
          Expanded(
            child: SelectableText(
              text,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget ipLookupContent() {
    final data = ipResult;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'IP LOOKUP',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Cari informasi alamat IP seperti lokasi, provider, dan ASN.',
          style: TextStyle(color: Colors.white60),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: ipController,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: 'Masukkan alamat IP',
            hintText: 'Contoh: 49.125.47.56',
            prefixIcon: Icon(Icons.travel_explore),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: ipBusy ? null : lookupIp,
          icon: ipBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.search),
          label: Text(
            ipBusy ? 'MENCARI...' : 'CARI INFORMASI IP',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: blue,
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        if (ipError != null) ...[
          const SizedBox(height: 14),
          Text(
            ipError!,
            style: const TextStyle(color: Colors.orangeAccent),
          ),
        ],
        if (data != null) ...[
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cyan.withValues(alpha: .5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HASIL PENCARIAN',
                  style: TextStyle(
                    color: cyan,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                ipInfoRow('IP Address', data['ip']),
                const Divider(color: Color(0xFF263B58)),
                ipInfoRow('Versi IP', data['version']),
                ipInfoRow('Kota', data['city']),
                ipInfoRow('Provinsi', data['region']),
                ipInfoRow('Kode wilayah', data['region_code']),
                ipInfoRow('Negara', data['country_name']),
                ipInfoRow('Kode negara', data['country_code']),
                ipInfoRow('Benua', data['continent_code']),
                ipInfoRow('Kode pos', data['postal']),
                ipInfoRow('Latitude', data['latitude']),
                ipInfoRow('Longitude', data['longitude']),
                ipInfoRow('Timezone', data['timezone']),
                ipInfoRow('UTC Offset', data['utc_offset']),
                ipInfoRow('Provider / ISP', data['org']),
                ipInfoRow('ASN', data['asn']),
                ipInfoRow('Network', data['network']),
                ipInfoRow('Mata uang', data['currency_name']),
                ipInfoRow('Kode mata uang', data['currency']),
                ipInfoRow('Bahasa', data['languages']),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text(
          'Data lokasi IP hanya perkiraan dan dapat berbeda dari lokasi perangkat sebenarnya. Layanan ipapi.co memiliki batas penggunaan.',
          style: TextStyle(
            color: Colors.white38,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Future<void> loadData() async {
    if (mounted) {
      setState(() {
        loading = true;
        loadError = null;
      });
    }

    try {
      final planRows = await supabase
          .from('plans')
          .select('id,name,price,duration_minutes')
          .order('duration_minutes');

      final subRows = await supabase
          .from('subscriptions')
          .select(
            'id,status,started_at,expires_at,plans(name,price,duration_minutes)',
          )
          .eq('user_id', user.id)
          .order('started_at', ascending: false)
          .limit(1);

      plans = List<Map<String, dynamic>>.from(planRows);

      subscription = subRows.isEmpty
          ? null
          : Map<String, dynamic>.from(subRows.first);
    } catch (e) {
      loadError = e.toString();
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> startTrial() async {
    if (trialBusy) return;

    setState(() => trialBusy = true);

    try {
      await supabase.functions.invoke(
        'start-trial',
        body: <String, dynamic>{},
      );

      message('Trial berhasil dimulai!');
      await loadData();
    } on FunctionException catch (e) {
      message(
        'Trial gagal: ${e.details ?? e.reasonPhrase ?? e.toString()}',
      );
    } catch (e) {
      message('Trial gagal: $e');
    } finally {
      if (mounted) {
        setState(() => trialBusy = false);
      }
    }
  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  Widget dashboardContent() {
    final sub = subscription;
    final status = sub?['status']?.toString() ?? 'Tidak aktif';

    final expires = DateTime.tryParse(
      sub?['expires_at']?.toString() ?? '',
    );

    final active = status == 'active' &&
        expires != null &&
        expires.isAfter(DateTime.now());

    return RefreshIndicator(
      onRefresh: loadData,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'NSA PROXY',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text('Halo, ${user.email ?? 'Pengguna'}'),
          const SizedBox(height: 20),
          Card(
            color: panel,
            child: ListTile(
              title: const Text('STATUS LANGGANAN'),
              subtitle: Text(
                active ? 'AKTIF' : 'TIDAK AKTIF',
              ),
              trailing: Icon(
                active ? Icons.check_circle : Icons.cancel,
                color: active
                    ? Colors.greenAccent
                    : Colors.orangeAccent,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (loading)
            const Center(child: CircularProgressIndicator())
          else if (loadError != null)
            Text('Gagal memuat data: $loadError')
          else ...[
            if (!active)
              FilledButton.icon(
                onPressed: trialBusy ? null : startTrial,
                icon: const Icon(Icons.play_arrow),
                label: const Text('MULAI TRIAL 20 MENIT'),
              ),
            const SizedBox(height: 20),
            const Text(
              'PILIH PAKET',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            ...plans.map(
              (plan) => Card(
                color: panel,
                child: ListTile(
                  title: Text(
                    plan['name']?.toString() ?? 'Paket',
                  ),
                  subtitle: Text(
                    'Durasi ${plan['duration_minutes']} menit',
                  ),
                  trailing: Text('Rp ${plan['price']}'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget connectContent() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'VPN CONNECTION',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 18),
        Icon(
          tunnelOn ? Icons.shield : Icons.shield_outlined,
          size: 70,
          color: tunnelOn ? Colors.greenAccent : cyan,
        ),
        Center(
          child: Text(
            tunnelOn ? 'CONNECTED' : 'DISCONNECTED',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: wireguardConfig,
          minLines: 8,
          maxLines: 14,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: 'WireGuard Configuration',
            hintText:
                '[Interface]\nPrivateKey = ...\nAddress = ...\n\n[Peer]\nPublicKey = ...\nEndpoint = ...',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: tunnelBusy ? null : toggleTunnel,
          icon: Icon(
            tunnelOn
                ? Icons.power_settings_new
                : Icons.vpn_key,
          ),
          label: Text(
            tunnelBusy
                ? 'MEMPROSES...'
                : tunnelOn
                    ? 'DISCONNECT VPN'
                    : 'CONNECT VPN',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: tunnelOn ? Colors.red : blue,
            minimumSize: const Size.fromHeight(54),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Koneksi membutuhkan konfigurasi WireGuard yang valid dan server VPN aktif.',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget accountContent() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'AKUN SAYA',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 20),
        const Icon(
          Icons.account_circle,
          size: 76,
          color: cyan,
        ),
        const SizedBox(height: 12),
        Center(
          child: SelectableText(user.email ?? '-'),
        ),
        const SizedBox(height: 24),
        ListTile(
          leading: const Icon(Icons.refresh, color: cyan),
          title: const Text('Perbarui data'),
          onTap: loadData,
        ),
        ListTile(
          leading: const Icon(
            Icons.logout,
            color: Colors.redAccent,
          ),
          title: const Text('Keluar dari akun'),
          onTap: signOut,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboardContent(),
      ipLookupContent(),
      connectContent(),
      accountContent(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: tab,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) {
          setState(() => tab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.travel_explore),
            label: 'IP Lookup',
          ),
          NavigationDestination(
            icon: Icon(Icons.vpn_lock_outlined),
            selectedIcon: Icon(Icons.vpn_lock),
            label: 'Connect',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
