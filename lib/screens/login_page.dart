import 'package:flutter/material.dart';

import '../core/konfigurasi_sipres.dart';
import '../core/tema.dart';
import '../data/db.dart';
import '../widgets/komponen.dart';
import '../models/pengguna.dart';
import 'beranda_peran.dart';
import 'otp_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _id = TextEditingController();
  final _pw = TextEditingController();
  bool _lihat = false;
  String? _errId; // pesan "username salah"
  String? _errPw; // pesan "kata sandi salah"

  void _masuk() {
    setState(() {
      _errId = null;
      _errPw = null;
    });
    if (_id.text.trim().isEmpty) {
      setState(() => _errId = 'Username belum diisi.');
      return;
    }
    final (hasil, p) = Db.i.cekLogin(_id.text, _pw.text);
    switch (hasil) {
      case HasilLogin.emailTidakDiizinkan:
        setState(
          () => _errId = 'Email tidak diizinkan. Gunakan email resmi kampus (@student.unsulbar.ac.id atau @unsulbar.ac.id).',
        );
        snack(context, 'Email tidak diizinkan.');
        return;
      case HasilLogin.usernameSalah:
        setState(() => _errId = 'Username salah. Akun tidak ditemukan.');
        snack(context, 'Username salah. Periksa Email/NIM/NIP Anda.');
        return;
      case HasilLogin.terkunci:
        final detik = p == null ? 0 : Db.i.sisaKunciDetik(p);
        setState(
          () => _errPw =
              'Terlalu banyak percobaan. Coba lagi dalam $detik detik.',
        );
        snack(context, 'Akun dikunci sementara. Coba lagi dalam $detik detik.');
        return;
      case HasilLogin.passwordSalah:
        final sisa = p == null ? 0 : Db.i.sisaPercobaanLogin(p);
        setState(() => _errPw = 'Kata sandi salah. Sisa percobaan: $sisa.');
        snack(context, 'Kata sandi salah. Silakan coba lagi.');
        return;
      case HasilLogin.berhasil:
        break;
    }
    final akun = p!;
    if (akun is Mahasiswa) {
      // Mahasiswa: tanpa OTP, langsung masuk.
      Db.i.masukTanpaOtp(akun);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => halamanUntuk(akun)),
      );
      return;
    }
    // Dosen dan admin: sandi benar -> wajib verifikasi OTP sebelum benar-benar masuk.
    Db.i.mulaiOtp(akun);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const OtpPage()));
  }

  void _isi(String id) {
    _id.text = id;
    _pw.text = KonfigurasiSIPRES.getInstance().get('passwordDefault') as String;
    setState(() {
      _errId = null;
      _errPw = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: kNavy,
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.of(context).padding.top + 48,
                24,
                56,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.qr_code_2, size: 38, color: kNavy),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'SIPRES',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sistem Presensi Mahasiswa Berbasis QR Code',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const Text(
                    'Prodi Informatika, Universitas Sulawesi Barat',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Kartu(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Masuk',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Gunakan akun Anda. Halaman yang tampil menyesuaikan peran.',
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Email / NIM / NIP',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _id,
                        onChanged: (_) {
                          if (_errId != null) setState(() => _errId = null);
                        },
                        decoration: InputDecoration(
                          hintText: 'contoh: D0224303',
                          errorText: _errId,
                          prefixIcon: const Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Kata sandi',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _pw,
                        obscureText: !_lihat,
                        onSubmitted: (_) => _masuk(),
                        onChanged: (_) {
                          if (_errPw != null) setState(() => _errPw = null);
                        },
                        decoration: InputDecoration(
                          hintText: 'Kata sandi',
                          errorText: _errPw,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _lihat ? Icons.visibility_off : Icons.visibility,
                            ),
                            onPressed: () => setState(() => _lihat = !_lihat),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _masuk,
                        child: const Text('Masuk'),
                      ),
                      const SizedBox(height: 16),
                      const Center(
                        child: Text(
                          'Pintasan prototipe (isi akun otomatis)',
                          style: TextStyle(color: Colors.black45, fontSize: 11),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => _isi('D0224303'),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Mahasiswa'),
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: () => _isi('19800101'),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Dosen'),
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: () => _isi('admin@unsulbar.ac.id'),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Admin Akademik'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
