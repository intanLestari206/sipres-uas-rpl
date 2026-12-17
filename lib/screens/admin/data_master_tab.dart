import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/mata_kuliah.dart';
import '../../models/pengguna.dart';
import '../../widgets/komponen.dart';

class DataMasterTab extends StatefulWidget {
  const DataMasterTab({super.key});
  @override
  State<DataMasterTab> createState() => _DataMasterTabState();
}

class _DataMasterTabState extends State<DataMasterTab> {
  int _jenis = 0; // 0 mahasiswa, 1 dosen, 2 mata kuliah
  String _cari = '';

  // dialog tambah / ubah
  Future<void> _form({Object? item}) async {
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    final c3 = TextEditingController();
    String l1 = '', l2 = '', l3 = '';
    final edit = item != null;

    if (_jenis == 0) {
      l1 = 'NIM';
      l2 = 'Nama';
      l3 = 'Program studi';
      if (item is Mahasiswa) {
        c1.text = item.nim;
        c2.text = item.nama;
        c3.text = item.prodi;
      } else {
        c3.text = 'Informatika';
      }
    } else if (_jenis == 1) {
      l1 = 'NIP';
      l2 = 'Nama';
      l3 = 'Email';
      if (item is Dosen) {
        c1.text = item.nip;
        c2.text = item.nama;
        c3.text = item.email;
      }
    } else {
      l1 = 'Kode mata kuliah';
      l2 = 'Nama mata kuliah';
      l3 = 'SKS';
      if (item is MataKuliah) {
        c1.text = item.kodeMK;
        c2.text = item.namaMK;
        c3.text = item.sks.toString();
      } else {
        c3.text = '3';
      }
    }

    String? galat;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(edit ? 'Ubah data' : 'Tambah data'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: c1,
                  enabled: !edit, // kunci utama tidak diubah
                  decoration: InputDecoration(labelText: l1)),
              const SizedBox(height: 10),
              TextField(controller: c2, decoration: InputDecoration(labelText: l2)),
              const SizedBox(height: 10),
              TextField(
                  controller: c3,
                  enabled: !(edit && _jenis == 1), // email dosen tetap
                  keyboardType: _jenis == 2 ? TextInputType.number : TextInputType.text,
                  decoration: InputDecoration(labelText: l3)),
              if (galat != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(galat!, style: const TextStyle(color: kMerah, fontSize: 12)),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
              onPressed: () {
                final a = c1.text.trim(), b = c2.text.trim(), c = c3.text.trim();
                if (a.isEmpty || b.isEmpty || c.isEmpty) {
                  setD(() => galat = 'Semua kolom wajib diisi.');
                  return;
                }
                String? hasil;
                if (edit) {
                  if (item is Mahasiswa) {
                    item.nama = b;
                    item.prodi = c;
                  } else if (item is Dosen) {
                    item.nama = b;
                  } else if (item is MataKuliah) {
                    item.namaMK = b;
                    item.sks = int.tryParse(c) ?? item.sks;
                  }
                  Db.i.perbarui();
                } else if (_jenis == 0) {
                  hasil = Db.i.tambahMahasiswa(a, b, c);
                } else if (_jenis == 1) {
                  hasil = Db.i.tambahDosen(a, b, c);
                } else {
                  final sks = int.tryParse(c);
                  hasil = sks == null ? 'SKS harus berupa angka.' : Db.i.tambahMK(a, b, sks);
                }
                if (hasil != null) {
                  setD(() => galat = hasil);
                } else {
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _hapus(Object item, String nama) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus data?'),
        content: Text('$nama akan dihapus dari data master.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus', style: TextStyle(color: kMerah))),
        ],
      ),
    );
    if (ya != true) return;
    if (item is Mahasiswa) Db.i.hapusMahasiswa(item);
    if (item is Dosen) Db.i.hapusDosen(item);
    if (item is MataKuliah) Db.i.hapusMK(item);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Db.i,
      builder: (context, _) {
        final q = _cari.toLowerCase();
        final List<(Object, String, String)> baris = [];
        if (_jenis == 0) {
          for (final m in Db.i.mahasiswa) {
            if (m.nama.toLowerCase().contains(q) || m.nim.toLowerCase().contains(q)) {
              baris.add((m, m.nama, '${m.nim} \u2022 ${m.prodi}'));
            }
          }
        } else if (_jenis == 1) {
          for (final d in Db.i.dosen) {
            if (d.nama.toLowerCase().contains(q) || d.nip.contains(q)) {
              baris.add((d, d.nama, 'NIP ${d.nip}'));
            }
          }
        } else {
          for (final k in Db.i.mataKuliah) {
            if (k.namaMK.toLowerCase().contains(q) || k.kodeMK.toLowerCase().contains(q)) {
              baris.add((k, k.namaMK, '${k.kodeMK} \u2022 ${k.sks} SKS'));
            }
          }
        }

        return ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Mahasiswa')),
              ButtonSegment(value: 1, label: Text('Dosen')),
              ButtonSegment(value: 2, label: Text('Mata Kuliah')),
            ],
            selected: {_jenis},
            onSelectionChanged: (s) => setState(() {
              _jenis = s.first;
              _cari = '';
            }),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _cari = v),
                decoration: const InputDecoration(
                    hintText: 'Cari nama atau kode',
                    prefixIcon: Icon(Icons.search),
                    isDense: true),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: kAmber,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(100, 48)),
              onPressed: () => _form(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            ),
          ]),
          const SizedBox(height: 12),
          Kartu(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(children: [
              for (final b in baris)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(b.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(b.$3),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        icon: const Icon(Icons.edit_outlined, color: kNavy),
                        onPressed: () => _form(item: b.$1)),
                    IconButton(
                        icon: const Icon(Icons.delete_outline, color: kMerah),
                        onPressed: () => _hapus(b.$1, b.$2)),
                  ]),
                ),
              if (baris.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Data tidak ditemukan. Ubah kata kunci atau tekan Tambah.')),
            ]),
          ),
          const SizedBox(height: 8),
          const Text('Setiap perubahan divalidasi sebelum disimpan. NIM, NIP, email, atau kode yang sudah terdaftar akan ditolak.',
              style: TextStyle(color: Colors.black45, fontSize: 11)),
        ]);
      },
    );
  }
}
