import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/sesi_presensi.dart';
import '../../widgets/komponen.dart';

class SesiAktifPage extends StatefulWidget {
  final SesiPresensi sesi;
  const SesiAktifPage({super.key, required this.sesi});
  @override
  State<SesiAktifPage> createState() => _SesiAktifPageState();
}

class _SesiAktifPageState extends State<SesiAktifPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (widget.sesi.statusAktif &&
          DateTime.now().isAfter(widget.sesi.waktuSelesai)) {
        Db.i.tutup(widget.sesi); // sesi berakhir otomatis -> observer jalan
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _sisa {
    final d = widget.sesi.waktuSelesai.difference(DateTime.now());
    if (d.isNegative) return '00:00';
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _simulasi() {
    final s = widget.sesi;
    final sudah = Db.i.hadirPadaSesi(s.idSesi).map((k) => k.nim).toSet();
    final belum = Db.i.pesertaMK(s.kodeMK).where((n) => !sudah.contains(n));
    if (belum.isEmpty) return snack(context, 'Semua peserta sudah presensi.');
    final m = Db.i.mahasiswa.firstWhere((x) => x.nim == belum.first);
    Db.i.catat(m, s);
  }

  void _tutup() {
    Db.i.tutup(widget.sesi);
    final pesan = Db.i.notifikasi.isEmpty ? 'Sesi ditutup.' : Db.i.notifikasi.last;
    Navigator.pop(context);
    snack(context, 'Sesi ditutup. $pesan');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sesi;
    final hadir = Db.i.hadirPadaSesi(s.idSesi).length;
    final total = Db.i.pesertaMK(s.kodeMK).length;
    return Scaffold(
      body: Column(children: [
        HeaderBiru(
          kecil: 'Sesi Presensi ${s.statusAktif ? 'Aktif' : 'Selesai'}',
          judul: '${s.kodeMK} ${s.namaMK}',
          sub: 'Pertemuan ${s.pertemuanKe.toString().padLeft(2, '0')}',
          tombolKembali: true,
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Kartu(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                if (s.statusAktif)
                  QrImageView(data: s.generateQRCode(), size: 240)
                else
                  const SizedBox(
                      height: 240,
                      child: Center(
                          child: Text('Sesi ditutup. QR Code tidak berlaku lagi.',
                              textAlign: TextAlign.center))),
                const SizedBox(height: 8),
                const Text('Tampilkan QR Code ini kepada mahasiswa',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _stat('Sisa waktu sesi', _sisa, 'berakhir ${jam(s.waktuSelesai)}')),
              const SizedBox(width: 12),
              Expanded(child: _stat('Sudah presensi', '$hadir / $total', 'mahasiswa terdaftar')),
            ]),
            const SizedBox(height: 12),
            if (s.statusAktif)
              TextButton(
                onPressed: _simulasi,
                child: const Text('Pintasan prototipe: tambah 1 mahasiswa hadir'),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: FilledButton(
            onPressed: s.statusAktif ? _tutup : () => Navigator.pop(context),
            child: Text(s.statusAktif ? 'Tutup sesi dan lihat rekap' : 'Kembali'),
          ),
        ),
      ]),
    );
  }

  Widget _stat(String l, String v, String sub) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFE6ECF6), borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          Text(v,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: kNavy)),
          Text(sub, style: const TextStyle(fontSize: 10, color: Colors.black45)),
        ]),
      );
}
