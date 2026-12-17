import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/pengguna.dart';
import '../../models/sesi_presensi.dart';
import '../../widgets/komponen.dart';
import 'scan_page.dart';

class HasilPage extends StatelessWidget {
  final HasilScan hasil;
  final SesiPresensi? sesi;
  const HasilPage({super.key, required this.hasil, this.sesi});

  @override
  Widget build(BuildContext context) {
    final ok = hasil == HasilScan.berhasil;
    late String judul, isi, saran;
    switch (hasil) {
      case HasilScan.berhasil:
        judul = 'Presensi berhasil';
        isi = 'Kehadiran Anda sudah tercatat dan dapat dilihat oleh dosen.';
        saran = '';
        break;
      case HasilScan.sesiBerakhir:
        judul = 'Sesi sudah berakhir';
        isi = 'Waktu sesi presensi ini sudah habis, sehingga kehadiran tidak dapat dicatat.';
        saran = 'Hubungi dosen Anda jika kehadiran masih bisa dicatat.';
        break;
      case HasilScan.tidakDikenali:
        judul = 'QR Code tidak dikenali';
        isi = 'QR Code ini bukan QR Code sesi presensi SIPRES, atau isinya tidak valid.';
        saran = 'Pindai ulang QR Code yang ditampilkan dosen melalui modul SIPRES.';
        break;
      case HasilScan.tidakTerdaftar:
        judul = 'Anda tidak terdaftar';
        isi = 'Anda tidak terdaftar pada mata kuliah dan sesi ini, sehingga kehadiran tidak dicatat.';
        saran = 'Periksa apakah QR Code berasal dari mata kuliah yang benar. '
            'Jika yakin sudah terdaftar, hubungi admin akademik.';
        break;
      case HasilScan.sudahPresensi:
        judul = 'Sudah presensi';
        isi = 'Kehadiran Anda pada sesi ini sudah tercatat sebelumnya, jadi presensi ganda tidak diperlukan.';
        saran = 'Tidak ada yang perlu dilakukan. Riwayat kehadiran dapat dilihat di beranda.';
        break;
    }
    final k = Db.i.current as Mahasiswa;
    final kehadiranIni = sesi == null
        ? null
        : Db.i.kehadiran
            .where((x) => x.idSesi == sesi!.idSesi && x.nim == k.nim)
            .toList();

    return Scaffold(
      body: Column(children: [
        const HeaderBiru(kecil: 'SIPRES', judul: 'Hasil Presensi'),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Kartu(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: (ok ? kHijau : kMerah).withOpacity(0.12),
                  child: Icon(ok ? Icons.check : Icons.close,
                      size: 38, color: ok ? kHijau : kMerah),
                ),
                const SizedBox(height: 14),
                Text(judul,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(isi,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 12),
            if (ok && sesi != null && kehadiranIni != null && kehadiranIni.isNotEmpty)
              Kartu(
                child: Column(children: [
                  _r('Mata kuliah', sesi!.namaMK),
                  _r('Pertemuan', sesi!.pertemuanKe.toString().padLeft(2, '0')),
                  _r('Waktu presensi', jam(kehadiranIni.first.waktuScan)),
                  if (kehadiranIni.first.foto != null)
                    _r('Foto ruangan', 'Terlampir'),
                  Row(children: [
                    const Expanded(
                        child: Text('Status', style: TextStyle(color: Colors.black54))),
                    const Lencana('Hadir'),
                  ]),
                ]),
              )
            else if (!ok)
              Kartu(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Yang dapat dicoba',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(saran,
                      style: const TextStyle(color: Colors.black54, fontSize: 13)),
                ]),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(children: [
            if (!ok && hasil != HasilScan.sudahPresensi) ...[
              FilledButton(
                child: const Text('Pindai ulang'),
                onPressed: () => Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => const ScanPage())),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                  onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                  child: const Text('Kembali ke beranda')),
            ] else
              FilledButton(
                  onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                  child: const Text('Kembali ke beranda')),
          ]),
        ),
      ]),
    );
  }

  Widget _r(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(l, style: const TextStyle(color: Colors.black54))),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}
