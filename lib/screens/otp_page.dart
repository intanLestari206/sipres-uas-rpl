import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/keamanan.dart';
import '../core/tema.dart';
import '../data/db.dart';
import '../data/verifikasi_otp.dart';
import '../widgets/komponen.dart';
import 'beranda_peran.dart';

/// Langkah kedua login: kode OTP 6 digit yang dikirim ke email kampus.
/// Pengguna baru benar-benar masuk (Db.current terisi) setelah OTP benar.
class OtpPage extends StatefulWidget {
  const OtpPage({super.key});
  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final _kode = TextEditingController();
  Timer? _timer;
  String? _err;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _kode.dispose();
    super.dispose();
  }

  void _verifikasi() {
    final o = Db.i.otpAktif;
    if (o == null) {
      Navigator.pop(context);
      return;
    }
    if (_kode.text.length != 6) {
      setState(() => _err = 'Masukkan 6 digit kode verifikasi.');
      return;
    }
    final hasil = Db.i.verifikasiOtp(_kode.text);
    switch (hasil) {
      case HasilOtp.benar:
        Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => halamanUntuk(Db.i.current!)),
            (r) => false);
        return;
      case HasilOtp.salah:
        setState(() =>
            _err = 'Kode salah. Sisa percobaan: ${Db.i.otpAktif?.sisaPercobaan ?? 0}.');
        break;
      case HasilOtp.kadaluarsa:
        setState(() => _err = 'Kode sudah kedaluwarsa. Kirim ulang kode baru.');
        break;
      case HasilOtp.habisPercobaan:
        setState(() => _err = 'Percobaan habis. Kirim ulang kode baru.');
        break;
    }
    _kode.clear();
  }

  void _kirimUlang() {
    if (Db.i.kirimUlangOtp()) {
      _kode.clear();
      setState(() => _err = null);
      snack(context, 'Kode baru telah dikirim ke email Anda.');
    }
  }

  void _batal() {
    Db.i.batalkanOtp();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final o = Db.i.otpAktif;
    if (o == null) {
      return Scaffold(
        body: Center(
            child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kembali ke halaman masuk'))),
      );
    }
    final tunggu = o.detikTungguKirimUlang;
    final sisa = o.berlakuSampai.difference(DateTime.now());
    final menit = sisa.isNegative ? 0 : sisa.inMinutes;
    final detik = sisa.isNegative ? 0 : sisa.inSeconds % 60;
    return Scaffold(
      body: Column(children: [
        const HeaderBiru(kecil: 'Langkah 2 dari 2', judul: 'Verifikasi Email'),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Kartu(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Masukkan kode verifikasi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                    'Kami mengirim kode 6 digit ke ${Keamanan.samarkanEmail(o.pengguna.email)}. '
                    'Kode berlaku ${menit.toString().padLeft(2, '0')}:${detik.toString().padLeft(2, '0')}.',
                    style: const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 16),
                TextField(
                  controller: _kode,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) {
                    if (_err != null) setState(() => _err = null);
                  },
                  onSubmitted: (_) => _verifikasi(),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: 10),
                  decoration: InputDecoration(
                      counterText: '', hintText: '------', errorText: _err),
                ),
                const SizedBox(height: 14),
                FilledButton(onPressed: _verifikasi, child: const Text('Verifikasi dan masuk')),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: tunggu == 0 ? _kirimUlang : null,
                  child: Text(tunggu == 0
                      ? 'Kirim ulang kode'
                      : 'Kirim ulang kode dalam $tunggu detik'),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF3DC), borderRadius: BorderRadius.circular(12)),
              child: Text(
                  'Pintasan prototipe (belum ada server email): kode Anda ${o.kodeSimulasi}. '
                  'Pada aplikasi nyata kode hanya dikirim ke email dan tidak ditampilkan.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B4A00))),
            ),
            const SizedBox(height: 8),
            Center(
                child: TextButton(
                    onPressed: _batal, child: const Text('Batal dan kembali'))),
          ]),
        ),
      ]),
    );
  }
}
