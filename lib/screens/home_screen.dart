import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/movie.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../widgets/poster_image.dart';
import '../widgets/rating_stars.dart';
import 'delete_account_screen.dart';
import 'login_screen.dart';
import 'movie_details_screen.dart';
import 'movie_form_screen.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();

  User? _user;
  List<Movie> _movies = [];
  bool _loading = true;

  SortOption _sort = SortOption.newest;
  String? _typeFilter; // null = усі, 'film', 'series'

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _user = await AuthService.currentUser();
    if (_user == null) {
      _goToLogin();
      return;
    }
    await _loadMovies();
  }

  Future<void> _loadMovies() async {
    final movies = await DatabaseHelper.instance.getMovies(
      userId: _user!.id!,
      type: _typeFilter,
      sort: _sort,
    );
    if (!mounted) return;
    setState(() {
      _movies = movies;
      _loading = false;
    });
  }


  List<Movie> get _filteredMovies {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _movies;
    return _movies
        .where((m) =>
            m.title.toLowerCase().contains(q) ||
            m.description.toLowerCase().contains(q))
        .toList();
  }

  void _goToLogin() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _logout() async {
    await AuthService.logout();
    _goToLogin();
  }

  Future<void> _openAdd() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MovieFormScreen(userId: _user!.id!)),
    );
    _loadMovies();
  }

  Future<void> _openDetails(Movie movie) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MovieDetailsScreen(movieId: movie.id!)),
    );
    _loadMovies();
  }

  @override
  Widget build(BuildContext context) {
    final movies = _filteredMovies;

    return Scaffold(
      appBar: AppBar(
        title: Text(_user == null ? 'Мої фільми' : 'Фільми · ${_user!.username}'),
        actions: [
          PopupMenuButton<SortOption>(
            icon: const Icon(Icons.sort),
            tooltip: 'Сортування',
            initialValue: _sort,
            onSelected: (value) {
              setState(() => _sort = value);
              _loadMovies();
            },
            itemBuilder: (_) => SortOption.values
                .map((s) => PopupMenuItem(value: s, child: Text(s.label)))
                .toList(),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (value) async {
              if (value == 'logout') {
                _logout();
              } else if (value == 'delete') {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DeleteAccountScreen()),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  leading: Icon(Icons.logout),
                  title: Text('Вийти'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_forever, color: Colors.redAccent),
                  title: Text('Видалити акаунт'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Пошук за назвою або описом...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _filterChip('Усі', null),
                const SizedBox(width: 8),
                _filterChip('Фільми', 'film'),
                const SizedBox(width: 8),
                _filterChip('Серіали', 'series'),
                const Spacer(),
                Text('${movies.length} шт.',
                    style: const TextStyle(color: Colors.white60)),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : movies.isEmpty
                    ? _emptyState()
                    : RefreshIndicator(
                        onRefresh: _loadMovies,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                          itemCount: movies.length,
                          itemBuilder: (_, i) => _movieCard(movies[i]),
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _user == null ? null : _openAdd,
        icon: const Icon(Icons.add),
        label: const Text('Додати'),
      ),
    );
  }

  Widget _filterChip(String label, String? type) {
    return ChoiceChip(
      label: Text(label),
      selected: _typeFilter == type,
      onSelected: (_) {
        setState(() => _typeFilter = type);
        _loadMovies();
      },
    );
  }

  Widget _movieCard(Movie m) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(m),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PosterImage(path: m.posterPath, width: 70, height: 100),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.infoLine,
                      style: const TextStyle(color: Colors.white60),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        RatingStars(rating: m.rating),
                        const SizedBox(width: 6),
                        Text('${m.ratingText}/5',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    if (m.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        m.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    final searching = _searchCtrl.text.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(searching ? Icons.search_off : Icons.movie_filter_outlined,
                size: 80, color: Colors.white30),
            const SizedBox(height: 16),
            Text(
              searching
                  ? 'Нічого не знайдено'
                  : 'Список порожній.\nНатисніть «Додати», щоб створити перший запис.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
