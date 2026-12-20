import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// A read-only database that comes with the app: copied out of the bundle
/// once as [fileName] and opened from there, so it works offline. Give the
/// file a new name whenever the asset changes.
Future<Database> openBundled(String asset, String fileName) async {
  if (kIsWeb) {
    // Browser storage: write the bundled bytes once, then reuse them.
    if (!await databaseExists(fileName)) {
      final data = await rootBundle.load(asset);
      await databaseFactory.writeDatabaseBytes(fileName,
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    }
    return openDatabase(fileName, readOnly: true);
  }
  final dir = await getDatabasesPath();
  final path = p.join(dir, fileName);
  if (!await File(path).exists()) {
    await Directory(dir).create(recursive: true);
    final data = await rootBundle.load(asset);
    final tmp = File('$path.tmp');
    await tmp.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true);
    await tmp.rename(path);
  }
  return openDatabase(path, readOnly: true);
}
