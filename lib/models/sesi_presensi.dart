import 'dart:convert';

import '../patterns/observer.dart';

class SesiPresensi {
  final String idSesi;
  final String kodeMK;
  final String namaMK;
  final int pertemuanKe;
  final String nip;
  final String namaDosen;
  final DateTime waktuMulai;
  final DateTime waktuSelesai;
  final String qrCodeToken;
  // false = tatap muka (presensi QR), true = daring (presensi manual oleh dosen)
  final bool online;
  bool statusAktif = true;
  final List<Observer> _observers = [];

  SesiPresensi({
    required this.idSesi,
    required this.kodeMK,
    required this.namaMK,
    required this.pertemuanKe,
    required this.nip,
    required this.namaDosen,
    required this.waktuMulai,
    required this.waktuSelesai,
    required this.qrCodeToken,
    this.online = false,
  });

  void tambahObserver(Observer o) => _observers.add(o);
  void hapusObserver(Observer o) => _observers.remove(o);

  void tutupSesi() {
    if (!statusAktif) return;
    statusAktif = false;
    _notifikasi('DITUTUP');
  }

  void _notifikasi(String status) {
    for (final o in _observers) {
      o.update(status, idSesi);
    }
  }

  bool validasiWaktu() {
    final now = DateTime.now();
    return statusAktif &&
        !now.isBefore(waktuMulai) &&
        !now.isAfter(waktuSelesai);
  }

  /// Isi QR Code. Format hanya didefinisikan di sini (modul QR Code).
  String generateQRCode() => jsonEncode({
        'app': 'SIPRES',
        'id': idSesi,
        'mk': kodeMK,
        'nmk': namaMK,
        'pt': pertemuanKe,
        'nip': nip,
        'dsn': namaDosen,
        'mul': waktuMulai.millisecondsSinceEpoch,
        'sel': waktuSelesai.millisecondsSinceEpoch,
        'tok': qrCodeToken,
      });

  static SesiPresensi? dariQR(String raw) {
    try {
      final m = jsonDecode(raw);
      if (m is! Map || m['app'] != 'SIPRES') return null;
      return SesiPresensi(
        idSesi: m['id'] as String,
        kodeMK: m['mk'] as String,
        namaMK: m['nmk'] as String,
        pertemuanKe: m['pt'] as int,
        nip: m['nip'] as String,
        namaDosen: m['dsn'] as String,
        waktuMulai: DateTime.fromMillisecondsSinceEpoch(m['mul'] as int),
        waktuSelesai: DateTime.fromMillisecondsSinceEpoch(m['sel'] as int),
        qrCodeToken: m['tok'] as String,
      );
    } catch (_) {
      return null;
    }
  }
}
