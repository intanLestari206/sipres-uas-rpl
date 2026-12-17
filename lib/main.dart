// SIPRES - Sistem Presensi Mahasiswa Berbasis QR Code
// Prodi Informatika, Universitas Sulawesi Barat
//
// Struktur folder:
//   core/      tema + KonfigurasiSIPRES (Singleton)
//   models/    Pengguna (+Mahasiswa, Dosen, AdminAkademik), MataKuliah, Kehadiran, SesiPresensi
//   patterns/  Observer, ExporterFactory (Factory)
//   data/      Db (pengganti basis data/ERD, in-memory)
//   widgets/   komponen UI bersama
//   screens/   halaman: login, mahasiswa, dosen, admin, rekap

import 'package:flutter/material.dart';

import 'app.dart';

void main() => runApp(const SipresApp());
