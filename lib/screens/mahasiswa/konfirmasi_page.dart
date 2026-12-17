import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/pengguna.dart';
import '../../models/sesi_presensi.dart';
import '../../widgets/komponen.dart';
import 'foto_ruangan_page.dart';
import 'hasil_page.dart';
import 'scan_page.dart';

class KonfirmasiPage extends StatelessWidget {
  final SesiPresensi sesi;
  const KonfirmasiPage({super.key, required this.sesi});

  Widget _baris(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(l, style: const TextStyle(color: Colors.black54))),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final mk = Db.i.mataKuliah.where((m) => m.kodeMK == sesi.kodeMK);
    final sks = mk.isEmpty ? '' : ' \u2022 ${mk.first.sks} SKS';
    return Scaffold(
      body: Column(children: [
        const HeaderBiru(kecil: 'QR Code terbaca', judul: 'Konfirmasi Presensi'),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Kartu(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('MATA KULIAH',
                    style: TextStyle(color: Colors.black45, fontSize: 11)),
                Text(sesi.namaMK,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Text('${sesi.kodeMK}$sks',
                    style: const TextStyle(color: Colors.black54, fontSize: 12)),
                const Divider(height: 24),
                _baris('Pertemuan', sesi.pertemuanKe.toString().padLeft(2, '0')),
                _baris('Dosen', sesi.namaDosen),
                _baris('Waktu sesi', '${jam(sesi.waktuMulai)} - ${jam(sesi.waktuSelesai)}'),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF3DC), borderRadius: BorderRadius.circular(12)),
              child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.info_outline, size: 18, color: Color(0xFF9A6B00)),
                SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Pastikan ini mata kuliah dan pertemuan yang sedang Anda ikuti. '
                        'Kehadiran baru tercatat setelah Anda memfoto ruangan kelas/lab dan mengirimnya.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF6B4A00)))),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(children: [
            FilledButton(
              child: const Text('Ya, lanjut foto ruangan'),
              onPressed: () {
                final m = Db.i.current as Mahasiswa;
                // validasi dulu (waktu, KRS, presensi ganda) sebelum minta foto
                final gagal = Db.i.cekSebelumFoto(m, sesi);
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => gagal != null
                            ? HasilPage(hasil: gagal, sesi: sesi)
                            : FotoRuanganPage(sesi: sesi)));
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              child: const Text('Bukan, pindai ulang'),
              onPressed: () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const ScanPage())),
            ),
          ]),
        ),
      ]),
    );
  }
}
