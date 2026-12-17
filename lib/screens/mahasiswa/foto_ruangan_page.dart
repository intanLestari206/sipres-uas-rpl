import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/pengguna.dart';
import '../../models/sesi_presensi.dart';
import '../../widgets/komponen.dart';
import 'hasil_page.dart';

/// Langkah setelah QR Code terbaca dan dikonfirmasi:
/// mahasiswa wajib memfoto ruangan kelas / lab tempat belajar,
/// baru kemudian kehadiran dicatat.
class FotoRuanganPage extends StatefulWidget {
  final SesiPresensi sesi;
  const FotoRuanganPage({super.key, required this.sesi});
  @override
  State<FotoRuanganPage> createState() => _FotoRuanganPageState();
}

class _FotoRuanganPageState extends State<FotoRuanganPage> {
  final _picker = ImagePicker();
  Uint8List? _foto;
  bool _membuka = false;

  Future<void> _ambilFoto() async {
    if (_membuka) return;
    setState(() => _membuka = true);
    try {
      final x = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (x != null) {
        final bytes = await x.readAsBytes();
        if (mounted) setState(() => _foto = bytes);
      }
    } catch (_) {
      if (mounted) {
        snack(context,
            'Kamera tidak dapat dibuka. Izinkan akses kamera pada pengaturan ponsel.');
      }
    } finally {
      if (mounted) setState(() => _membuka = false);
    }
  }

  void _kirim() {
    final foto = _foto;
    if (foto == null) {
      snack(context, 'Ambil foto ruangan terlebih dahulu.');
      return;
    }
    final m = Db.i.current as Mahasiswa;
    final hasil = Db.i.catat(m, widget.sesi, foto: foto);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => HasilPage(hasil: hasil, sesi: widget.sesi)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sesi;
    return Scaffold(
      body: Column(children: [
        const HeaderBiru(
            kecil: 'Langkah terakhir', judul: 'Foto Ruangan'),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Kartu(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.kodeMK} ${s.namaMK}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                Text('Pertemuan ${s.pertemuanKe.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 12),
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _foto == null
                        ? Container(
                            color: const Color(0xFFE6ECF6),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined,
                                    size: 44, color: kNavy),
                                SizedBox(height: 8),
                                Text('Belum ada foto',
                                    style: TextStyle(color: Colors.black54)),
                              ],
                            ),
                          )
                        : Image.memory(_foto!,
                            fit: BoxFit.cover, width: double.infinity),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                    'Foto ruangan kelas atau laboratorium tempat Anda belajar saat ini. '
                    'Foto ini menjadi bukti kehadiran dan dapat dilihat oleh dosen.',
                    style: TextStyle(color: Colors.black54, fontSize: 12)),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(children: [
            if (_foto == null)
              FilledButton.icon(
                icon: const Icon(Icons.photo_camera),
                label: Text(_membuka ? 'Membuka kamera...' : 'Ambil foto ruangan'),
                onPressed: _membuka ? null : _ambilFoto,
              )
            else ...[
              FilledButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Kirim presensi'),
                onPressed: _kirim,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Foto ulang'),
                onPressed: _membuka ? null : _ambilFoto,
              ),
            ],
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
              child: const Text('Batal'),
            ),
          ]),
        ),
      ]),
    );
  }
}
