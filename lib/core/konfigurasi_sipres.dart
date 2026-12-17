class KonfigurasiSIPRES {
  static final KonfigurasiSIPRES _instance = KonfigurasiSIPRES._();
  KonfigurasiSIPRES._();
  static KonfigurasiSIPRES getInstance() => _instance;

  final Map<String, dynamic> _data = {
    'namaAplikasi': 'SIPRES',
    'durasiSesiMenit': 15,
    'jumlahPertemuan': 16,
    'passwordDefault': '123456',
    // --- keamanan ---
    'domainMahasiswa': 'student.unsulbar.ac.id',
    'domainStaf': 'unsulbar.ac.id',
    'otpMenitBerlaku': 5,
    'otpMaksPercobaan': 3,
    'otpKirimUlangDetik': 30,
    'loginMaksGagal': 5,
    'loginKunciDetik': 60,
  };

  dynamic get(String kunci) => _data[kunci];
}
