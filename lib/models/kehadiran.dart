import 'dart:typed_data';

class Kehadiran {
  final String idKehadiran;
  final String idSesi;
  final String nim;
  final DateTime waktuScan;
  final String statusKehadiran;
  // info tambahan agar riwayat tetap tampil walau sesi dibuat di perangkat lain
  final String kodeMK;
  final String namaMK;
  final int pertemuanKe;
  // foto ruangan (kelas/lab) yang diambil mahasiswa setelah scan QR
  final Uint8List? foto;
  // 'QR' (offline, scan sendiri) atau 'Manual' (dicatat dosen, pembelajaran online)
  final String metode;

  Kehadiran({
    required this.idKehadiran,
    required this.idSesi,
    required this.nim,
    required this.waktuScan,
    required this.statusKehadiran,
    required this.kodeMK,
    required this.namaMK,
    required this.pertemuanKe,
    this.foto,
    this.metode = 'QR',
  });
}
