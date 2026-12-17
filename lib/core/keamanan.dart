import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'konfigurasi_sipres.dart';

/// Kumpulan fungsi keamanan: hash kata sandi, kode OTP, dan aturan domain email.
class Keamanan {
  static final Random _acak = Random.secure();
  static final RegExp _formatEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String _cfg(String k) =>
      (KonfigurasiSIPRES.getInstance().get(k) as String).toLowerCase();

  /// Garam acak per pengguna agar dua kata sandi yang sama menghasilkan hash berbeda.
  static String buatSalt() =>
      base64UrlEncode(List<int>.generate(16, (_) => _acak.nextInt(256)));

  static String hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  /// Kode OTP 6 digit dari generator acak yang aman secara kriptografis.
  static String buatKodeOtp() => _acak.nextInt(1000000).toString().padLeft(6, '0');

  static String domainDari(String email) {
    final i = email.lastIndexOf('@');
    return i < 0 ? '' : email.substring(i + 1).trim().toLowerCase();
  }

  /// Email resmi kampus: @student.unsulbar.ac.id (mahasiswa) atau @unsulbar.ac.id (dosen/admin).
  static bool emailDiizinkan(String email) {
    final e = email.trim();
    if (!_formatEmail.hasMatch(e)) return false;
    final d = domainDari(e);
    return d == _cfg('domainMahasiswa') || d == _cfg('domainStaf');
  }

  /// Dosen dan admin hanya boleh memakai domain staf.
  static bool emailStafDiizinkan(String email) {
    final e = email.trim();
    return _formatEmail.hasMatch(e) && domainDari(e) == _cfg('domainStaf');
  }

  static String samarkanEmail(String email) {
    final i = email.indexOf('@');
    if (i <= 2) return email;
    return '${email.substring(0, 2)}${'*' * (i - 2)}${email.substring(i)}';
  }
}
