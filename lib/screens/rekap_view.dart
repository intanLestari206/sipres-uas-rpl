import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../data/db.dart';
import '../models/pengguna.dart';
import '../patterns/exporter_factory.dart';
import '../widgets/komponen.dart';

class RekapView extends StatefulWidget {
  final Dosen? dosen; // null = admin, semua mata kuliah
  const RekapView({super.key, this.dosen});
  @override
  State<RekapView> createState() => _RekapViewState();
}

class _RekapViewState extends State<RekapView> {
  String? _kodeMK;
  int? _pt;
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Db.i,
      builder: (context, _) {
        final mkList = widget.dosen == null
            ? Db.i.mataKuliah
            : Db.i.mkDiampu(widget.dosen!);
        final ptList = _kodeMK == null
            ? <int>[]
            : (Db.i.sesi.where((s) => s.kodeMK == _kodeMK).map((s) => s.pertemuanKe).toList()
              ..sort());
        final data = (_kodeMK != null && _pt != null)
            ? Db.i.rekap(_kodeMK!, _pt!)
            : <Map<String, String>>[];
        final hadir = data.where((r) => r['status'] == 'Hadir').length;
        final tidak = data.length - hadir;
        final persen = data.isEmpty ? 0 : (hadir * 100 / data.length).round();
        final tampil = data.where((r) => _filter == 'Semua' || r['status'] == _filter).toList();

        return ListView(padding: const EdgeInsets.all(16), children: [
          Kartu(
            child: Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _kodeMK,
                  decoration: const InputDecoration(labelText: 'Mata kuliah'),
                  items: [
                    for (final m in mkList)
                      DropdownMenuItem(value: m.kodeMK, child: Text(m.namaMK, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() {
                    _kodeMK = v;
                    _pt = null;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 110,
                child: DropdownButtonFormField<int>(
                  value: _pt,
                  decoration: const InputDecoration(labelText: 'Pertemuan'),
                  items: [
                    for (final p in ptList)
                      DropdownMenuItem(value: p, child: Text(p.toString().padLeft(2, '0'))),
                  ],
                  onChanged: (v) => setState(() => _pt = v),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          if (_kodeMK == null || _pt == null)
            const Kartu(
                child: Text(
                    'Pilih mata kuliah dan pertemuan untuk melihat rekap. '
                    'Pertemuan hanya muncul jika sudah ada sesi presensi.',
                    style: TextStyle(color: Colors.black54)))
          else ...[
            Row(children: [
              Expanded(child: _kotak('Hadir', '$hadir', const Color(0xFFDDF1E5), kHijau)),
              const SizedBox(width: 8),
              Expanded(child: _kotak('Tidak hadir', '$tidak', const Color(0xFFFBE0DC), kMerah)),
              const SizedBox(width: 8),
              Expanded(child: _kotak('Persentase', '$persen%', const Color(0xFFE6ECF6), kNavy)),
            ]),
            const SizedBox(height: 14),
            const Text('Daftar kehadiran',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final f in ['Semua', 'Hadir', 'Tidak hadir'])
                ChoiceChip(
                  label: Text(f),
                  selected: _filter == f,
                  selectedColor: kNavy,
                  labelStyle: TextStyle(color: _filter == f ? Colors.white : Colors.black87),
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ]),
            const SizedBox(height: 8),
            Kartu(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(children: [
                for (final r in tampil)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(r['nama']!, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${r['nim']} \u2022 ${r['waktu']}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (_fotoDari(r['nim']!) != null)
                        IconButton(
                          tooltip: 'Lihat foto ruangan',
                          icon: const Icon(Icons.photo_outlined, color: kNavy),
                          onPressed: () => _lihatFoto(context, r['nama']!, _fotoDari(r['nim']!)!),
                        ),
                      Lencana(r['status']!, hijau: r['status'] == 'Hadir'),
                    ]),
                  ),
                if (tampil.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(16), child: Text('Tidak ada data pada filter ini.')),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: () => _unduh(context, 'pdf', data),
                      child: const Text('Unduh PDF'))),
              const SizedBox(width: 10),
              Expanded(
                  child: FilledButton(
                      onPressed: () => _unduh(context, 'excel', data),
                      child: const Text('Unduh Excel'))),
            ]),
          ],
        ]);
      },
    );
  }

  Uint8List? _fotoDari(String nim) {
    if (_kodeMK == null || _pt == null) return null;
    return Db.i.kehadiranDi(_kodeMK!, _pt!, nim)?.foto;
  }

  void _lihatFoto(BuildContext context, String nama, Uint8List foto) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Foto ruangan - $nama', style: const TextStyle(fontSize: 16)),
        content: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(foto, fit: BoxFit.contain),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
    );
  }

  Widget _kotak(String l, String v, Color bg, Color fg) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: TextStyle(fontSize: 11, color: fg)),
          Text(v, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: fg)),
        ]),
      );

  void _unduh(BuildContext context, String format, List<Map<String, String>> data) {
    // Factory memilih exporter; RekapLaporan tidak mengenal kelas konkret.
    final hasil = ExporterFactory.buat(format).ekspor(data);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Ekspor ${format.toUpperCase()}'),
        content: SingleChildScrollView(
            child: Text(hasil, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
    );
  }
}
