import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/movie.dart';
import '../services/poster_service.dart';
import '../widgets/poster_image.dart';
import '../widgets/rating_stars.dart';
import 'movie_form_screen.dart';

class MovieDetailsScreen extends StatefulWidget {
  final int movieId;

  const MovieDetailsScreen({super.key, required this.movieId});

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  Movie? _movie;
  double _rating = 3;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final movie = await DatabaseHelper.instance.getMovie(widget.movieId);
    if (!mounted) return;
    if (movie == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _movie = movie;
      _rating = movie.rating;
    });
  }

  Future<void> _saveRating(double value) async {
    await DatabaseHelper.instance.updateRating(_movie!.id!, value);
    if (!mounted) return;
    setState(() => _movie = _movie!.copyWith(rating: value));
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Рейтинг оновлено: ${Movie.formatRating(value)}/5'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MovieFormScreen(userId: _movie!.userId, movie: _movie),
      ),
    );
    _load();
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити запис?'),
        content: Text('«${_movie!.title}» буде видалено без можливості відновлення.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await PosterService.deletePoster(_movie!.posterPath);
    await DatabaseHelper.instance.deleteMovie(_movie!.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Запис видалено')),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final m = _movie;
    if (m == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(m.typeLabel),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Редагувати',
            onPressed: _edit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Видалити',
            onPressed: _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: PosterImage(path: m.posterPath, width: 200, height: 290, radius: 14),
          ),
          const SizedBox(height: 20),
          Text(
            m.title,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            m.infoLine,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 20),

          // ---- Блок рейтингу ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RatingStars(rating: _rating, size: 30),
                      const SizedBox(width: 10),
                      Text('${Movie.formatRating(_rating)}/5',
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: _rating,
                    min: 0.5,
                    max: 5,
                    divisions: 9,
                    label: Movie.formatRating(_rating),
                    onChanged: (v) => setState(() => _rating = (v * 2).round() / 2),
                    // зберігаємо в БД, коли користувач відпустив повзунок
                    onChangeEnd: (v) => _saveRating((v * 2).round() / 2),
                  ),
                  const Text('Перетягніть повзунок, щоб змінити оцінку',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text('Опис', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            m.description.isEmpty ? 'Опис відсутній' : m.description,
            style: const TextStyle(fontSize: 15, height: 1.4),
          ),
        ],
      ),
    );
  }
}
