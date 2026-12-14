import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/utils/date_utils.dart';

/// Guarda las fotos de progreso dentro de la app (no en la galería).
class PhotoStorage {
  PhotoStorage._();

  static final _picker = ImagePicker();

  /// Abre cámara o galería y copia la imagen a la carpeta de la app.
  /// Devuelve la ruta final o null si se cancela.
  static Future<String?> pick({required bool camera, required String pose}) async {
    final x = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (x == null) return null;
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'progress_photos'));
    if (!await dir.exists()) await dir.create(recursive: true);
    final name =
        '${AppDateUtils.toIso(DateTime.now())}_${pose}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final dest = p.join(dir.path, name);
    await File(x.path).copy(dest);
    return dest;
  }

  static Future<void> delete(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}
