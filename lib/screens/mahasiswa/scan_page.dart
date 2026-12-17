import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/sesi_presensi.dart';
import 'hasil_page.dart';
import 'konfirmasi_page.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _ctrl = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _selesai = false;

  void _proses(String raw) {
    if (_selesai) return;
    _selesai = true;
    final s = SesiPresensi.dariQR(raw);
    final Widget tujuan = s == null
        ? const HasilPage(hasil: HasilScan.tidakDikenali)
        : KonfirmasiPage(sesi: s);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => tujuan),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aktif = Db.i.sesiAktifTerakhir;
    return Scaffold(
      backgroundColor: const Color(0xFF0E1A2B),
      body: Stack(
        children: [
          Positioned.fill(
            child: MobileScanner(
              controller: _ctrl,
              onDetect: (capture) {
                for (final b in capture.barcodes) {
                  if (b.rawValue != null) {
                    _proses(b.rawValue!);
                    break;
                  }
                }
              },
              errorBuilder: (context, error) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Kamera tidak dapat dibuka. Izinkan akses kamera pada pengaturan ponsel, '
                    'atau gunakan tombol simulasi di bawah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ),
          ),
          // bingkai pemindai
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: kAmber, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const Text(
                    'Pindai QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 28,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Arahkan kamera ke QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pastikan QR Code yang ditampilkan dosen berada di dalam bingkai.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  if (aktif != null) ...[
                    TextButton(
                      onPressed: () => _proses(aktif.generateQRCode()),
                      child: const Text(
                        'Pintasan prototipe: anggap QR Code terbaca',
                        style: TextStyle(color: kAmber),
                      ),
                    ),
                  ],
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
