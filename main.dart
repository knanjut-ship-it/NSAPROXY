import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://jfeuqafkplaupfblvybn.supabase.co';
const supabaseAnonKey = 'sb_publishable_IAGb-4w89Tldj8jopn0OFQ_e0YYdZpj';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  runApp(const NsaProxyApp());
}

final supabase = Supabase.instance.client;

const bg = Color(0xFF050914);
const panel = Color(0xFF101A2B);
const blue = Color(0xFF168BFF);
const cyan = Color(0xFF00D5FF);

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
        final session = supabase.auth.currentSession;
        if (session == null) return const AuthPage();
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
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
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
          message('Pendaftaran berhasil. Periksa email untuk konfirmasi akun.');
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
                        onPressed: () => setState(() => obscure = !obscure),
                        icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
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
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            isRegister ? 'DAFTAR SEKARANG' : 'MASUK',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => isRegister = !isRegister),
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
          child: const Icon(Icons.shield_moon_outlined, size: 48, color: cyan),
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
  int tab = 0;
  String protocol = 'SSH';
  final TextEditingController ipController = TextEditingController();
  bool ipBusy = false;
  Map<String, dynamic>? ipResult;
  String? ipError;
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
  }

  @override
  void dispose() {
    ipController.dispose();
    super.dispose();
  }

  Future<void> searchIp() async {
    final address = ipController.text.trim();
    if (address.isEmpty) {
      message('Masukkan alamat IP terlebih dahulu.');
      return;
    }
    final parsed = InternetAddress.tryParse(address);
    if (parsed == null) {
      setState(() {
        ipResult = null;
        ipError = 'Format IP tidak valid. Masukkan IPv4 atau IPv6.';
      });
      return;
    }

    setState(() {
      ipBusy = true;
      ipError = null;
      ipResult = null;
    });

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.https('ipapi.co', '/${parsed.address}/json/');
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 15));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.userAgentHeader, 'NSA-PROXY-Android');
      final response = await request.close().timeout(const Duration(seconds: 20));
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode != HttpStatus.ok) {
        throw Exception('Layanan IP Lookup merespons HTTP ${response.statusCode}. Coba lagi nanti.');
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Respons dari layanan IP Lookup tidak dikenali.');
      }
      if (decoded['error'] == true) {
        throw Exception('${decoded['reason'] ?? decoded['message'] ?? 'IP tidak dapat dicari.'}');
      }

      if (!mounted) return;
      setState(() => ipResult = decoded);
    } on SocketException {
      if (mounted) setState(() => ipError = 'Tidak dapat terhubung. Periksa internet atau DNS, lalu coba lagi.');
    } on FormatException {
      if (mounted) setState(() => ipError = 'Respons layanan tidak valid. Coba lagi nanti.');
    } catch (e) {
      if (mounted) setState(() => ipError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      client.close(force: true);
      if (mounted) setState(() => ipBusy = false);
    }
  }

  Future<void> loadData() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final planRows = await supabase
          .from('plans')
          .select('id,name,price,duration_minutes')
          .order('duration_minutes');
      final subRows = await supabase
          .from('subscriptions')
          .select('id,status,started_at,expires_at,plans(name,price,duration_minutes)')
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
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> startTrial() async {
    setState(() => trialBusy = true);
    try {
      await supabase.functions.invoke('start-trial', body: <String, dynamic>{});
      message('Trial berhasil dimulai!');
      await loadData();
    } on FunctionException catch (e) {
      message('Trial gagal: ${e.details ?? e.reasonPhrase ?? e.toString()}');
    } catch (e) {
      message('Trial gagal: $e');
    } finally {
      if (mounted) setState(() => trialBusy = false);
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  String formatPrice(dynamic value) {
    final number = int.tryParse(value.toString()) ?? 0;
    if (number == 0) return 'GRATIS';
    return 'Rp${number.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    )}';
  }

  String subscriptionStatus() {
    if (subscription == null) return 'BELUM BERLANGGANAN';
    final status = (subscription!['status'] ?? '').toString().toUpperCase();
    final expiry = DateTime.tryParse('${subscription!['expires_at'] ?? ''}');
    if (status == 'ACTIVE' && expiry != null && expiry.isAfter(DateTime.now())) {
      return 'AKTIF';
    }
    return status.isEmpty ? 'TIDAK AKTIF' : status;
  }

  Widget ipLookupCard() {
    const fields = <List<String>>[
      ['city', 'Kota'],
      ['region', 'Provinsi / Region'],
      ['country_name', 'Negara'],
      ['country_code', 'Kode negara'],
      ['postal', 'Kode pos'],
      ['continent_code', 'Benua'],
      ['asn', 'ASN'],
      ['org', 'Provider / Organisasi'],
      ['timezone', 'Zona waktu'],
      ['utc_offset', 'UTC Offset'],
      ['latitude', 'Latitude'],
      ['longitude', 'Longitude'],
      ['country_calling_code', 'Kode telepon'],
      ['currency', 'Mata uang'],
      ['currency_name', 'Nama mata uang'],
      ['languages', 'Bahasa'],
    ];

    String valueOf(String key) {
      final value = ipResult?[key];
      if (value == null || value.toString().trim().isEmpty) return '-';
      return value.toString();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF263B58)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('IP ADDRESS LOOKUP'),
          const SizedBox(height: 8),
          const Text(
            'Cari informasi lokasi dan jaringan dari alamat IPv4 atau IPv6.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: ipController,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              hintText: 'Contoh: 49.125.47.56',
              prefixIcon: Icon(Icons.travel_explore),
            ),
            onSubmitted: (_) => ipBusy ? null : searchIp(),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: ipBusy ? null : searchIp,
            icon: ipBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search),
            label: Text(ipBusy ? 'MENCARI IP...' : 'CARI IP'),
            style: FilledButton.styleFrom(
              backgroundColor: blue,
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          if (ipError != null) ...[
            const SizedBox(height: 12),
            Text(
              ipError!,
              style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
            ),
          ],
          if (ipResult != null) ...[
            const SizedBox(height: 18),
            const Divider(color: Color(0xFF263B58)),
            const Text(
              'HASIL PENCARIAN',
              style: TextStyle(color: cyan, fontWeight: FontWeight.w900, letterSpacing: 1),
            ),
            const SizedBox(height: 8),
            SelectableText(
              valueOf('ip'),
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: cyan),
            ),
            const SizedBox(height: 10),
            ...fields.map((field) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 125,
                    child: Text(field[1], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText(
                      valueOf(field[0]),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 8),
            const Text(
              'Catatan: lokasi IP merupakan perkiraan dan tidak menunjukkan alamat rumah secara tepat.',
              style: TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget homeContent() {
    final plan = subscription?['plans'];
    final expiry = DateTime.tryParse('${subscription?['expires_at'] ?? ''}');
    return RefreshIndicator(
      onRefresh: loadData,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Dashboard',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                onPressed: loadData,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
            ],
          ),
          Text(
            user.email ?? 'Pengguna NSA PROXY',
            style: const TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0753A5), Color(0xFF071B3A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: cyan.withValues(alpha: .35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('STATUS LANGGANAN', style: TextStyle(letterSpacing: 1.3)),
                const SizedBox(height: 8),
                Text(
                  loading ? 'MEMUAT...' : subscriptionStatus(),
                  style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  plan is Map
                      ? '${plan['name'] ?? 'Paket'} • ${expiry == null ? '-' : expiry.toLocal().toString().substring(0, 16)}'
                      : 'Pilih paket atau mulai trial gratis.',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: trialBusy ? null : startTrial,
                    icon: trialBusy
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.bolt),
                    label: const Text('MULAI TRIAL GRATIS 20 MENIT'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: cyan),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('PILIH PROTOKOL'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['SSH', 'SSL', 'V2Ray', 'WireGuard'].map((item) {
              final selected = protocol == item;
              return ChoiceChip(
                label: Text(item),
                selected: selected,
                onSelected: (_) => setState(() => protocol = item),
                selectedColor: blue,
                backgroundColor: panel,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          ipLookupCard(),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF263B58)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: cyan),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mode koneksi belum tersedia. Server VPN dan konfigurasi protokol perlu dipasang terlebih dahulu.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('PAKET LANGGANAN'),
          const SizedBox(height: 10),
          if (loading)
            const Center(child: CircularProgressIndicator())
          else if (plans.isEmpty)
            const Text('Paket belum dapat dimuat.')
          else
            ...plans.map((p) => PlanTile(
                  name: '${p['name'] ?? 'Paket'}',
                  price: formatPrice(p['price'] ?? 0),
                  duration: '${p['duration_minutes'] ?? '-'} menit',
                )),
          if (loadError != null) ...[
            const SizedBox(height: 10),
            Text(
              'Gagal memuat data: $loadError',
              style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'Pembelian paket dan pembayaran online akan diaktifkan setelah integrasi payment gateway.',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget accountContent() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Akun Saya',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF263B58)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 27,
                backgroundColor: Color(0xFF0753A5),
                child: Icon(Icons.person, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('EMAIL AKUN', style: TextStyle(color: Colors.white54, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(user.email ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ListTile(
          tileColor: panel,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: const Icon(Icons.verified_user_outlined, color: cyan),
          title: const Text('Status akun'),
          subtitle: const Text('Terhubung dengan Supabase Auth'),
        ),
        const SizedBox(height: 12),
        ListTile(
          tileColor: panel,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: const Icon(Icons.logout, color: Colors.redAccent),
          title: const Text('Keluar akun'),
          onTap: logout,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text(
          'NSA PROXY',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: SafeArea(
        child: tab == 0 ? homeContent() : accountContent(),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: panel,
        indicatorColor: blue.withValues(alpha: .3),
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Beranda',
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

class SectionTitle extends StatelessWidget {
  final String title;
  const SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: cyan,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
      ),
    );
  }
}

class PlanTile extends StatelessWidget {
  final String name;
  final String price;
  final String duration;

  const PlanTile({
    super.key,
    required this.name,
    required this.price,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF263B58)),
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium_outlined, color: cyan, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(duration, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          Text(
            price,
            style: const TextStyle(
              color: cyan,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
