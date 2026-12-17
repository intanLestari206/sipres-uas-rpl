import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/keamanan.dart';
import '../core/konfigurasi_sipres.dart';
import '../core/tema.dart';
import '../models/pengguna.dart';
import '../models/mata_kuliah.dart';
import '../models/kehadiran.dart';
import '../models/sesi_presensi.dart';
import '../patterns/observer.dart';
import 'verifikasi_otp.dart';

enum HasilScan {
  berhasil,
  sesiBerakhir,
  tidakDikenali,
  tidakTerdaftar,
  sudahPresensi
}

enum HasilLogin {
  berhasil,
  usernameSalah,
  passwordSalah,
  emailTidakDiizinkan,
  terkunci,
}

/// Dilempar saat pengguna mencoba aksi di luar haknya (mis. mahasiswa memanggil
/// fungsi milik dosen). Pemeriksaan ini ada di lapisan data, bukan hanya di UI.
class AksesDitolak implements Exception {
  final String pesan;
  AksesDitolak(this.pesan);
  @override
  String toString() => pesan;
}

class Db extends ChangeNotifier {
  static final Db i = Db._();
  Db._() {
    _seed();
  }

  Pengguna? current;
  SesiOtp? otpAktif; // login yang sudah lolos sandi, menunggu OTP
  final Map<String, int> _gagalLogin = {};
  final Map<String, DateTime> _kunciSampai = {};

  final List<Mahasiswa> mahasiswa = [];
  final List<Dosen> dosen = [];
  final List<AdminAkademik> admin = [];
  final List<MataKuliah> mataKuliah = [];
  final Set<String> krs = {}; // "nim|kodeMK"
  final Set<String> pengampu = {}; // "nip|kodeMK"
  final List<SesiPresensi> sesi = [];
  final List<Kehadiran> kehadiran = [];
  final List<String> log = [];
  final List<String> notifikasi = [];
  int _counter = 0;

  void _seed() {
    final pw = KonfigurasiSIPRES.getInstance().get('passwordDefault') as String;
    final nama = {
      'D0224303': 'Marwah',
      'D0224304': 'Agnes Arruan Lebok',
      'D0224305': 'Nur Sri Reski',
      'D0224306': 'Intan Lestari',
      'D0224307': 'Mahasiswa 5',
      'D0224308': 'Mahasiswa 6',
      'D0224309': 'Mahasiswa 7',
      'D0224310': 'Mahasiswa 8',
    };
    nama.forEach((nim, n) => mahasiswa.add(Mahasiswa(nim, n, 'Informatika', pw)));
    dosen.add(Dosen('19800101', 'Dosen 1', 'dosen@unsulbar.ac.id', pw));
    admin.add(AdminAkademik(
        'ADM01', 'Admin Akademik', 'admin@unsulbar.ac.id', pw));
    mataKuliah.addAll([
      MataKuliah('IF101', 'Pemrograman', 3),
      MataKuliah('IF102', 'Basis Data', 3),
      MataKuliah('IF103', 'Jaringan Komputer', 3),
      MataKuliah('IF201-A', 'Rekayasa Perangkat Lunak Kelas A', 3),
    ]);
    for (final mk in mataKuliah) {
      pengampu.add('19800101|${mk.kodeMK}');
      for (final m in mahasiswa) {
        krs.add('${m.nim}|${mk.kodeMK}');
      }
    }
  }

  void _ubah() => notifyListeners();

  // ---- autentikasi ----
  /// Langkah 1 login: cek email/NIM/NIP dan kata sandi. Belum masuk sebelum OTP benar.
  (HasilLogin, Pengguna?) cekLogin(String input, String password) {
    final id = input.trim();
    // Email wajib resmi kampus; email lain ditolak sebelum mencari akun.
    if (id.contains('@') && !Keamanan.emailDiizinkan(id)) {
      return (HasilLogin.emailTidakDiizinkan, null);
    }
    final semua = <Pengguna>[...mahasiswa, ...dosen, ...admin];
    final akun = semua.where((p) => p.cocokId(id)).toList();
    if (akun.isEmpty) return (HasilLogin.usernameSalah, null);
    final p = akun.first;
    if (sisaKunciDetik(p) > 0) return (HasilLogin.terkunci, p);
    if (p.cekPassword(password)) {
      _gagalLogin.remove(p.idPengguna);
      return (HasilLogin.berhasil, p);
    }
    final n = (_gagalLogin[p.idPengguna] ?? 0) + 1;
    log.add('${DateTime.now().toString().substring(0, 19)} | login gagal | ${p.idPengguna} | percobaan $n');
    if (n >= _cfgInt('loginMaksGagal')) {
      _gagalLogin.remove(p.idPengguna);
      _kunciSampai[p.idPengguna] =
          DateTime.now().add(Duration(seconds: _cfgInt('loginKunciDetik')));
      return (HasilLogin.terkunci, p);
    }
    _gagalLogin[p.idPengguna] = n;
    return (HasilLogin.passwordSalah, p);
  }

  int _cfgInt(String k) => KonfigurasiSIPRES.getInstance().get(k) as int;

  int sisaPercobaanLogin(Pengguna p) =>
      _cfgInt('loginMaksGagal') - (_gagalLogin[p.idPengguna] ?? 0);

  int sisaKunciDetik(Pengguna p) {
    final s = _kunciSampai[p.idPengguna];
    if (s == null) return 0;
    final d = s.difference(DateTime.now()).inSeconds;
    if (d < 0) {
      _kunciSampai.remove(p.idPengguna);
      return 0;
    }
    return d + 1;
  }

  /// Mahasiswa tidak memakai OTP: cukup email/NIM dan kata sandi (sudah dicek di
  /// [cekLogin]). Dosen dan admin TIDAK boleh lewat jalur ini, mereka wajib OTP.
  void masukTanpaOtp(Pengguna p) {
    if (p is! Mahasiswa) _tolak('masuk tanpa OTP untuk peran ${p.peran}');
    current = p;
    otpAktif = null;
    log.add('${DateTime.now().toString().substring(0, 19)} | login berhasil (tanpa OTP) | ${p.idPengguna}');
    _ubah();
  }

  /// Langkah 2 login (dosen dan admin): kirim OTP ke email pengguna.
  void mulaiOtp(Pengguna p) {
    otpAktif = SesiOtp(p);
    notifikasi.add('[OTP] kode verifikasi dikirim ke ${Keamanan.samarkanEmail(p.email)}');
  }

  bool kirimUlangOtp() {
    final o = otpAktif;
    if (o == null || o.detikTungguKirimUlang > 0) return false;
    o.kirim();
    notifikasi.add('[OTP] kode baru dikirim ke ${Keamanan.samarkanEmail(o.pengguna.email)}');
    return true;
  }

  void batalkanOtp() => otpAktif = null;

  HasilOtp verifikasiOtp(String kode) {
    final o = otpAktif;
    if (o == null) return HasilOtp.kadaluarsa;
    final h = o.periksa(kode);
    if (h == HasilOtp.benar) {
      current = o.pengguna; // satu-satunya tempat sesi login dibuat
      otpAktif = null;
      log.add('${DateTime.now().toString().substring(0, 19)} | login berhasil | ${current!.idPengguna}');
      _ubah();
    } else {
      log.add('${DateTime.now().toString().substring(0, 19)} | OTP ${h.name} | ${o.pengguna.idPengguna}');
    }
    return h;
  }

  // ---- otorisasi: setiap aksi sensitif memeriksa peran pengguna yang login ----
  Never _tolak(String aksi) {
    log.add('${DateTime.now().toString().substring(0, 19)} | AKSES DITOLAK | $aksi | pengguna=${current?.idPengguna ?? '-'}');
    throw AksesDitolak('Akses ditolak: $aksi');
  }

  T _wajib<T extends Pengguna>(String aksi) {
    final c = current;
    if (c is T) return c;
    _tolak(aksi);
  }

  bool _bolehKelolaMK(String kodeMK) {
    final c = current;
    if (c is AdminAkademik) return true;
    if (c is Dosen) return pengampu.contains('${c.nip}|$kodeMK');
    return false;
  }

  void logout() {
    current?.logout();
    current = null;
    otpAktif = null;
    _ubah();
  }

  // ---- bantuan ----
  String namaMhs(String nim) => mahasiswa
      .firstWhere((m) => m.nim == nim,
          orElse: () => Mahasiswa(nim, nim, '-', ''))
      .nama;

  List<MataKuliah> mkDiampu(Dosen d) =>
      mataKuliah.where((m) => pengampu.contains('${d.nip}|${m.kodeMK}')).toList();

  List<String> pesertaMK(String kodeMK) => mahasiswa
      .where((m) => krs.contains('${m.nim}|$kodeMK'))
      .map((m) => m.nim)
      .toList();

  bool pertemuanSudahAda(String kodeMK, int pt) =>
      sesi.any((s) => s.kodeMK == kodeMK && s.pertemuanKe == pt);

  List<Kehadiran> hadirPadaSesi(String idSesi) =>
      kehadiran.where((k) => k.idSesi == idSesi).toList();

  List<Kehadiran> riwayat(String nim) {
    final c = current;
    if (c == null) return []; // sudah logout
    final boleh = (c is Mahasiswa && c.nim == nim) || c is AdminAkademik;
    if (!boleh) _tolak('melihat riwayat kehadiran milik $nim');
    return kehadiran.where((k) => k.nim == nim).toList().reversed.toList();
  }

  SesiPresensi? get sesiAktifTerakhir {
    for (final s in sesi.reversed) {
      if (!s.online && s.validasiWaktu()) return s;
    }
    return null;
  }

  // ---- membuat sesi ----
  SesiPresensi buatSesi({
    required Dosen dosen,
    required MataKuliah mk,
    required int pertemuanKe,
    required DateTime mulai,
    required DateTime selesai,
    bool online = false,
  }) {
    final d = _wajib<Dosen>('membuat sesi presensi');
    if (d.nip != dosen.nip || !pengampu.contains('${d.nip}|${mk.kodeMK}')) {
      _tolak('membuat sesi untuk mata kuliah yang tidak diampu (${mk.kodeMK})');
    }
    _counter++;
    final s = SesiPresensi(
      idSesi: 'S-${mk.kodeMK}-${pertemuanKe.toString().padLeft(2, '0')}',
      kodeMK: mk.kodeMK,
      namaMK: mk.namaMK,
      pertemuanKe: pertemuanKe,
      nip: dosen.nip,
      namaDosen: dosen.nama,
      waktuMulai: mulai,
      waktuSelesai: selesai,
      qrCodeToken:
          '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}$_counter',
      online: online,
    );
    s.tambahObserver(NotifDosen(dosen.email));
    s.tambahObserver(LogAktivitas());
    s.tambahObserver(RekapOtomatis());
    sesi.add(s);
    _ubah();
    return s;
  }

  void tutup(SesiPresensi s) {
    final c = current;
    if (!(c is Dosen && c.nip == s.nip)) _tolak('menutup sesi ${s.idSesi}');
    s.tutupSesi();
    _ubah();
  }

  // ---- mencatat kehadiran ----
  /// Pemeriksaan sebelum mahasiswa diminta memfoto ruangan.
  /// Mengembalikan null jika presensi boleh dilanjutkan.
  HasilScan? cekSebelumFoto(Mahasiswa m, SesiPresensi s,
      {bool paksaWaktu = false}) {
    final c = current;
    final sah = (c is Mahasiswa && c.nim == m.nim) || (c is Dosen && c.nip == s.nip);
    if (!sah) _tolak('mencatat presensi atas nama ${m.nim}');
    if (s.online) return HasilScan.tidakDikenali; // sesi online tidak pakai QR
    if (!paksaWaktu && !s.validasiWaktu()) return HasilScan.sesiBerakhir;
    if (!krs.contains('${m.nim}|${s.kodeMK}')) return HasilScan.tidakTerdaftar;
    if (kehadiran.any((k) => k.idSesi == s.idSesi && k.nim == m.nim)) {
      return HasilScan.sudahPresensi;
    }
    return null;
  }

  HasilScan catat(Mahasiswa m, SesiPresensi s,
      {bool paksaWaktu = false, Uint8List? foto}) {
    final gagal = cekSebelumFoto(m, s, paksaWaktu: paksaWaktu);
    if (gagal != null) return gagal;
    _counter++;
    kehadiran.add(Kehadiran(
      idKehadiran: 'K-$_counter',
      idSesi: s.idSesi,
      nim: m.nim,
      waktuScan: DateTime.now(),
      statusKehadiran: 'Hadir',
      kodeMK: s.kodeMK,
      namaMK: s.namaMK,
      pertemuanKe: s.pertemuanKe,
      foto: foto,
      metode: 'QR',
    ));
    _ubah();
    return HasilScan.berhasil;
  }

  /// Presensi manual oleh dosen (pembelajaran online).
  /// [hadirNim] = NIM mahasiswa yang ditandai hadir; sisanya tidak hadir.
  void simpanManual(SesiPresensi s, Set<String> hadirNim) {
    final c = _wajib<Dosen>('menyimpan presensi manual');
    if (c.nip != s.nip) _tolak('mengubah presensi sesi milik dosen lain');
    kehadiran.removeWhere((k) => k.idSesi == s.idSesi);
    final sekarang = DateTime.now();
    for (final nim in pesertaMK(s.kodeMK)) {
      if (!hadirNim.contains(nim)) continue;
      _counter++;
      kehadiran.add(Kehadiran(
        idKehadiran: 'K-$_counter',
        idSesi: s.idSesi,
        nim: nim,
        waktuScan: sekarang,
        statusKehadiran: 'Hadir',
        kodeMK: s.kodeMK,
        namaMK: s.namaMK,
        pertemuanKe: s.pertemuanKe,
        metode: 'Manual',
      ));
    }
    _ubah();
  }

  /// Data kehadiran satu mahasiswa pada pertemuan tertentu (untuk melihat foto).
  Kehadiran? kehadiranDi(String kodeMK, int pertemuan, String nim) {
    if (current == null) return null; // sudah logout
    if (!_bolehKelolaMK(kodeMK)) _tolak('melihat data kehadiran $kodeMK');
    for (final k in kehadiran) {
      if (k.kodeMK == kodeMK && k.pertemuanKe == pertemuan && k.nim == nim) {
        return k;
      }
    }
    return null;
  }

  /// Rekap: baris untuk setiap peserta KRS. Tidak hadir dihitung, tidak disimpan.
  List<Map<String, String>> rekap(String kodeMK, int pertemuan) {
    if (current == null) return []; // sudah logout
    if (!_bolehKelolaMK(kodeMK)) _tolak('melihat rekap $kodeMK');
    final s = sesi.where((x) => x.kodeMK == kodeMK && x.pertemuanKe == pertemuan);
    if (s.isEmpty) return [];
    final id = s.first.idSesi;
    final online = s.first.online;
    final hadir = {for (final k in hadirPadaSesi(id)) k.nim: k};
    return pesertaMK(kodeMK).map((nim) {
      final k = hadir[nim];
      String waktu;
      if (k == null) {
        waktu = online ? 'tidak dicatat hadir' : 'belum scan';
      } else if (k.metode == 'Manual') {
        waktu = 'dicatat dosen ${jam(k.waktuScan)}';
      } else {
        waktu = jam(k.waktuScan);
      }
      return {
        'nim': nim,
        'nama': namaMhs(nim),
        'status': k == null ? 'Tidak hadir' : 'Hadir',
        'waktu': waktu,
      };
    }).toList();
  }

  // ---- data master ----
  String? tambahMahasiswa(String nim, String nama, String prodi) {
    _wajib<AdminAkademik>('menambah mahasiswa');
    if (mahasiswa.any((m) => m.nim == nim)) return 'NIM sudah terdaftar.';
    final m = Mahasiswa(nim, nama, prodi,
        KonfigurasiSIPRES.getInstance().get('passwordDefault') as String);
    mahasiswa.add(m);
    for (final mk in mataKuliah) {
      krs.add('$nim|${mk.kodeMK}');
    }
    _ubah();
    return null;
  }

  String? tambahDosen(String nip, String nama, String email) {
    _wajib<AdminAkademik>('menambah dosen');
    if (dosen.any((d) => d.nip == nip)) return 'NIP sudah terdaftar.';
    if (!Keamanan.emailStafDiizinkan(email)) {
      return 'Email dosen harus memakai domain resmi @${KonfigurasiSIPRES.getInstance().get('domainStaf')}.';
    }
    if ([...dosen, ...mahasiswa, ...admin]
        .any((p) => p.email.toLowerCase() == email.toLowerCase())) {
      return 'Email sudah terdaftar.';
    }
    dosen.add(Dosen(nip, nama, email,
        KonfigurasiSIPRES.getInstance().get('passwordDefault') as String));
    _ubah();
    return null;
  }

  String? tambahMK(String kode, String nama, int sks) {
    _wajib<AdminAkademik>('menambah mata kuliah');
    if (mataKuliah.any((m) => m.kodeMK == kode)) {
      return 'Kode mata kuliah sudah terdaftar.';
    }
    mataKuliah.add(MataKuliah(kode, nama, sks));
    for (final m in mahasiswa) {
      krs.add('${m.nim}|$kode');
    }
    for (final d in dosen) {
      pengampu.add('${d.nip}|$kode');
    }
    _ubah();
    return null;
  }

  void hapusMahasiswa(Mahasiswa m) {
    _wajib<AdminAkademik>('menghapus mahasiswa');
    mahasiswa.remove(m);
    krs.removeWhere((e) => e.startsWith('${m.nim}|'));
    _ubah();
  }

  void hapusDosen(Dosen d) {
    _wajib<AdminAkademik>('menghapus dosen');
    dosen.remove(d);
    pengampu.removeWhere((e) => e.startsWith('${d.nip}|'));
    _ubah();
  }

  void hapusMK(MataKuliah m) {
    _wajib<AdminAkademik>('menghapus mata kuliah');
    mataKuliah.remove(m);
    krs.removeWhere((e) => e.endsWith('|${m.kodeMK}'));
    pengampu.removeWhere((e) => e.endsWith('|${m.kodeMK}'));
    _ubah();
  }

  void perbarui() {
    _wajib<AdminAkademik>('mengubah data master');
    _ubah();
  }
}
