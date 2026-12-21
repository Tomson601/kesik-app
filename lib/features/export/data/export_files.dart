import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// A file to export: [name] with [content].
class ExportFile {
  const ExportFile(this.name, this.content, {this.bom = false});

  final String name;
  final String content;

  /// UTF-8 byte order mark, so Excel reads Polish letters in CSV files.
  final bool bom;
}

/// Writes export files and hands them to the system; picks a file to
/// import. An interface so the screens can be tested without plugins.
abstract interface class ExportFiles {
  /// Shares [files] with the system share sheet (mail, Drive, messenger,
  /// "save to files"). False when the user closed it without picking.
  Future<bool> share(List<ExportFile> files, {required String subject});

  /// Text of a file picked by the user, or null when cancelled.
  Future<String?> pickText();
}

class PlatformExportFiles implements ExportFiles {
  @override
  Future<bool> share(List<ExportFile> files, {required String subject}) async {
    final dir = Directory(
      p.join((await getTemporaryDirectory()).path, 'export'),
    );
    if (dir.existsSync()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final paths = <XFile>[];
    for (final f in files) {
      final file = File(p.join(dir.path, f.name));
      final bytes = utf8.encode(f.content);
      await file.writeAsBytes([
        if (f.bom) ...[0xEF, 0xBB, 0xBF],
        ...bytes,
      ], flush: true);
      paths.add(XFile(file.path));
    }
    final result = await SharePlus.instance.share(
      ShareParams(files: paths, subject: subject),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<String?> pickText() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    final bytes = await file.xFile.readAsBytes();
    return utf8.decode(bytes, allowMalformed: true);
  }
}
