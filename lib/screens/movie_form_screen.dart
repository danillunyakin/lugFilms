import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../db/database_helper.dart';
import '../models/movie.dart';
import '../services/poster_service.dart';
import '../widgets/poster_image.dart';
import '../widgets/rating_stars.dart';

class MovieFormScreen extends StatefulWidget {
  final int userId;
  final Movie? movie;

  const MovieFormScreen({super.key, required this.userId, this.movie});

  @override
  State<MovieFormScreen> createState() => _MovieFormScreenState();
}

class _MovieFormScreenState extends State<MovieFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _seasonsCtrl;
  late final TextEditingController _descCtrl;

  String _type = 'film';
  double _rating = 3;
  String? _posterPath;
  bool _saving = false;

  bool get _isEdit => widget.movie != null;

  @override
  void initState() {
    super.initState();
    final m = widget.movie;
    _titleCtrl = TextEditingController(text: m?.title ?? '');
    _yearCtrl = TextEditingController(text: m?.year?.toString() ?? '');
    _seasonsCtrl = TextEditingController(text: m?.seasons?.toString() ?? '');
    _descCtrl = TextEditingController(text: m?.description ?? '');
    if (m != null) {
      _type = m.type;
      _rating = m.rating;
      _posterPath = m.posterPath;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _yearCtrl.dispose();
    _seasonsCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _choosePoster() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Вибрати з галереї'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Зробити фото'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            if (_posterPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Прибрати постер'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _posterPath = null);
                },
              ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final path = await PosterService.pickPoster(source);
      if (path != null) setState(() => _posterPath = path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося завантажити фото: $e')),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final db = DatabaseHelper.instance;
    final year = int.tryParse(_yearCtrl.text.trim());
    final seasons = _type == 'series' ? int.tryParse(_seasonsCtrl.text.trim()) : null;

    if (_isEdit) {
      final old = widget.movie!;
      // якщо постер змінили або прибрали — видаляємо старий файл
      if (old.posterPath != null && old.posterPath != _posterPath) {
        await PosterService.deletePoster(old.posterPath);
      }
      final updated = Movie(
        id: old.id,
        userId: old.userId,
        title: _titleCtrl.text.trim(),
        type: _type,
        year: year,
        seasons: seasons,
        description: _descCtrl.text.trim(),
        posterPath: _posterPath,
        rating: _rating,
        createdAt: old.createdAt,
      );
      await db.updateMovie(updated);
    } else {
      await db.insertMovie(Movie(
        userId: widget.userId,
        title: _titleCtrl.text.trim(),
        type: _type,
        year: year,
        seasons: seasons,
        description: _descCtrl.text.trim(),
        posterPath: _posterPath,
        rating: _rating,
        createdAt: DateTime.now().toIso8601String(),
      ));
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Зміни збережено' : 'Запис додано')),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Редагування' : 'Новий запис'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---- Постер ----
            Center(
              child: GestureDetector(
                onTap: _choosePoster,
                child: Stack(
                  children: [
                    PosterImage(
                      path: _posterPath,
                      width: 160,
                      height: 230,
                      radius: 12,
                    ),
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Icon(
                          Icons.add_a_photo,
                          size: 20,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text('Натисніть, щоб додати постер',
                  style: TextStyle(color: Colors.white54, fontSize: 12)),
            ),
            const SizedBox(height: 20),

            // ---- Тип ----
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                    value: 'film', label: Text('Фільм'), icon: Icon(Icons.movie)),
                ButtonSegment(
                    value: 'series', label: Text('Серіал'), icon: Icon(Icons.tv)),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),

            // ---- Назва ----
            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Назва *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Введіть назву' : null,
            ),
            const SizedBox(height: 16),

            // ---- Рік ----
            TextFormField(
              controller: _yearCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4, // рік — максимум 4 символи
              inputFormatters: [FilteringTextInputFormatter.digitsOnly], // тільки цифри
              decoration: const InputDecoration(
                labelText: 'Рік виходу',
                counterText: '', // ховаємо лічильник 0/4
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null; // необов'язкове
                final year = int.tryParse(v.trim());
                if (year == null || year < 1880 || year > DateTime.now().year + 5) {
                  return 'Некоректний рік';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            if (_type == 'series') ...[
              TextFormField(
                controller: _seasonsCtrl,
                keyboardType: TextInputType.number,
                maxLength: 3,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Кількість сезонів *',
                  counterText: '',
                ),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n < 1) return 'Вкажіть кількість сезонів';
                  return null;
                },
              ),
              const SizedBox(height: 16),
            ],

            // ---- Опис ----
            TextFormField(
              controller: _descCtrl,
              maxLines: 5,
              minLines: 3,
              maxLength: 256, // опис — максимум 256 символів
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Опис / враження',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),

            // ---- Рейтинг ----
            Row(
              children: [
                Text('Моя оцінка: ${Movie.formatRating(_rating)} / 5',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(width: 10),
                RatingStars(rating: _rating, size: 22),
              ],
            ),
            Slider(
              value: _rating,
              min: 0.5,
              max: 5,
              divisions: 9,
              label: Movie.formatRating(_rating),
              onChanged: (v) => setState(() => _rating = (v * 2).round() / 2),
            ),
            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_isEdit ? 'Зберегти зміни' : 'Додати запис'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
