import '../data/db.dart';

abstract class Observer {
  void update(String status, String idSesi);
}

class NotifDosen implements Observer {
  final String email;
  NotifDosen(this.email);
  @override
  void update(String status, String idSesi) => Db.i.notifikasi
      .add('[Notifikasi] ke $email: sesi $idSesi $status');
}

class LogAktivitas implements Observer {
  @override
  void update(String status, String idSesi) => Db.i.log.add(
      '${DateTime.now().toString().substring(0, 19)} | sesi $idSesi | $status');
}

class RekapOtomatis implements Observer {
  @override
  void update(String status, String idSesi) {
    if (status == 'DITUTUP') {
      Db.i.notifikasi.add('[Rekap] rekap kehadiran sesi $idSesi disimpan');
    }
  }
}
