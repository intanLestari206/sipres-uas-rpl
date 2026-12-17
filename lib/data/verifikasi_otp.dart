import '../core/konfigurasi_sipres.dart';
import '../core/keamanan.dart';
import '../models/pengguna.dart';

enum HasilOtp { benar, salah, kadaluarsa, habisPercobaan }

/// Satu sesi verifikasi OTP untuk satu percobaan login.
/// Kode berlaku singkat, jumlah percobaan dibatasi, dan kirim ulang diberi jeda.
class SesiOtp {
  final Pengguna pengguna;
  late String _kode;
  late DateTime berlakuSampai;
  late DateTime bolehKirimUlangPada;
  int sisaPercobaan = 0;

  SesiOtp(this.pengguna) {
    kirim();
  }

  int _cfg(String k) => KonfigurasiSIPRES.getInstance().get(k) as int;

  /// Hanya untuk prototipe (tanpa server email). Pada aplikasi nyata kode
  /// dikirim ke email dan TIDAK pernah ditampilkan di aplikasi.
  String get kodeSimulasi => _kode;

  /// Membuat kode baru; kode lama otomatis tidak berlaku.
  void kirim() {
    final now = DateTime.now();
    _kode = Keamanan.buatKodeOtp();
    berlakuSampai = now.add(Duration(minutes: _cfg('otpMenitBerlaku')));
    bolehKirimUlangPada = now.add(Duration(seconds: _cfg('otpKirimUlangDetik')));
    sisaPercobaan = _cfg('otpMaksPercobaan');
  }

  int get detikTungguKirimUlang {
    final d = bolehKirimUlangPada.difference(DateTime.now()).inSeconds;
    return d < 0 ? 0 : d + 1;
  }

  HasilOtp periksa(String masukan) {
    if (DateTime.now().isAfter(berlakuSampai)) return HasilOtp.kadaluarsa;
    if (sisaPercobaan <= 0) return HasilOtp.habisPercobaan;
    if (masukan.trim() == _kode) return HasilOtp.benar;
    sisaPercobaan--;
    return sisaPercobaan <= 0 ? HasilOtp.habisPercobaan : HasilOtp.salah;
  }
}
