import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'widgets/filmes_grid.dart';
import 'screens/filme_detalhes.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Filmes',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<Map<String, dynamic>> _filmes = [];
  final ScrollController _controller = ScrollController();
  bool _isLoading = false;
  int _page = 1;
  int _currentIndex = 0;
  final Map<int, Map<String, dynamic>> _favorites = {};
  Map<int, String> _genreMap = {};

  @override
  void initState() {
    super.initState();
    _loadFavoritesFromPrefs().then((_) {
      fetchGenres().then((map) {
        setState(() => _genreMap = map);
        _loadMore();
      });
    });
    _controller.addListener(() {
      if (_controller.position.pixels > _controller.position.maxScrollExtent - 300 && !_isLoading) {
        _loadMore();
      }
    });
  }

  Future<void> _loadMore() async {
    setState(() => _isLoading = true);
    final newItems = await fetchFilmes(page: _page, pageSize: 20);
    setState(() {
      _filmes.addAll(newItems);
      _page++;
      _isLoading = false;
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _filmes.clear();
      _page = 1;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final favoritesList = _favorites.values.toList();

    Widget body;
    if (_currentIndex == 0) {
      if (!_isLoading && _filmes.isEmpty) {
        body = Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Nenhum filme carregado', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text(TMDB_API_KEY.isEmpty ? 'Chave TMDB não definida — rode com `--dart-define=TMDB_API_KEY=SEU_KEY` ou puxe para atualizar placeholders.' : 'Sem resultados do TMDB — verifique sua chave/API ou tente atualizar.', textAlign: TextAlign.center),
                SizedBox(height: 12),
                ElevatedButton(onPressed: _refresh, child: Text('Tentar novamente')),
              ],
            ),
          ),
        );
      } else {
        body = RefreshIndicator(
          onRefresh: _refresh,
          child: FilmesGrid(
            filmes: _filmes,
            controller: _controller,
            isLoading: _isLoading,
            favoriteIds: _favorites.keys.toSet(),
            onToggleFavorite: _toggleFavorite,
            onTap: (filme) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => FilmeDetalhesPage(filme: filme, initialFavorito: _favorites.containsKey((filme['id'] ?? 0) as int), onFavoriteChanged: _toggleFavorite, genresMap: _genreMap)),
              );
            },
          ),
        );
      }
    } else {
      body = filmesEmptyState(favoritesList);
    }

    return Scaffold(
      appBar: AppBar(title: Text(_currentIndex == 0 ? 'Filmes' : 'Favoritos')),
      body: body,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: 'Favoritos'),
        ],
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }

  Widget filmesEmptyState(List<Map<String, dynamic>> favoritesList) {
    if (favoritesList.isEmpty) {
      return Center(child: Text('Nenhum favorito ainda', style: TextStyle(fontSize: 16)));
    }
    return FilmesGrid(
      filmes: favoritesList,
      controller: null,
      isLoading: false,
      favoriteIds: _favorites.keys.toSet(),
      onToggleFavorite: _toggleFavorite,
      onTap: (filme) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FilmeDetalhesPage(filme: filme, initialFavorito: _favorites.containsKey((filme['id'] ?? 0) as int), onFavoriteChanged: _toggleFavorite, genresMap: _genreMap)),
        );
      },
    );
  }

  void _toggleFavorite(Map<String, dynamic> filme) {
    final id = (filme['id'] ?? 0) as int;
    setState(() {
      if (_favorites.containsKey(id)) {
        _favorites.remove(id);
      } else {
        _favorites[id] = filme;
      }
    });
    _saveFavoritesToPrefs();
  }

  Future<void> _loadFavoritesFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('favorites') ?? [];
      final map = <int, Map<String, dynamic>>{};
      for (var s in list) {
        final m = json.decode(s) as Map<String, dynamic>;
        final id = (m['id'] ?? 0) as int;
        map[id] = m;
      }
      setState(() {
        _favorites.clear();
        _favorites.addAll(map);
      });
    } catch (e) {
      // ignore errors
    }
  }

  Future<void> _saveFavoritesToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _favorites.values.map((m) => json.encode(m)).toList();
      await prefs.setStringList('favorites', list);
    } catch (e) {
      // ignore
    }
  }
}

// Busca paginada de filmes. A chave é lida via --dart-define (mais seguro).
const String TMDB_API_KEY = String.fromEnvironment('TMDB_API_KEY', defaultValue: '');
const String TMDB_IMG_BASE = 'https://image.tmdb.org/t/p/w500';

Future<List<Map<String, dynamic>>> fetchFilmes({required int page, int pageSize = 20}) async {
  if (TMDB_API_KEY.isEmpty) {
    // fallback para imagens geradas localmente
    await Future.delayed(Duration(milliseconds: 400));
    final start = (page - 1) * pageSize;
    return List.generate(pageSize, (i) {
      final id = start + i + 1;
      return {
        'id': id,
        'title': 'Filme $id',
        'year': 2000 + (id % 27),
        'posterUrl': 'https://picsum.photos/seed/filme$id/400/600',
        'overview': 'Descrição do Filme $id — um exemplo gerado para demonstração.'
      };
    });
  }

  // Usa The Movie Database (TMDB) para buscar filmes reais entre 2000 e 2026
  final url = Uri.https('api.themoviedb.org', '/3/discover/movie', {
    'api_key': TMDB_API_KEY,
    'language': 'pt-BR',
    'sort_by': 'popularity.desc',
    'page': page.toString(),
    'primary_release_date.gte': '2000-01-01',
    'primary_release_date.lte': '2026-12-31',
  });

  final resp = await http.get(url);
  if (resp.statusCode != 200) {
    // fallback simples em caso de erro
    // log para debugar
    // ignore: avoid_print
    print('fetchFilmes: TMDB retornou status ${resp.statusCode}');
    // incluir o corpo na saída para diagnóstico quando possível
    try {
      // ignore: avoid_print
      print('fetchFilmes body: ${resp.body}');
    } catch (_) {}
    return List.empty();
  }

  final data = json.decode(resp.body) as Map<String, dynamic>;
  final results = (data['results'] as List<dynamic>?) ?? [];

    return results.map<Map<String, dynamic>>((item) {
    final id = item['id'];
    final title = item['title'] ?? item['name'] ?? 'Sem título';
    final year = (item['release_date'] ?? '').toString().isNotEmpty
        ? (item['release_date'] as String).split('-')[0]
        : '';
    final posterPath = item['poster_path'];
    final posterUrl = posterPath != null ? (TMDB_IMG_BASE + posterPath) : null;
    final overview = item['overview'] ?? '';
    final vote = item['vote_average'] ?? 0.0;
    final genres = item['genre_ids'] ?? [];
    return {
      'id': id,
      'title': title,
      'year': year,
        'posterUrl': posterUrl,
        'overview': overview,
        'vote_average': vote,
        'genre_ids': genres,
    };
  }).toList();
}

Future<Map<int, String>> fetchGenres() async {
  if (TMDB_API_KEY.isEmpty) return {};
  final url = Uri.https('api.themoviedb.org', '/3/genre/movie/list', {
    'api_key': TMDB_API_KEY,
    'language': 'pt-BR',
  });
  final resp = await http.get(url);
  if (resp.statusCode != 200) return {};
  final data = json.decode(resp.body) as Map<String, dynamic>;
  final results = (data['genres'] as List<dynamic>?) ?? [];
  final map = <int, String>{};
  for (var g in results) {
    map[(g['id'] as int)] = g['name'] as String;
  }
  return map;
}

// Busca o primeiro trailer (YouTube) disponível para um filme no TMDB
Future<String?> fetchTrailerKey(int movieId) async {
  if (TMDB_API_KEY.isEmpty) return null;
  final url = Uri.https('api.themoviedb.org', '/3/movie/$movieId/videos', {
    'api_key': TMDB_API_KEY,
    'language': 'pt-BR',
  });
  final resp = await http.get(url);
  if (resp.statusCode != 200) return null;
  final data = json.decode(resp.body) as Map<String, dynamic>;
  final results = (data['results'] as List<dynamic>?) ?? [];

  // prefer Trailer no YouTube
  for (var item in results) {
    if ((item['site'] ?? '').toString().toLowerCase() == 'youtube' && (item['type'] ?? '').toString().toLowerCase() == 'trailer') {
      return item['key'] as String?;
    }
  }
  // fallback para qualquer vídeo do YouTube
  for (var item in results) {
    if ((item['site'] ?? '').toString().toLowerCase() == 'youtube') {
      return item['key'] as String?;
    }
  }
  return null;
}

// Busca elenco (cast) do filme
Future<List<Map<String, dynamic>>> fetchCredits(int movieId) async {
  if (TMDB_API_KEY.isEmpty) return [];
  final url = Uri.https('api.themoviedb.org', '/3/movie/$movieId/credits', {
    'api_key': TMDB_API_KEY,
    'language': 'pt-BR',
  });
  final resp = await http.get(url);
  if (resp.statusCode != 200) return [];
  final data = json.decode(resp.body) as Map<String, dynamic>;
  final cast = (data['cast'] as List<dynamic>?) ?? [];
  return cast.map<Map<String, dynamic>>((c) {
    return {
      'id': c['cast_id'] ?? c['id'],
      'name': c['name'] ?? '',
      'character': c['character'] ?? '',
      'profile_path': c['profile_path'],
    };
  }).toList();
}

// Busca filmes similares
Future<List<Map<String, dynamic>>> fetchSimilar(int movieId) async {
  if (TMDB_API_KEY.isEmpty) return [];
  final url = Uri.https('api.themoviedb.org', '/3/movie/$movieId/similar', {
    'api_key': TMDB_API_KEY,
    'language': 'pt-BR',
    'page': '1',
  });
  final resp = await http.get(url);
  if (resp.statusCode != 200) return [];
  final data = json.decode(resp.body) as Map<String, dynamic>;
  final results = (data['results'] as List<dynamic>?) ?? [];
  return results.map<Map<String, dynamic>>((item) {
    final posterPath = item['poster_path'];
    return {
      'id': item['id'],
      'title': item['title'] ?? item['name'] ?? 'Sem título',
      'posterUrl': posterPath != null ? (TMDB_IMG_BASE + posterPath) : null,
    };
  }).toList();
}

// Busca reviews
Future<List<Map<String, dynamic>>> fetchReviews(int movieId) async {
  if (TMDB_API_KEY.isEmpty) return [];
  final url = Uri.https('api.themoviedb.org', '/3/movie/$movieId/reviews', {
    'api_key': TMDB_API_KEY,
    'language': 'pt-BR',
    'page': '1',
  });
  final resp = await http.get(url);
  if (resp.statusCode != 200) return [];
  final data = json.decode(resp.body) as Map<String, dynamic>;
  final results = (data['results'] as List<dynamic>?) ?? [];
  return results.map<Map<String, dynamic>>((r) {
    return {
      'author': r['author'] ?? 'Anônimo',
      'content': r['content'] ?? '',
    };
  }).toList();
}

