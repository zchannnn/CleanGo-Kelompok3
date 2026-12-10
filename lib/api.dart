import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Alamat API di hosting (tanpa garis miring di akhir).
/// Contoh: https://domainkamu.com/api
const String kBaseUrl = 'https://cleango-kelompok3.my.id/api';

/// Ubah ke true kalau hosting tidak mendukung rewrite (pakai index.php?r=...).
const bool kUseQueryRouting = false;

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);
  @override
  String toString() => message;
}

// ------------------------------------------------------------------ model

class Layanan {
  final int id;
  final String nama;
  final int harga;
  final String estimasi;
  Layanan(this.id, this.nama, this.harga, this.estimasi);
  factory Layanan.fromJson(Map<String, dynamic> j) => Layanan(
        j['id_layanan'] as int,
        j['nama_layanan'] as String,
        j['harga_per_kg'] as int,
        (j['estimasi_waktu'] ?? '') as String,
      );
}

class Kurir {
  final int id;
  final String nama;
  final String status;
  final String noHp;
  Kurir(this.id, this.nama, this.status, [this.noHp = '']);
  factory Kurir.fromJson(Map<String, dynamic> j) => Kurir(
        j['id_kurir'] as int,
        j['nama'] as String,
        j['status_kurir'] as String,
        (j['no_hp'] ?? '') as String,
      );
}

class Pembayaran {
  final int id;
  final int jumlah;
  final String metode;
  final String status; // Menunggu / Valid / Tidak Valid
  Pembayaran(this.id, this.jumlah, this.metode, this.status);
  factory Pembayaran.fromJson(Map<String, dynamic> j) => Pembayaran(
        j['id_pembayaran'] as int,
        j['jumlah_bayar'] as int,
        j['metode_bayar'] as String,
        j['status_verifikasi'] as String,
      );
}

const kUrutanStatus = [
  'Menunggu',
  'Dijemput',
  'Diproses',
  'Diantar',
  'Selesai'
];

class Pesanan {
  final int id;
  final int idLayanan;
  final int? idKurir;
  final DateTime tanggal;
  final double berat;
  final int total;
  final String alamat;
  final String status;
  final String pelangganNama;
  final String? kurirNama;
  final Pembayaran? pembayaran;
  Pesanan({
    required this.id,
    required this.idLayanan,
    required this.idKurir,
    required this.tanggal,
    required this.berat,
    required this.total,
    required this.alamat,
    required this.status,
    required this.pelangganNama,
    required this.kurirNama,
    required this.pembayaran,
  });
  factory Pesanan.fromJson(Map<String, dynamic> j) => Pesanan(
        id: j['id_pesanan'] as int,
        idLayanan: j['id_layanan'] as int,
        idKurir: j['id_kurir'] as int?,
        tanggal: DateTime.parse(j['tanggal_pesan'] as String),
        berat: (j['berat_kg'] as num).toDouble(),
        total: j['total_bayar'] as int,
        alamat: j['alamat_jemput'] as String,
        status: j['status_pesanan'] as String,
        pelangganNama: (j['pelanggan_nama'] ?? '') as String,
        kurirNama: j['kurir_nama'] as String?,
        pembayaran: j['pembayaran'] == null
            ? null
            : Pembayaran.fromJson(j['pembayaran'] as Map<String, dynamic>),
      );

  int get statusIndex => kUrutanStatus.indexOf(status);
  bool get perluBayar =>
      total > 0 && (pembayaran == null || pembayaran!.status == 'Tidak Valid');
}

class SyncData {
  final String role;
  final Map<String, dynamic> me;
  final List<Layanan> layanan;
  final List<Kurir> kurir;
  final List<Pesanan> pesanan;
  SyncData(this.role, this.me, this.layanan, this.kurir, this.pesanan);

  factory SyncData.fromJson(Map<String, dynamic> j) => SyncData(
        j['role'] as String,
        Map<String, dynamic>.from(j['me'] as Map),
        (j['layanan'] as List).map((e) => Layanan.fromJson(e)).toList(),
        (j['kurir'] as List).map((e) => Kurir.fromJson(e)).toList(),
        (j['pesanan'] as List).map((e) => Pesanan.fromJson(e)).toList(),
      );

  Layanan? layananById(int id) {
    for (final l in layanan) {
      if (l.id == id) return l;
    }
    return null;
  }

  Pesanan? pesananById(int id) {
    for (final p in pesanan) {
      if (p.id == id) return p;
    }
    return null;
  }
}

// ----------------------------------------------------------------- client

class Api {
  Api._();
  static final Api i = Api._();

  String? token;
  String? role;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    role = p.getString('role');
  }

  Future<void> clear() async {
    token = null;
    role = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('role');
  }

  Future<dynamic> _req(String method, String path,
      [Map<String, dynamic>? body]) async {
    final uri = kUseQueryRouting
        ? Uri.parse('$kBaseUrl/index.php').replace(queryParameters: {'r': path})
        : Uri.parse('$kBaseUrl/$path');
    http.Response res;
    try {
      final req = http.Request(method, uri)
        ..headers.addAll({
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        });
      if (body != null) req.body = jsonEncode(body);
      final streamed = await req.send().timeout(const Duration(seconds: 20));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet.', 0);
    }
    dynamic json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw ApiException(
          'Respons server tidak valid (${res.statusCode})', res.statusCode);
    }
    if (json is Map && json['ok'] == true) return json['data'];
    final msg = json is Map
        ? (json['error'] ?? 'Terjadi kesalahan')
        : 'Terjadi kesalahan';
    throw ApiException(msg.toString(), res.statusCode);
  }

  // ---- auth
  Future<void> login(String role, String id, String password) async {
    const key = {'pelanggan': 'email', 'kurir': 'no_hp', 'admin': 'username'};
    final d = await _req(
        'POST', 'auth/login/$role', {key[role]!: id, 'password': password});
    token = d['token'] as String;
    this.role = d['role'] as String;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token!);
    await p.setString('role', this.role!);
  }

  Future<void> register(String nama, String email, String noHp, String alamat,
      String password) async {
    await _req('POST', 'auth/register', {
      'nama': nama,
      'email': email,
      'no_hp': noHp,
      'alamat': alamat,
      'password': password,
    });
  }

  Future<void> logout() async {
    try {
      await _req('POST', 'auth/logout');
    } catch (_) {}
    await clear();
  }

  // ---- data
  Future<SyncData> sync() async => SyncData.fromJson(
      Map<String, dynamic>.from(await _req('GET', 'sync') as Map));

  // ---- pelanggan
  Future<Pesanan> buatPesanan(int idLayanan, String alamat) async {
    final d = await _req(
        'POST', 'pesanan', {'id_layanan': idLayanan, 'alamat_jemput': alamat});
    return Pesanan.fromJson(Map<String, dynamic>.from(d as Map));
  }

  Future<void> bayar(int idPesanan, String metode) =>
      _req('POST', 'pesanan/$idPesanan/bayar', {'metode_bayar': metode});

  // ---- kurir
  Future<void> inputBerat(int idPesanan, double kg) =>
      _req('POST', 'pesanan/$idPesanan/berat', {'berat_kg': kg});

  Future<void> ubahStatus(int idPesanan, String status) =>
      _req('POST', 'pesanan/$idPesanan/status', {'status_pesanan': status});

  // ---- admin
  Future<void> tugaskan(int idPesanan, int idKurir) =>
      _req('POST', 'pesanan/$idPesanan/tugaskan', {'id_kurir': idKurir});

  Future<void> verifikasi(int idPesanan, bool valid) =>
      _req('POST', 'pesanan/$idPesanan/verifikasi', {'valid': valid});

  Future<void> tambahKurir(String nama, String noHp, String password) => _req(
      'POST', 'kurir', {'nama': nama, 'no_hp': noHp, 'password': password});

  /// Kata sandi boleh kosong = tidak diganti.
  Future<void> ubahKurir(int id, String nama, String noHp, String password) =>
      _req('PUT', 'kurir/$id', {
        'nama': nama,
        'no_hp': noHp,
        if (password.isNotEmpty) 'password': password,
      });

  Future<void> hapusKurir(int id) => _req('DELETE', 'kurir/$id');
}
