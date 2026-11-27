import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';


class PosterService {
  static final ImagePicker _picker = ImagePicker();


  static Future<String?> pickPoster(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 1000,
      imageQuality: 85,
    );
    if (picked == null) return null;

    // копіюємо фото в папку застосунку, щоб воно не зникло з кешу
    final dir = await getApplicationDocumentsDirectory();
    final postersDir = Directory(p.join(dir.path, 'posters'));
    if (!await postersDir.exists()) {
      await postersDir.create(recursive: true);
    }
    final fileName =
        'poster_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}';
    final saved = await File(picked.path).copy(p.join(postersDir.path, fileName));
    return saved.path;
  }

  static Future<void> deletePoster(String? path) async {
    if (path == null) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
