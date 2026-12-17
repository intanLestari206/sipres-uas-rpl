import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/pengguna.dart';
import '../../widgets/komponen.dart';
import 'scan_page.dart';

class MahasiswaShell extends StatefulWidget {
  const MahasiswaShell({super.key});
  @override
  State<MahasiswaShell> createState() => _MahasiswaShellState();
}

class _MahasiswaShellState extends State<MahasiswaShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final m = Db.i.current as Mahasiswa;
    return ListenableBuilder(
      listenable: Db.i,
      builder: (context, _) {
        final riwayat = Db.i.riwayat(m.nim);
        return Scaffold(
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'Presensi'),
              NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
            ],
          ),
          body: Column(children: [
            HeaderBiru(
              kecil: 'Halo, Mahasiswa',
              judul: m.nama,
              sub: 'NIM ${m.nim} \u2022 ${m.prodi}',
              tombolKeluar: true,
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (_tab == 0) ...[
                  Kartu(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Presensi kehadiran',
                          style: TextStyle(
                              color: kHijau, fontWeight: FontWeight.w600, fontSize: 12)),
                      const SizedBox(height: 6),
                      const Text('Pindai QR Code dari dosen',
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text(
                          'Mata kuliah dan pertemuan akan ditampilkan setelah QR Code terbaca. '
                          'Periksa dulu, konfirmasi, lalu foto ruangan kelas/lab sebelum kehadiran dicatat.',
                          style: TextStyle(color: Colors.black54, fontSize: 12)),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Pindai QR Code'),
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const ScanPage())),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                ],
                Row(children: [
                  const Expanded(
                      child: Text('Riwayat kehadiran',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                  Text('${riwayat.length} pertemuan',
                      style: const TextStyle(color: Colors.black45, fontSize: 12)),
                ]),
                const SizedBox(height: 8),
                if (riwayat.isEmpty)
                  const Kartu(
                      child: Text(
                          'Belum ada kehadiran tercatat. Pindai QR Code saat perkuliahan dimulai.',
                          style: TextStyle(color: Colors.black54)))
                else
                  for (final k in (_tab == 0 ? riwayat.take(3) : riwayat))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Kartu(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      '${k.namaMK} - Pertemuan ${k.pertemuanKe.toString().padLeft(2, '0')}',
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text('Dipindai pukul ${jam(k.waktuScan)}',
                                      style: const TextStyle(
                                          color: Colors.black54, fontSize: 12)),
                                ]),
                          ),
                          Lencana(k.statusKehadiran),
                        ]),
                      ),
                    ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
