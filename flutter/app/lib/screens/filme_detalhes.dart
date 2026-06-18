import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';

class FilmeDetalhesPage extends StatefulWidget {
  final Map<String, dynamic> filme;
  final bool initialFavorito;
  final void Function(Map<String, dynamic>)? onFavoriteChanged;
  final Map<int, String>? genresMap;
  const FilmeDetalhesPage({required this.filme, this.initialFavorito = false, this.onFavoriteChanged, this.genresMap, Key? key}) : super(key: key);

  @override
  _FilmeDetalhesPageState createState() => _FilmeDetalhesPageState();
}

class _FilmeDetalhesPageState extends State<FilmeDetalhesPage> {
  bool isFavorito = false;
  List<Map<String, dynamic>> _cast = [];
  List<Map<String, dynamic>> _similar = [];
  List<Map<String, dynamic>> _reviews = [];
  bool _loadingExtras = true;
  late AnimationController _favController;

  @override
  void initState() {
    super.initState();
    isFavorito = widget.initialFavorito;
    _favController = AnimationController(vsync: this, duration: Duration(milliseconds: 300));
    if (isFavorito) _favController.value = 1.0;
    _loadExtras();
  }

  void _toggleFavorito() {
    setState(() => isFavorito = !isFavorito);
    if (widget.onFavoriteChanged != null) widget.onFavoriteChanged!(widget.filme);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isFavorito ? 'Adicionado aos favoritos' : 'Removido dos favoritos')),
    );
  }

  void _compartilhar() async {
    final title = widget.filme['title'] ?? '';
    await Clipboard.setData(ClipboardData(text: title));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Título copiado para a área de transferência')));
  }

  @override
  Widget build(BuildContext context) {
    final filme = widget.filme;
    final vote = filme['vote_average'] ?? 0.0;
    final accent = Color(0xFFE53935);
    final bg = Color(0xFF0B0B0D);
    final genresMap = widget.genresMap ?? {};

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(filme['title'] ?? 'Detalhes'),
        actions: [
          IconButton(
            icon: ScaleTransition(
              scale: Tween(begin: 1.0, end: 1.25).animate(CurvedAnimation(parent: _favController, curve: Curves.easeOut)),
              child: Icon(isFavorito ? Icons.favorite : Icons.favorite_border, color: isFavorito ? Colors.redAccent : Colors.white),
            ),
            onPressed: () {
              _toggleFavorito();
              if (isFavorito) {
                _favController.forward();
                _favController.reverse();
              } else {
                _favController.forward();
                _favController.reverse();
              }
            },
          ),
          IconButton(icon: Icon(Icons.share, color: Colors.white), onPressed: _compartilhar),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              children: [
                // backdrop blurred
                if ((filme['posterUrl'] ?? '').toString().isNotEmpty)
                  Container(
                    height: 260,
                    decoration: BoxDecoration(
                      image: DecorationImage(image: NetworkImage(filme['posterUrl']), fit: BoxFit.cover),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(color: Colors.black45),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: LayoutBuilder(builder: (context, constraints) {
                final isWide = constraints.maxWidth > 600;
                return isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Material(
                            elevation: 8,
                            borderRadius: BorderRadius.circular(8),
                            child: Hero(
                              tag: 'poster-${filme['id']}',
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: filme['posterUrl'] ?? '',
                                  width: 160,
                                  height: 240,
                                  fit: BoxFit.cover,
                                  placeholder: (c, s) => Container(color: Colors.grey[900]),
                                  errorWidget: (c, s, e) => Container(color: Colors.grey[900], child: Icon(Icons.broken_image, color: Colors.white54)),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(filme['title'] ?? '', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                                SizedBox(height: 8),
                                Row(children: [
                                  Icon(Icons.star, color: Colors.amber),
                                  SizedBox(width: 6),
                                  Text(vote.toString(), style: TextStyle(color: Colors.white)),
                                  SizedBox(width: 12),
                                  Text(filme['year']?.toString() ?? '', style: TextStyle(color: Colors.white70))
                                ]),
                                SizedBox(height: 12),
                                Row(children: [
                                  ElevatedButton.icon(
                                    icon: Icon(Icons.play_arrow),
                                    label: Text('Assistir'),
                                    style: ElevatedButton.styleFrom(backgroundColor: accent),
                                    onPressed: () async {
                                      final id = (filme['id'] ?? 0) as int;
                                      final key = await fetchTrailerKey(id);
                                      if (key == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Trailer não disponível')));
                                        return;
                                      }
                                      if (kIsWeb) {
                                        final url = Uri.parse('https://www.youtube.com/watch?v=$key');
                                        try {
                                          await launchUrl(url, mode: LaunchMode.externalApplication);
                                        } catch (e) {
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível abrir o trailer')));
                                        }
                                      } else {
                                        // mobile: player embutido
                                        final controller = YoutubePlayerController(initialVideoId: key, flags: YoutubePlayerFlags(autoPlay: true));
                                        showDialog(context: context, builder: (_) {
                                          return Dialog(
                                            insetPadding: EdgeInsets.all(12),
                                            child: AspectRatio(
                                              aspectRatio: 16 / 9,
                                              child: YoutubePlayer(
                                                controller: controller,
                                                showVideoProgressIndicator: true,
                                              ),
                                            ),
                                          );
                                        });
                                      }
                                    },
                                  ),
                                  SizedBox(width: 12),
                                  OutlinedButton.icon(
                                    icon: Icon(isFavorito ? Icons.check : Icons.add, color: Colors.white),
                                    label: Text(isFavorito ? 'Na Minha Lista' : 'Minha Lista', style: TextStyle(color: Colors.white)),
                                    style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.white24)),
                                    onPressed: _toggleFavorito,
                                  ),
                                ]),
                                SizedBox(height: 12),
                                  // Genres chips
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: (filme['genre_ids'] as List<dynamic>? ?? []).map<Widget>((g) {
                                    final id = (g as num).toInt();
                                    final name = genresMap[id] ?? 'G$id';
                                    return Chip(label: Text(name), backgroundColor: Colors.white12, labelStyle: TextStyle(color: Colors.white));
                                  }).toList(),
                                ),
                                SizedBox(height: 12),
                                // Overview with "Ler mais"
                                OverviewText(text: filme['overview'] ?? ''),
                              ],
                            ),
                          )
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Material(
                            elevation: 8,
                            borderRadius: BorderRadius.circular(8),
                            child: Hero(
                              tag: 'poster-${filme['id']}',
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: filme['posterUrl'] ?? '',
                                  width: 160,
                                  height: 240,
                                  fit: BoxFit.cover,
                                  placeholder: (c, s) => Container(color: Colors.grey[900]),
                                  errorWidget: (c, s, e) => Container(color: Colors.grey[900], child: Icon(Icons.broken_image, color: Colors.white54)),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(filme['title'] ?? '', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                                SizedBox(height: 8),
                                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Icon(Icons.star, color: Colors.amber),
                                  SizedBox(width: 6),
                                  Text(vote.toString(), style: TextStyle(color: Colors.white)),
                                  SizedBox(width: 12),
                                  Text(filme['year']?.toString() ?? '', style: TextStyle(color: Colors.white70))
                                ]),
                                SizedBox(height: 12),
                                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  ElevatedButton.icon(
                                    icon: Icon(Icons.play_arrow),
                                    label: Text('Assistir'),
                                    style: ElevatedButton.styleFrom(backgroundColor: accent),
                                    onPressed: () async {
                                      final id = (filme['id'] ?? 0) as int;
                                      final key = await fetchTrailerKey(id);
                                      if (key == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Trailer não disponível')));
                                        return;
                                      }
                                      if (kIsWeb) {
                                        final url = Uri.parse('https://www.youtube.com/watch?v=$key');
                                        try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (_) {}
                                      } else {
                                        final controller = YoutubePlayerController(initialVideoId: key, flags: YoutubePlayerFlags(autoPlay: true));
                                        showDialog(context: context, builder: (_) => Dialog(
                                          insetPadding: EdgeInsets.all(12),
                                          child: AspectRatio(aspectRatio: 16/9, child: YoutubePlayer(controller: controller)),
                                        ));
                                      }
                                    },
                                  ),
                                  SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    icon: Icon(isFavorito ? Icons.check : Icons.add, color: Colors.white),
                                    label: Text(isFavorito ? 'Na Minha Lista' : 'Minha Lista', style: TextStyle(color: Colors.white)),
                                    style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.white24)),
                                    onPressed: _toggleFavorito,
                                  ),
                                ]),
                                SizedBox(height: 12),
                                Text(filme['overview'] ?? '', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                              ],
                            ),
                          )
                        ],
                      );
              }),
                ),
              ],
            ),

            SizedBox(height: 12),

            // Extras: cast, similares, reviews
            if (_loadingExtras)
              Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
            else ...[
              // Cast
              if (_cast.isNotEmpty) Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Elenco', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  SizedBox(
                    height: 140,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _cast.length,
                      separatorBuilder: (_, __) => SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final c = _cast[i];
                        final profile = c['profile_path'] != null ? (TMDB_IMG_BASE + c['profile_path']) : null;
                        return Container(
                          width: 90,
                          child: Column(children: [
                            ClipRRect(borderRadius: BorderRadius.circular(8), child: profile != null ? CachedNetworkImage(imageUrl: profile, width: 90, height: 90, fit: BoxFit.cover) : Container(width: 90, height: 90, color: Colors.grey[800], child: Icon(Icons.person, color: Colors.white54))),
                            SizedBox(height: 8),
                            Text(c['name'] ?? '', style: TextStyle(color: Colors.white70), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(c['character'] ?? '', style: TextStyle(color: Colors.white38, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ]),
                        );
                      },
                    ),
                  ),
                ]),
              ),

              // Similares
              if (_similar.isNotEmpty) Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Filmes similares', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  SizedBox(
                    height: 200,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _similar.length,
                      separatorBuilder: (_, __) => SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final s = _similar[i];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => FilmeDetalhesPage(filme: s, initialFavorito: false, onFavoriteChanged: widget.onFavoriteChanged, genresMap: widget.genresMap)));
                          },
                          child: Container(width: 120, child: Column(children: [
                            ClipRRect(borderRadius: BorderRadius.circular(8), child: s['posterUrl'] != null ? CachedNetworkImage(imageUrl: s['posterUrl'], width: 120, height: 160, fit: BoxFit.cover) : Container(width: 120, height: 160, color: Colors.grey[800])),
                            SizedBox(height: 6),
                            Text(s['title'] ?? '', style: TextStyle(color: Colors.white70), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                          ])),
                        );
                      },
                    ),
                  )
                ]),
              ),

              // Reviews
              if (_reviews.isNotEmpty) Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Avaliações', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  ..._reviews.take(3).map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Container(padding: EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r['author'] ?? 'Anônimo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      Text(r['content'] ?? '', style: TextStyle(color: Colors.white70), maxLines: 4, overflow: TextOverflow.ellipsis),
                    ])),
                  )).toList(),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _favController.dispose();
    super.dispose();
  }

  Future<void> _loadExtras() async {
    setState(() => _loadingExtras = true);
    final id = (widget.filme['id'] ?? 0) as int;
    final cast = await fetchCredits(id);
    final similar = await fetchSimilar(id);
    final reviews = await fetchReviews(id);
    setState(() {
      _cast = cast;
      _similar = similar;
      _reviews = reviews;
      _loadingExtras = false;
    });
  }
}

class OverviewText extends StatefulWidget {
  final String text;
  const OverviewText({required this.text, Key? key}) : super(key: key);

  @override
  _OverviewTextState createState() => _OverviewTextState();
}

class _OverviewTextState extends State<OverviewText> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final txt = widget.text as String;
    if (txt.isEmpty) return SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedCrossFade(
          firstChild: Text(txt, maxLines: 4, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white70)),
          secondChild: Text(txt, style: TextStyle(color: Colors.white70)),
          crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: Duration(milliseconds: 250),
        ),
        TextButton(
          onPressed: () => setState(() => expanded = !expanded),
          child: Text(expanded ? 'Ler menos' : 'Ler mais', style: TextStyle(color: Colors.white70)),
        )
      ],
    );
  }
}
