import 'package:flutter/material.dart';

import '../../widgets/komponen.dart';
import '../rekap_view.dart';
import 'data_master_tab.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storage), label: 'Data master'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Rekap'),
        ],
      ),
      body: Column(children: [
        HeaderBiru(
          kecil: 'Admin Akademik',
          judul: _tab == 0 ? 'Data Master' : 'Rekap Presensi',
          tombolKeluar: true,
        ),
        Expanded(child: _tab == 0 ? const DataMasterTab() : const RekapView()),
      ]),
    );
  }
}
