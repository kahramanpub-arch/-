import 'dart:typed_data';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';

import '../app_state.dart';
import '../models.dart';
import 'doc_model.dart';
import 'docx_export.dart';
import 'pdf_export.dart';
import 'text_util.dart';

class ExportService {
  static Future<Uint8List> pdf(Fatwa f, Profile p) async =>
      renderPdf(await buildFatwaBlocks(f, p));

  static Future<Uint8List> docx(Fatwa f, Profile p) async =>
      renderDocx(await buildFatwaBlocks(f, p));

  static String _fileName(String ext) {
    final n = DateTime.now();
    return 'fatwa_${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}.$ext';
  }

  /// ফাইল তৈরি করে ফোনের "Save as" ডায়ালগ দিয়ে সংরক্ষণ করায়।
  /// সংরক্ষিত হলে পাথ/URI ফেরত দেয়; বাতিল করলে null।
  static Future<String?> exportAndSave(Fatwa f, {required bool pdf}) async {
    final p = AppState.instance.profile;
    final bytes = pdf ? await ExportService.pdf(f, p) : await ExportService.docx(f, p);
    return FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        data: bytes,
        fileName: _fileName(pdf ? 'pdf' : 'docx'),
      ),
    );
  }
}
