import 'dart:io';
import 'dart:typed_data';

Future<Uint8List?> readLocalFileBytes(String path) => File(path).readAsBytes();

Future<bool> localFileExists(String path) => File(path).exists();

Future<void> deleteLocalFile(String path) async {
  final file = File(path);
  try {
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    if (await file.exists()) rethrow;
  }
}
