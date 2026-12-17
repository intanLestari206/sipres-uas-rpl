import 'package:flutter/material.dart';

import '../../core/konfigurasi_sipres.dart';
import '../../core/tema.dart';
import '../../data/db.dart';
import '../../models/mata_kuliah.dart';
import '../../models/pengguna.dart';
import '../../widgets/komponen.dart';
import 'absen_manual_page.dart';
import 'sesi_aktif_page.dart';

class BuatSesiTab extends StatefulWidget {
  final Dosen dosen;
  const BuatSesiTab({super.key, required this.dosen});
  @override
  State<BuatSesiTab> createState() => _BuatSesiTabState();
}

class _BuatSesiTabState extends State<BuatSesiTab> {
  bool _online = false; // false = offline (QR), true = online (manual)
  MataKuliah? _mk;
  int? _pt;
  late TimeOfDay _mulai;
  late TimeOfDay _selesai;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final durasi = KonfigurasiSIPRES.getInstance().get('durasiSesiMenit') as int;
    final akhir = now.add(Duration(minutes: durasi));
    _mulai = TimeOfDay(hour: now.hour, minute: now.minute);
    _selesai = TimeOfDay(hour: akhir.hour, minute: akhir.minute);
  }

  DateTime _jadi(TimeOfDay t) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day, t.hour, t.minute);
  }

  Future<void> _pilihJam(bool mulai) async {
    final t = await showTimePicker(
        context: context, initialTime: mulai ? _mulai : _selesai);
    if (t != null) setState(() => mulai ? _mulai = t : _selesai = t);
  }

  void _buat() {
    if (_mk == null) return snack(context, 'Pilih mata kuliah terlebih dahulu.');
    if (_pt == null) return snack(context, 'Pilih pertemuan terlebih dahulu.');
    if (_online) {
      // Online: tidak ada QR Code. Dosen mengabsen mahasiswa secara manual.
      final mk = _mk!, pt = _pt!;
      setState(() => _pt = null);
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => AbsenManualPage(
                  dosen: widget.dosen, mk: mk, pertemuanKe: pt)));
      return;
    }
    final m = _jadi(_mulai), s = _jadi(_selesai);
    if (!s.isAfter(m)) {
      return snack(context, 'Waktu selesai harus setelah waktu mulai.');
    }
    final sesi = Db.i.buatSesi(
        dosen: widget.dosen, mk: _mk!, pertemuanKe: _pt!, mulai: m, selesai: s);
    setState(() => _pt = null);
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => SesiAktifPage(sesi: sesi)));
  }

  @override
  Widget build(BuildContext context) {
    final daftarMK = Db.i.mkDiampu(widget.dosen);
    final jmlPertemuan =
        KonfigurasiSIPRES.getInstance().get('jumlahPertemuan') as int;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Kartu(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('1. Mode pembelajaran',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.meeting_room_outlined),
                  label: Text('Offline')),
              ButtonSegment(
                  value: true,
                  icon: Icon(Icons.videocam_outlined),
                  label: Text('Online')),
            ],
            selected: {_online},
            onSelectionChanged: (v) => setState(() => _online = v.first),
          ),
          const SizedBox(height: 6),
          Text(
              _online
                  ? 'Online: tidak memakai QR Code. Anda mengabsen mahasiswa secara manual.'
                  : 'Offline (tatap muka): mahasiswa presensi dengan memindai QR Code dan memfoto ruangan.',
              style: const TextStyle(color: Colors.black54, fontSize: 12)),
          const SizedBox(height: 16),
          Row(children: [
            const Expanded(
                child: Text('2. Pilih mata kuliah yang diampu',
                    style: TextStyle(fontWeight: FontWeight.w700))),
            Text('${daftarMK.length} mata kuliah',
                style: const TextStyle(color: Colors.black45, fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          for (final mk in daftarMK)
            RadioListTile<MataKuliah>(
              value: mk,
              groupValue: _mk,
              onChanged: (v) => setState(() {
                _mk = v;
                _pt = null;
              }),
              title: Text(mk.namaMK),
              subtitle: Text('${mk.kodeMK} \u2022 ${mk.sks} SKS'),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          const SizedBox(height: 10),
          const Text('3. Pertemuan ke', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            value: _pt,
            hint: const Text('Pilih pertemuan'),
            items: [
              for (var i = 1; i <= jmlPertemuan; i++)
                DropdownMenuItem(
                  value: i,
                  enabled: _mk == null || !Db.i.pertemuanSudahAda(_mk!.kodeMK, i),
                  child: Text(
                    'Pertemuan ${i.toString().padLeft(2, '0')}'
                    '${_mk != null && Db.i.pertemuanSudahAda(_mk!.kodeMK, i) ? ' (sudah ada sesi)' : ''}',
                    style: TextStyle(
                        color: _mk != null && Db.i.pertemuanSudahAda(_mk!.kodeMK, i)
                            ? Colors.black38
                            : Colors.black87),
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _pt = v),
          ),
          const SizedBox(height: 16),
          if (!_online) ...[
            const Text('4. Waktu sesi',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text('Mulai ${_mulai.format(context)}'),
                  onPressed: () => _pilihJam(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text('Selesai ${_selesai.format(context)}'),
                  onPressed: () => _pilihJam(false),
                ),
              ),
            ]),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
              icon: Icon(_online ? Icons.fact_check_outlined : Icons.qr_code_2),
              onPressed: _buat,
              label: Text(_online ? 'Mulai absen manual' : 'Buat QR Code')),
          const SizedBox(height: 10),
          Text(
              _online
                  ? 'Pertemuan yang sudah memiliki sesi tidak bisa dipilih lagi.'
                  : 'Pertemuan yang sudah memiliki sesi tidak bisa dipilih lagi. '
                      'QR Code hanya berlaku selama waktu sesi.',
              style: const TextStyle(color: Colors.black45, fontSize: 11)),
        ]),
      ),
    ]);
  }
}
