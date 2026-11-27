/// Модель запису про фільм або серіал (таблиця movies).
class Movie {
  final int? id;
  final int userId;
  final String title;
  final String type; // 'film' або 'series'
  final int? year;
  final int? seasons;
  final String description;
  final String? posterPath; // шлях до файлу постера на пристрої
  final double rating; // оцінка від 0.5 до 5 з кроком 0.5
  final String createdAt;

  Movie({
    this.id,
    required this.userId,
    required this.title,
    required this.type,
    this.year,
    this.seasons,
    required this.description,
    this.posterPath,
    required this.rating,
    required this.createdAt,
  });

  bool get isSeries => type == 'series';
  String get typeLabel => isSeries ? 'Серіал' : 'Фільм';

  String get ratingText => formatRating(rating);

  String get infoLine {
    final parts = <String>[typeLabel];
    if (year != null) parts.add('$year');
    if (isSeries && seasons != null) parts.add(seasonsLabel(seasons!));
    return parts.join(' · ');
  }

  static String formatRating(double value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toString().replaceAll('.', ',');
  }

  static String seasonsLabel(int n) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return '$n сезон';
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return '$n сезони';
    return '$n сезонів';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'type': type,
      'year': year,
      'seasons': seasons,
      'description': description,
      'poster_path': posterPath,
      'rating': rating,
      'created_at': createdAt,
    };
  }

  factory Movie.fromMap(Map<String, dynamic> map) {
    return Movie(
      id: map['id'] as int,
      userId: map['user_id'] as int,
      title: map['title'] as String,
      type: map['type'] as String,
      year: map['year'] as int?,
      seasons: map['seasons'] as int?,
      description: (map['description'] as String?) ?? '',
      posterPath: map['poster_path'] as String?,
      rating: (map['rating'] as num).toDouble(),
      createdAt: map['created_at'] as String,
    );
  }

  Movie copyWith({
    String? title,
    String? type,
    int? year,
    int? seasons,
    String? description,
    String? posterPath,
    double? rating,
  }) {
    return Movie(
      id: id,
      userId: userId,
      title: title ?? this.title,
      type: type ?? this.type,
      year: year ?? this.year,
      seasons: seasons ?? this.seasons,
      description: description ?? this.description,
      posterPath: posterPath ?? this.posterPath,
      rating: rating ?? this.rating,
      createdAt: createdAt,
    );
  }
}

/// Варіанти сортування списку.
enum SortOption {
  newest('Спочатку нові', 'created_at DESC'),
  titleAsc('За назвою (А–Я)', 'title COLLATE NOCASE ASC'),
  ratingDesc('Рейтинг: від високого', 'rating DESC, title ASC'),
  ratingAsc('Рейтинг: від низького', 'rating ASC, title ASC'),
  yearDesc('За роком (новіші)', 'year DESC, title ASC');

  const SortOption(this.label, this.orderBy);
  final String label;
  final String orderBy; // частина SQL-запиту ORDER BY
}
