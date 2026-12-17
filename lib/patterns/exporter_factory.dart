abstract class LaporanExporter {
  String ekspor(List<Map<String, String>> dataKehadiran);
}

class ExportPDF implements LaporanExporter {
  @override
  String ekspor(List<Map<String, String>> d) {
    final b = StringBuffer('Rekap diekspor ke PDF (${d.length} mahasiswa)\n\n');
    for (final r in d) {
      b.writeln('${r['nim']}  ${r['nama']}  ${r['status']}  ${r['waktu']}');
    }
    return b.toString();
  }
}

class ExportExcel implements LaporanExporter {
  @override
  String ekspor(List<Map<String, String>> d) {
    final b = StringBuffer('NIM,Nama,Status,Waktu\n');
    for (final r in d) {
      b.writeln('${r['nim']},${r['nama']},${r['status']},${r['waktu']}');
    }
    return 'Rekap diekspor ke Excel (${d.length} mahasiswa)\n\n$b';
  }
}

class ExporterFactory {
  static LaporanExporter buat(String format) {
    switch (format.toLowerCase()) {
      case 'pdf':
        return ExportPDF();
      case 'excel':
        return ExportExcel();
      default:
        throw ArgumentError('Format tidak dikenali: $format');
    }
  }
}
