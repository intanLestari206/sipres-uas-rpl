import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/mata_kuliah.dart';
import '../../models/pengguna.dart';
import '../../widgets/komponen.dart';

/// Presensi manual untuk pembelajaran ONLINE.
/// Dosen menandai sendiri mahasiswa yang hadir (tanpa QR Code dan tanpa foto).
/// Sesi baru dibuat saat dosen menyimpan, sehingga keluar tanpa menyimpan
/// tidak "menghabiskan" nomor pertemuan.
class AbsenManualPage extends StatefulWidget {
  final Dosen dosen;
  final MataKuliah mk;
  final int pertemuanKe;
  const AbsenManualPage({
    super.key,
    required this.dosen,
    required this.mk,
    required this.pertemuanKe,
  });
  @override
  State<AbsenManualPage> createState() => _AbsenManualPageState();
}

class _AbsenManualPageState extends State<AbsenManualPage> {
  final Set<String> _hadir = {};

  void _simpan() {
    final now = DateTime.now();
    final sesi = Db.i.buatSesi(
      dosen: widget.dosen,
      mk: widget.mk,
      pertemuanKe: widget.pertemuanKe,
      mulai: now,
      selesai: now,
      online: true,
    );
    Db.i.simpanManual(sesi, _hadir);
    Db.i.tutup(sesi); // sesi online langsung selesai -> observer berjalan
    final total = Db.i.pesertaMK(widget.mk.kodeMK).length;
    Navigator.pop(context);
    snack(context,
        'Presensi online tersimpan: ${_hadir.length} dari $total mahasiswa hadir.');
  }

  @override
  Widget build(BuildContext context) {
    final peserta = Db.i.pesertaMK(widget.mk.kodeMK);
    final semuaHadir = peserta.isNotEmpty && _hadir.length == peserta.length;
    return Scaffold(
      body: Column(children: [
        HeaderBiru(
          kecil: 'Presensi Online (Manual)',
          judul: '${widget.mk.kodeMK} ${widget.mk.namaMK}',
          sub: 'Pertemuan ${widget.pertemuanKe.toString().padLeft(2, '0')}',
          tombolKembali: true,
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              Expanded(
                child: Text('${_hadir.length} / ${peserta.length} hadir',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 18, color: kNavy)),
              ),
              TextButton(
                onPressed: () => setState(() {
                  if (semuaHadir) {
                    _hadir.clear();
                  } else {
                    _hadir.addAll(peserta);
                  }
                }),
                child: Text(semuaHadir ? 'Kosongkan semua' : 'Tandai semua hadir'),
              ),
            ]),
            const SizedBox(height: 6),
            Kartu(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(children: [
                for (final nim in peserta)
                  CheckboxListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    dense: true,
                    activeColor: kHijau,
                    value: _hadir.contains(nim),
                    onChanged: (v) => setState(() {
                      if (v == true) {
                        _hadir.add(nim);
                      } else {
                        _hadir.remove(nim);
                      }
                    }),
                    title: Text(Db.i.namaMhs(nim),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(nim),
                  ),
                if (peserta.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Belum ada mahasiswa terdaftar pada mata kuliah ini.')),
              ]),
            ),
            const SizedBox(height: 10),
            const Text(
                'Centang mahasiswa yang hadir. Yang tidak dicentang dicatat tidak hadir.',
                style: TextStyle(color: Colors.black45, fontSize: 11)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: FilledButton(
            onPressed: peserta.isEmpty ? null : _simpan,
            child: const Text('Simpan presensi'),
          ),
        ),
      ]),
    );
  }
}
