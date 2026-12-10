import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'api.dart';

const kPrimary = Color(0xFF1565C0);
const kBg = Color(0xFFF5F7FA);
const kText = Color(0xFF1F2937);
const kSub = Color(0xFF4B5563);
const kBorder = Color(0xFFD1D5DB);
const kGreen = Color(0xFF15803D);
const kRed = Color(0xFFB91C1C);

const sub = TextStyle(color: kSub, fontSize: 13);

String rp(int v) =>
    'Rp ${v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.')}';

String fmtKg(double k) => k.toStringAsFixed(2).replaceAll('.', ',');

String fmtTgl(DateTime d) {
  final l = d.toLocal();
  String t(int n) => n.toString().padLeft(2, '0');
  return '${t(l.day)}/${t(l.month)}/${l.year} ${t(l.hour)}:${t(l.minute)}';
}

Color statusColor(String s) {
  switch (s) {
    case 'Menunggu':
      return const Color(0xFFB45309);
    case 'Dijemput':
      return const Color(0xFF1D4ED8);
    case 'Diproses':
      return const Color(0xFF7C3AED);
    case 'Diantar':
      return const Color(0xFF0E7490);
    case 'Selesai':
    case 'Valid':
    case 'Tersedia':
      return kGreen;
    case 'Bertugas':
      return const Color(0xFF1D4ED8);
    case 'Tidak Valid':
      return kRed;
    default:
      return kSub;
  }
}

void snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

/// Menjalankan aksi ke API; error ditampilkan sebagai snackbar.
Future<bool> guard(BuildContext context, Future<void> Function() fn) async {
  try {
    await fn();
    return true;
  } on ApiException catch (e) {
    if (!context.mounted) return false;
    if (e.status == 401) {
      await Api.i.clear();
      if (!context.mounted) return false;
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
    } else {
      snack(context, e.message);
    }
    return false;
  }
}

Future<void> doLogout(BuildContext context) async {
  await Api.i.logout();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
      context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
}

Widget homeFor(String? role) {
  switch (role) {
    case 'kurir':
      return const KurirTugasListPage();
    case 'admin':
      return const AdminPesananListPage();
    default:
      return const BerandaPage();
  }
}

void main() => runApp(const CleanGoApp());

class CleanGoApp extends StatelessWidget {
  const CleanGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CleanGo Laundry',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: kPrimary,
        scaffoldBackgroundColor: kBg,
        textTheme: GoogleFonts.interTextTheme()
            .apply(bodyColor: kText, displayColor: kText),
      ),
      home: const BootPage(),
    );
  }
}

// ---------------------------------------------------------------- komponen

class AppScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final Widget? bottom;
  final int? navIndex;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
    this.navIndex,
    this.actions,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    Widget scroll = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: body,
    );
    if (onRefresh != null) {
      scroll = RefreshIndicator(onRefresh: onRefresh!, child: scroll);
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        centerTitle: false,
        title: Text(title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        actions: actions,
      ),
      body: Column(
        children: [
          Expanded(child: scroll),
          if (bottom != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: bottom,
            ),
        ],
      ),
      bottomNavigationBar: navIndex == null ? null : AppNav(current: navIndex!),
    );
  }
}

class AppNav extends StatelessWidget {
  final int current;
  const AppNav({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, 'Beranda'),
      (Icons.receipt_long_outlined, 'Pesanan'),
      (Icons.person_outline, 'Profil'),
    ];
    const pages = <Widget>[BerandaPage(), PesananListPage(), ProfilPage()];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder)),
      ),
      padding: const EdgeInsets.only(top: 10, bottom: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < items.length; i++)
            InkWell(
              onTap: () {
                if (i == current) return;
                Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => pages[i]));
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(items[i].$1, color: i == current ? kPrimary : kSub),
                  const SizedBox(height: 4),
                  Text(items[i].$2,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: i == current ? kPrimary : kSub,
                      )),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color color;
  final bool outlined;
  const AppButton(this.text,
      {super.key, this.onPressed, this.color = kPrimary, this.outlined = false});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: outlined
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                backgroundColor: Colors.white,
                side: BorderSide(color: color, width: 2),
                shape: shape,
              ),
              child: Text(text, style: label),
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: color,
                elevation: 0,
                shape: shape,
              ),
              child: Text(text, style: label),
            ),
    );
  }
}

class AppField extends StatelessWidget {
  final String label;
  final String hint;
  final int maxLines;
  final bool obscure;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  const AppField(
    this.label,
    this.hint, {
    super.key,
    this.maxLines = 1,
    this.obscure = false,
    this.controller,
    this.onChanged,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFF6B7280)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          maxLines: maxLines,
          onChanged: onChanged,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF6B7280)),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
                borderSide: const BorderSide(color: kPrimary, width: 2)),
          ),
        ),
      ],
    );
  }
}

class InfoCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const InfoCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: child,
    );
  }
}

class StatusChip extends StatelessWidget {
  final String text;
  final Color color;
  const StatusChip(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
      child: Text(text,
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

const gap12 = SizedBox(height: 12);

/// Halaman yang memuat data dari API (tarik ke bawah untuk memuat ulang).
class PageParts {
  final Widget body;
  final Widget? bottom;
  const PageParts(this.body, {this.bottom});
}

class LoaderPage<T> extends StatefulWidget {
  final String title;
  final Future<T> Function() load;
  final PageParts Function(BuildContext, T, Future<void> Function()) builder;
  final int? navIndex;
  final List<Widget>? actions;
  const LoaderPage({
    super.key,
    required this.title,
    required this.load,
    required this.builder,
    this.navIndex,
    this.actions,
  });

  @override
  State<LoaderPage<T>> createState() => _LoaderPageState<T>();
}

class _LoaderPageState<T> extends State<LoaderPage<T>> {
  T? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final d = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) {
        await Api.i.clear();
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(context,
            MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
        return;
      }
      if (_data != null) snack(context, e.message);
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    PageParts? parts;
    Widget body;
    if (_data != null) {
      parts = widget.builder(context, _data as T, _reload);
      body = parts.body;
    } else if (_loading) {
      body = const Padding(
        padding: EdgeInsets.only(top: 120),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      body = Column(
        children: [
          const SizedBox(height: 80),
          Text(_error ?? 'Gagal memuat data', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          AppButton('Coba Lagi', onPressed: () {
            setState(() => _loading = true);
            _reload();
          }),
        ],
      );
    }
    return AppScaffold(
      title: widget.title,
      body: body,
      bottom: parts?.bottom,
      navIndex: widget.navIndex,
      actions: widget.actions,
      onRefresh: _reload,
    );
  }
}

// -------------------------------------------------------------------- Boot

class BootPage extends StatefulWidget {
  const BootPage({super.key});

  @override
  State<BootPage> createState() => _BootPageState();
}

class _BootPageState extends State<BootPage> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    await Api.i.load();
    Widget next = const LoginPage();
    if (Api.i.token != null) {
      try {
        await Api.i.sync();
        next = homeFor(Api.i.role);
      } on ApiException catch (e) {
        if (e.status == 401) {
          await Api.i.clear();
        } else {
          next = homeFor(Api.i.role);
        }
      }
    }
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

// ------------------------------------------------------------------- Login

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String _role = 'pelanggan';
  final _id = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _id.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_id.text.trim().isEmpty || _pass.text.isEmpty) {
      snack(context, 'Isi data login terlebih dahulu');
      return;
    }
    setState(() => _busy = true);
    final ok = await guard(context, () => Api.i.login(_role, _id.text.trim(), _pass.text));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => homeFor(Api.i.role)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = {'pelanggan': 'Email', 'kurir': 'No. HP', 'admin': 'Username'}[_role]!;
    final hint = {
      'pelanggan': 'nama@email.com',
      'kurir': '08xxxxxxxxxx',
      'admin': 'username admin'
    }[_role]!;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 56),
              Container(
                width: 88,
                height: 88,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kBorder),
                ),
                child: Image.asset('assets/logo.png'),
              ),
              const SizedBox(height: 12),
              const Text('CleanGo',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Laundry antar-jemput, mudah dipantau', style: sub),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: kPrimary,
                    selectedForegroundColor: Colors.white,
                  ),
                  segments: const [
                    ButtonSegment(value: 'pelanggan', label: Text('Pelanggan')),
                    ButtonSegment(value: 'kurir', label: Text('Kurir')),
                    ButtonSegment(value: 'admin', label: Text('Admin')),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() {
                    _role = s.first;
                    _id.clear();
                  }),
                ),
              ),
              gap12,
              AppField(label, hint,
                  controller: _id,
                  keyboardType: _role == 'pelanggan'
                      ? TextInputType.emailAddress
                      : (_role == 'kurir' ? TextInputType.phone : TextInputType.text)),
              gap12,
              AppField('Kata sandi', 'Masukkan kata sandi',
                  obscure: true, controller: _pass),
              gap12,
              AppButton(_busy ? 'Memproses...' : 'Masuk',
                  onPressed: _busy ? null : _masuk),
              if (_role == 'pelanggan') ...[
                gap12,
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const RegisterPage())),
                    child: Text.rich(TextSpan(style: sub, children: const [
                      TextSpan(text: 'Belum punya akun? '),
                      TextSpan(
                          text: 'Daftar',
                          style: TextStyle(
                              color: kPrimary, fontWeight: FontWeight.w600)),
                    ])),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _alamat = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp, _alamat, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _daftar() async {
    if ([_nama, _email, _hp, _alamat].any((c) => c.text.trim().isEmpty) ||
        _pass.text.isEmpty) {
      snack(context, 'Semua kolom wajib diisi');
      return;
    }
    setState(() => _busy = true);
    final ok = await guard(
        context,
        () => Api.i.register(_nama.text.trim(), _email.text.trim(),
            _hp.text.trim(), _alamat.text.trim(), _pass.text));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      snack(context, 'Registrasi berhasil, silakan masuk');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Daftar Akun',
      bottom: AppButton(_busy ? 'Memproses...' : 'Daftar',
          onPressed: _busy ? null : _daftar),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppField('Nama lengkap', 'Nama Anda', controller: _nama),
          gap12,
          AppField('Email', 'nama@email.com',
              controller: _email, keyboardType: TextInputType.emailAddress),
          gap12,
          AppField('No. HP', '08xxxxxxxxxx',
              controller: _hp, keyboardType: TextInputType.phone),
          gap12,
          AppField('Alamat', 'Jalan, nomor, patokan',
              maxLines: 3, controller: _alamat),
          gap12,
          AppField('Kata sandi', 'Minimal 6 karakter',
              obscure: true, controller: _pass),
        ],
      ),
    );
  }
}

// ================================================================ PELANGGAN

class _PesananCard extends StatelessWidget {
  final Pesanan p;
  final String layanan;
  final VoidCallback onTap;
  final List<Widget> extra;
  const _PesananCard(this.p, this.layanan, this.onTap, {this.extra = const []});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('#${p.id} · $layanan',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(fmtTgl(p.tanggal), style: sub),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, children: [
                StatusChip(p.status, statusColor(p.status)),
                ...extra,
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Beranda',
      navIndex: 0,
      load: Api.i.sync,
      builder: (context, d, reload) {
        final aktif = d.pesanan.where((p) => p.status != 'Selesai').toList();
        return PageParts(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (aktif.isNotEmpty) ...[
              const Text('Pesanan aktif',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              gap12,
              for (final p in aktif)
                _PesananCard(
                  p,
                  d.layananById(p.idLayanan)?.nama ?? 'Layanan',
                  () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => LacakStatusPage(id: p.id)));
                    reload();
                  },
                ),
              const SizedBox(height: 4),
            ],
            const Text('Pilih Layanan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            gap12,
            for (final s in d.layanan) ...[
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => OrderJemputPage(
                              layanan: s,
                              alamatAwal: (d.me['alamat'] ?? '') as String)));
                  reload();
                },
                child: InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.nama,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text('${rp(s.harga)} / kg',
                          style: const TextStyle(
                              color: kPrimary, fontWeight: FontWeight.w700)),
                      if (s.estimasi.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('Estimasi ${s.estimasi}', style: sub),
                      ],
                    ],
                  ),
                ),
              ),
              gap12,
            ],
          ],
        ));
      },
    );
  }
}

class OrderJemputPage extends StatefulWidget {
  final Layanan layanan;
  final String alamatAwal;
  const OrderJemputPage(
      {super.key, required this.layanan, this.alamatAwal = ''});

  @override
  State<OrderJemputPage> createState() => _OrderJemputPageState();
}

class _OrderJemputPageState extends State<OrderJemputPage> {
  late final TextEditingController _alamat =
      TextEditingController(text: widget.alamatAwal);
  bool _busy = false;

  @override
  void dispose() {
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _pesan() async {
    if (_alamat.text.trim().isEmpty) {
      snack(context, 'Alamat penjemputan wajib diisi');
      return;
    }
    setState(() => _busy = true);
    Pesanan? hasil;
    final ok = await guard(context, () async {
      hasil = await Api.i.buatPesanan(widget.layanan.id, _alamat.text.trim());
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok && hasil != null) {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => LacakStatusPage(id: hasil!.id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.layanan;
    return AppScaffold(
      title: 'Order Jemput',
      bottom: AppButton(_busy ? 'Memproses...' : 'Pesan Jemput',
          onPressed: _busy ? null : _pesan),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Layanan dipilih', style: sub),
                const SizedBox(height: 6),
                Text('${l.nama} · ${rp(l.harga)} / kg',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                if (l.estimasi.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Estimasi ${l.estimasi}', style: sub),
                ],
              ],
            ),
          ),
          gap12,
          AppField('Alamat penjemputan', 'Jalan, nomor, patokan',
              maxLines: 3, controller: _alamat),
          gap12,
          const InfoCard(
            color: Color(0xFFEEF4FB),
            child: Text(
                'Berat ditimbang kurir saat penjemputan. Total biaya dihitung otomatis oleh sistem.',
                style: sub),
          ),
        ],
      ),
    );
  }
}

class LacakStatusPage extends StatelessWidget {
  final int id;
  const LacakStatusPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    const desc = {
      'Menunggu': 'Pesanan diterima',
      'Dijemput': 'Kurir mengambil cucian',
      'Diproses': 'Sedang dicuci',
      'Diantar': 'Menuju alamat Anda',
      'Selesai': 'Cucian diterima',
    };
    return LoaderPage<SyncData>(
      title: 'Lacak Pesanan',
      navIndex: 1,
      load: Api.i.sync,
      builder: (context, d, reload) {
        final p = d.pesananById(id);
        if (p == null) {
          return const PageParts(Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: Text('Pesanan tidak ditemukan'))));
        }
        final l = d.layananById(p.idLayanan);
        final selesai = p.status == 'Selesai';
        final bayar = p.pembayaran;
        return PageParts(Column(
          children: [
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pesanan #${p.id}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(l?.nama ?? 'Layanan', style: sub),
                  const SizedBox(height: 4),
                  Text(p.alamat, style: sub),
                  if (p.kurirNama != null) ...[
                    const SizedBox(height: 4),
                    Text('Kurir: ${p.kurirNama}', style: sub),
                  ],
                ],
              ),
            ),
            gap12,
            InfoCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              child: Column(
                children: [
                  for (var i = 0; i < kUrutanStatus.length; i++) ...[
                    _Step(kUrutanStatus[i], desc[kUrutanStatus[i]]!,
                        (selesai || i < p.statusIndex)
                            ? 0
                            : (i == p.statusIndex ? 1 : 2)),
                    if (i != kUrutanStatus.length - 1) const SizedBox(height: 18),
                  ],
                ],
              ),
            ),
            gap12,
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: p.total > 0
                    ? [
                        Text(
                            'Berat ${fmtKg(p.berat)} kg × ${rp(l?.harga ?? 0)}',
                            style: sub),
                        const SizedBox(height: 4),
                        Text('Total ${rp(p.total)}',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                      ]
                    : const [
                        Text(
                            'Total tagihan akan muncul setelah kurir menimbang cucian.',
                            style: sub),
                      ],
              ),
            ),
            if (bayar != null) ...[
              gap12,
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pembayaran', style: sub),
                    const SizedBox(height: 4),
                    Text('${bayar.metode} · ${rp(bayar.jumlah)}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    StatusChip(bayar.status, statusColor(bayar.status)),
                    if (bayar.status == 'Tidak Valid') ...[
                      const SizedBox(height: 8),
                      const Text(
                          'Pembayaran ditolak admin. Silakan bayar ulang.',
                          style: sub),
                    ],
                  ],
                ),
              ),
            ],
            if (p.perluBayar) ...[
              gap12,
              _BayarPanel(pesanan: p, onDone: reload),
            ],
          ],
        ));
      },
    );
  }
}

class _BayarPanel extends StatefulWidget {
  final Pesanan pesanan;
  final Future<void> Function() onDone;
  const _BayarPanel({required this.pesanan, required this.onDone});

  @override
  State<_BayarPanel> createState() => _BayarPanelState();
}

class _BayarPanelState extends State<_BayarPanel> {
  String _metode = 'Transfer';
  bool _busy = false;

  Future<void> _bayar() async {
    setState(() => _busy = true);
    final ok = await guard(
        context, () => Api.i.bayar(widget.pesanan.id, _metode));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      snack(context, 'Pembayaran dikirim, menunggu verifikasi admin');
      await widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Metode pembayaran',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final m in const ['Transfer', 'E-Wallet', 'Tunai'])
                ChoiceChip(
                  label: Text(m),
                  selected: _metode == m,
                  selectedColor: kPrimary,
                  labelStyle: TextStyle(
                      color: _metode == m ? Colors.white : kText,
                      fontWeight: FontWeight.w600),
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _metode = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AppButton(
              _busy ? 'Memproses...' : 'Bayar Sekarang · ${rp(widget.pesanan.total)}',
              onPressed: _busy ? null : _bayar),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String name;
  final String desc;
  final int state; // 0 selesai, 1 sekarang, 2 berikutnya
  const _Step(this.name, this.desc, this.state);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: state == 2 ? Colors.white : (state == 0 ? kGreen : kPrimary),
            border: state == 2
                ? Border.all(color: const Color(0xFF9CA3AF), width: 2)
                : null,
          ),
          child: state == 0
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : null,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(desc, style: sub),
          ],
        ),
      ],
    );
  }
}

class PesananListPage extends StatelessWidget {
  const PesananListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Pesanan Saya',
      navIndex: 1,
      load: Api.i.sync,
      builder: (context, d, reload) {
        if (d.pesanan.isEmpty) {
          return const PageParts(Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: Text('Belum ada pesanan', style: sub))));
        }
        return PageParts(Column(children: [
          for (final p in d.pesanan)
            _PesananCard(
              p,
              d.layananById(p.idLayanan)?.nama ?? 'Layanan',
              () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => LacakStatusPage(id: p.id)));
                reload();
              },
              extra: [
                if (p.total > 0)
                  Text(rp(p.total),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
        ]));
      },
    );
  }
}

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Profil',
      navIndex: 2,
      load: Api.i.sync,
      builder: (context, d, reload) {
        Widget row(String k, String v) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(k, style: sub),
                  const SizedBox(height: 2),
                  Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            );
        return PageParts(Column(children: [
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row('Nama', '${d.me['nama'] ?? '-'}'),
                row('Email', '${d.me['email'] ?? '-'}'),
                row('No. HP', '${d.me['no_hp'] ?? '-'}'),
                row('Alamat', '${d.me['alamat'] ?? '-'}'),
              ],
            ),
          ),
          gap12,
          AppButton('Keluar',
              outlined: true, color: kRed, onPressed: () => doLogout(context)),
        ]));
      },
    );
  }
}

// ==================================================================== KURIR

List<Widget> _logoutAction(BuildContext context) => [
      IconButton(
        tooltip: 'Keluar',
        icon: const Icon(Icons.logout),
        onPressed: () => doLogout(context),
      ),
    ];

class KurirTugasListPage extends StatelessWidget {
  const KurirTugasListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Tugas Saya',
      actions: _logoutAction(context),
      load: Api.i.sync,
      builder: (context, d, reload) {
        if (d.pesanan.isEmpty) {
          return const PageParts(Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: Text('Belum ada tugas', style: sub))));
        }
        return PageParts(Column(children: [
          for (final p in d.pesanan)
            _PesananCard(
              p,
              d.layananById(p.idLayanan)?.nama ?? 'Layanan',
              () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => KurirTugasPage(id: p.id)));
                reload();
              },
              extra: [Text(p.pelangganNama, style: sub)],
            ),
        ]));
      },
    );
  }
}

class KurirTugasPage extends StatelessWidget {
  final int id;
  const KurirTugasPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Tugas Jemput #$id',
      load: Api.i.sync,
      builder: (context, d, reload) {
        final p = d.pesananById(id);
        if (p == null) {
          return const PageParts(Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: Text('Tugas tidak ditemukan'))));
        }
        return PageParts(_KurirPanel(
            pesanan: p,
            harga: d.layananById(p.idLayanan)?.harga ?? 0,
            onDone: reload));
      },
    );
  }
}

class _KurirPanel extends StatefulWidget {
  final Pesanan pesanan;
  final int harga;
  final Future<void> Function() onDone;
  const _KurirPanel(
      {required this.pesanan, required this.harga, required this.onDone});

  @override
  State<_KurirPanel> createState() => _KurirPanelState();
}

class _KurirPanelState extends State<_KurirPanel> {
  late final TextEditingController _berat = TextEditingController(
      text: widget.pesanan.berat > 0 ? fmtKg(widget.pesanan.berat) : '');
  late int _total = widget.pesanan.total;
  bool _busy = false;

  @override
  void dispose() {
    _berat.dispose();
    super.dispose();
  }

  double? _kg() => double.tryParse(_berat.text.trim().replaceAll(',', '.'));

  void _hitung(String _) =>
      setState(() => _total = ((_kg() ?? 0) * widget.harga).round());

  Future<void> _simpan() async {
    final kg = _kg();
    if (kg == null || kg <= 0) {
      snack(context, 'Masukkan berat cucian yang valid');
      return;
    }
    await _jalankan(() => Api.i.inputBerat(widget.pesanan.id, kg),
        'Berat tersimpan. Total ${rp((kg * widget.harga).round())}');
  }

  Future<void> _status(String s) => _jalankan(
      () => Api.i.ubahStatus(widget.pesanan.id, s), 'Status diubah menjadi $s');

  Future<void> _jalankan(Future<void> Function() fn, String pesan) async {
    setState(() => _busy = true);
    final ok = await guard(context, fn);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      snack(context, pesan);
      await widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;
    final bayar = p.pembayaran;
    final bisaBerat = (p.status == 'Dijemput' || p.status == 'Diproses') &&
        (bayar == null || bayar.status == 'Tidak Valid');
    final bisaAntar = p.status == 'Diproses' && bayar?.status == 'Valid';
    final bisaSelesai = p.status == 'Diantar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Alamat jemput', style: sub),
              const SizedBox(height: 4),
              Text(p.alamat, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('Pelanggan: ${p.pelangganNama}', style: sub),
              const SizedBox(height: 8),
              StatusChip(p.status, statusColor(p.status)),
            ],
          ),
        ),
        gap12,
        if (bisaBerat) ...[
          AppField('Berat cucian (kg)', '3,00',
              controller: _berat,
              onChanged: _hitung,
              keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          gap12,
        ],
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total biaya (otomatis)', style: sub),
              const SizedBox(height: 4),
              Text(rp(_total),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Berat × ${rp(widget.harga)} per kg', style: sub),
            ],
          ),
        ),
        gap12,
        if (p.status == 'Diproses' && !bisaAntar)
          const InfoCard(
            color: Color(0xFFEEF4FB),
            child: Text(
                'Menunggu pelanggan membayar dan admin memverifikasi sebelum cucian diantar.',
                style: sub),
          ),
        if (bisaBerat) ...[
          gap12,
          AppButton(_busy ? 'Memproses...' : 'Simpan Berat',
              onPressed: _busy ? null : _simpan),
        ],
        if (bisaAntar) ...[
          gap12,
          AppButton('Ubah Status: Diantar',
              outlined: true,
              onPressed: _busy ? null : () => _status('Diantar')),
        ],
        if (bisaSelesai) ...[
          gap12,
          AppButton('Ubah Status: Selesai',
              color: kGreen, onPressed: _busy ? null : () => _status('Selesai')),
        ],
      ],
    );
  }
}

// ==================================================================== ADMIN

class AdminPesananListPage extends StatelessWidget {
  const AdminPesananListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Semua Pesanan',
      actions: [
        IconButton(
          tooltip: 'Kelola Kurir',
          icon: const Icon(Icons.groups_outlined),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const KelolaKurirPage())),
        ),
        ..._logoutAction(context),
      ],
      load: Api.i.sync,
      builder: (context, d, reload) {
        if (d.pesanan.isEmpty) {
          return const PageParts(Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: Text('Belum ada pesanan', style: sub))));
        }
        return PageParts(Column(children: [
          for (final p in d.pesanan)
            _PesananCard(
              p,
              d.layananById(p.idLayanan)?.nama ?? 'Layanan',
              () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => AdminPesananPage(id: p.id)));
                reload();
              },
              extra: [
                Text(p.pelangganNama, style: sub),
                if (p.pembayaran?.status == 'Menunggu')
                  const StatusChip('Perlu verifikasi', Color(0xFFB45309)),
              ],
            ),
        ]));
      },
    );
  }
}

class AdminPesananPage extends StatelessWidget {
  final int id;
  const AdminPesananPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Pesanan #$id',
      load: Api.i.sync,
      builder: (context, d, reload) {
        final p = d.pesananById(id);
        if (p == null) {
          return const PageParts(Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: Text('Pesanan tidak ditemukan'))));
        }
        return PageParts(_AdminPanel(
            pesanan: p,
            layanan: d.layananById(p.idLayanan),
            kurirTersedia: d.kurir.where((k) => k.status == 'Tersedia').toList(),
            onDone: reload));
      },
    );
  }
}

class _AdminPanel extends StatefulWidget {
  final Pesanan pesanan;
  final Layanan? layanan;
  final List<Kurir> kurirTersedia;
  final Future<void> Function() onDone;
  const _AdminPanel({
    required this.pesanan,
    required this.layanan,
    required this.kurirTersedia,
    required this.onDone,
  });

  @override
  State<_AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<_AdminPanel> {
  int? _kurir;
  bool _busy = false;

  Future<void> _jalankan(Future<void> Function() fn, String pesan) async {
    setState(() => _busy = true);
    final ok = await guard(context, fn);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      snack(context, pesan);
      await widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;
    final b = p.pembayaran;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.layanan?.nama ?? 'Layanan',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('Pelanggan: ${p.pelangganNama}', style: sub),
              const SizedBox(height: 4),
              Text(p.alamat, style: sub),
              const SizedBox(height: 4),
              Text('Kurir: ${p.kurirNama ?? '-'}', style: sub),
              const SizedBox(height: 8),
              StatusChip(p.status, statusColor(p.status)),
              if (p.total > 0) ...[
                const SizedBox(height: 8),
                Text('${fmtKg(p.berat)} kg · ${rp(p.total)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ],
          ),
        ),
        if (p.status == 'Menunggu') ...[
          gap12,
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tugaskan kurir',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                if (widget.kurirTersedia.isEmpty)
                  const Text('Tidak ada kurir yang tersedia saat ini.', style: sub)
                else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF6B7280)),
                    ),
                    child: DropdownButton<int>(
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      value: _kurir,
                      hint: const Text('Pilih kurir'),
                      items: [
                        for (final k in widget.kurirTersedia)
                          DropdownMenuItem(value: k.id, child: Text(k.nama)),
                      ],
                      onChanged: (v) => setState(() => _kurir = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppButton(_busy ? 'Memproses...' : 'Tugaskan',
                      onPressed: (_busy || _kurir == null)
                          ? null
                          : () => _jalankan(
                              () => Api.i.tugaskan(p.id, _kurir!),
                              'Kurir ditugaskan')),
                ],
              ],
            ),
          ),
        ],
        if (b != null) ...[
          gap12,
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pembayaran', style: sub),
                const SizedBox(height: 4),
                Text('Metode: ${b.metode}', style: sub),
                const SizedBox(height: 4),
                Text('Jumlah ${rp(b.jumlah)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                StatusChip(b.status, statusColor(b.status)),
              ],
            ),
          ),
        ],
        if (b != null && b.status == 'Menunggu') ...[
          gap12,
          Row(
            children: [
              Expanded(
                child: AppButton('Tidak Valid',
                    outlined: true,
                    color: kRed,
                    onPressed: _busy
                        ? null
                        : () => _jalankan(() => Api.i.verifikasi(p.id, false),
                            'Pembayaran ditandai Tidak Valid')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton('Valid',
                    color: kGreen,
                    onPressed: _busy
                        ? null
                        : () => _jalankan(() => Api.i.verifikasi(p.id, true),
                            'Pembayaran valid, pesanan diproses')),
              ),
            ],
          ),
        ],
      ],
    );
  }
}


// ============================================================ ADMIN: KURIR

class KelolaKurirPage extends StatelessWidget {
  const KelolaKurirPage({super.key});

  Future<void> _form(BuildContext context, Future<void> Function() reload,
      [Kurir? k]) async {
    final berhasil = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => KurirFormPage(kurir: k)));
    if (berhasil == true) await reload();
  }

  Future<void> _hapus(
      BuildContext context, Kurir k, Future<void> Function() reload) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kurir?'),
        content: Text('${k.nama} akan dihapus dari daftar kurir.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus', style: TextStyle(color: kRed))),
        ],
      ),
    );
    if (yakin != true || !context.mounted) return;
    final ok = await guard(context, () => Api.i.hapusKurir(k.id));
    if (!context.mounted) return;
    if (ok) {
      snack(context, 'Kurir dihapus');
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoaderPage<SyncData>(
      title: 'Kelola Kurir',
      load: Api.i.sync,
      builder: (context, d, reload) {
        final body = d.kurir.isEmpty
            ? const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: Text('Belum ada kurir', style: sub)))
            : Column(
                children: [
                  for (final k in d.kurir)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InfoCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(k.nama,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text(k.noHp, style: sub),
                                  const SizedBox(height: 8),
                                  StatusChip(k.status, statusColor(k.status)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Ubah',
                              icon: const Icon(Icons.edit_outlined, color: kPrimary),
                              onPressed: () => _form(context, reload, k),
                            ),
                            IconButton(
                              tooltip: k.status == 'Bertugas'
                                  ? 'Sedang bertugas'
                                  : 'Hapus',
                              icon: Icon(Icons.delete_outline,
                                  color: k.status == 'Bertugas' ? kSub : kRed),
                              onPressed: k.status == 'Bertugas'
                                  ? null
                                  : () => _hapus(context, k, reload),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
        return PageParts(body,
            bottom: AppButton('Tambah Kurir',
                onPressed: () => _form(context, reload)));
      },
    );
  }
}

class KurirFormPage extends StatefulWidget {
  final Kurir? kurir;
  const KurirFormPage({super.key, this.kurir});

  @override
  State<KurirFormPage> createState() => _KurirFormPageState();
}

class _KurirFormPageState extends State<KurirFormPage> {
  late final TextEditingController _nama =
      TextEditingController(text: widget.kurir?.nama ?? '');
  late final TextEditingController _hp =
      TextEditingController(text: widget.kurir?.noHp ?? '');
  final _pass = TextEditingController();
  bool _busy = false;

  bool get _edit => widget.kurir != null;

  @override
  void dispose() {
    _nama.dispose();
    _hp.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final nama = _nama.text.trim();
    final hp = _hp.text.trim();
    final pass = _pass.text;
    if (nama.isEmpty || hp.isEmpty) {
      snack(context, 'Nama dan No. HP wajib diisi');
      return;
    }
    if ((!_edit && pass.length < 6) || (_edit && pass.isNotEmpty && pass.length < 6)) {
      snack(context, 'Kata sandi minimal 6 karakter');
      return;
    }
    setState(() => _busy = true);
    final ok = await guard(
        context,
        () => _edit
            ? Api.i.ubahKurir(widget.kurir!.id, nama, hp, pass)
            : Api.i.tambahKurir(nama, hp, pass));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      snack(context, _edit ? 'Data kurir diperbarui' : 'Kurir ditambahkan');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: _edit ? 'Ubah Kurir' : 'Tambah Kurir',
      bottom: AppButton(_busy ? 'Memproses...' : 'Simpan',
          onPressed: _busy ? null : _simpan),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppField('Nama kurir', 'Nama lengkap', controller: _nama),
          gap12,
          AppField('No. HP (dipakai untuk login)', '08xxxxxxxxxx',
              controller: _hp, keyboardType: TextInputType.phone),
          gap12,
          AppField(
              _edit ? 'Kata sandi baru' : 'Kata sandi',
              _edit ? 'Kosongkan jika tidak diganti' : 'Minimal 6 karakter',
              obscure: true,
              controller: _pass),
        ],
      ),
    );
  }
}
