import '../core/keamanan.dart';

abstract class Pengguna {
  final String idPengguna;
  String nama;
  String email;
  final String _salt; // private (enkapsulasi)
  late final String _hash; // yang disimpan hanya hash, bukan kata sandi asli

  Pengguna(this.idPengguna, this.nama, this.email, String password)
      : _salt = Keamanan.buatSalt() {
    _hash = Keamanan.hash(_salt, password);
  }

  String get peran;
  String get identitas;

  bool cekPassword(String p) => _hash == Keamanan.hash(_salt, p);

  /// Method overriding: tiap subclass punya cara sendiri mencocokkan username
  /// (Email / NIM / NIP).
  bool cocokId(String input) => input.trim().toLowerCase() == email.toLowerCase();

  bool login(String input, String password) =>
      cocokId(input) && cekPassword(password);

  void logout() {}
}

class Mahasiswa extends Pengguna {
  final String nim;
  String prodi;
  Mahasiswa(this.nim, String nama, this.prodi, String password)
      : super(nim, nama, '${nim.toLowerCase()}@student.unsulbar.ac.id',
            password);

  @override
  String get peran => 'mahasiswa';
  @override
  String get identitas => nim;

  @override
  bool cocokId(String input) {
    final i = input.trim().toLowerCase();
    return i == nim.toLowerCase() || i == email.toLowerCase();
  }
}

class Dosen extends Pengguna {
  final String nip;
  Dosen(this.nip, String nama, String email, String password)
      : super(nip, nama, email, password);

  @override
  String get peran => 'dosen';
  @override
  String get identitas => nip;

  @override
  bool cocokId(String input) {
    final i = input.trim().toLowerCase();
    return i == nip.toLowerCase() || i == email.toLowerCase();
  }
}

class AdminAkademik extends Pengguna {
  final String idAdmin;
  AdminAkademik(this.idAdmin, String nama, String email, String password)
      : super(idAdmin, nama, email, password);

  @override
  String get peran => 'admin';
  @override
  String get identitas => idAdmin;
  // memakai cocokId() bawaan: email
}
