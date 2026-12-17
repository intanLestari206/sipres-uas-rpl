import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../models/pengguna.dart';
import '../../widgets/komponen.dart';
import '../rekap_view.dart';
import 'buat_sesi_tab.dart';

class DosenShell extends StatefulWidget {
  const DosenShell({super.key});
  @override
  State<DosenShell> createState() => _DosenShellState();
}

class _DosenShellState extends State<DosenShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final d = Db.i.current as Dosen;
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.qr_code_2), label: 'Buat sesi'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Rekap'),
        ],
      ),
      body: Column(children: [
        HeaderBiru(
          kecil: 'Dashboard Dosen',
          judul: _tab == 0 ? 'Buat Sesi Presensi' : 'Rekap Presensi',
          sub: 'NIP ${d.nip} \u2022 ${d.nama}',
          tombolKeluar: true,
        ),
        Expanded(
          child: _tab == 0 ? BuatSesiTab(dosen: d) : RekapView(dosen: d),
        ),
      ]),
    );
  }
}
