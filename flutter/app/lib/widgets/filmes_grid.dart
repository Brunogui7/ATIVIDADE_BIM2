import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class FilmesGrid extends StatelessWidget {
  final List<Map<String, dynamic>> filmes;
  final ScrollController? controller;
  final bool isLoading;
  final void Function(Map<String, dynamic>) onTap;
  final Set<int> favoriteIds;
  final void Function(Map<String, dynamic>)? onToggleFavorite;

  const FilmesGrid({
    required this.filmes,
    this.controller,
    required this.isLoading,
    required this.onTap,
    this.favoriteIds = const {},
    this.onToggleFavorite,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      controller: controller,
      padding: const EdgeInsets.all(8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
        childAspectRatio: 0.6,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: filmes.length + (isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= filmes.length) {
          return Center(child: CircularProgressIndicator());
        }
        final filme = filmes[index];
        final id = (filme['id'] ?? 0) as int;
        final isFav = favoriteIds.contains(id);

        return GestureDetector(
          onTap: () => onTap(filme),
          child: Stack(
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Hero(
                        tag: 'poster-${filme['id']}',
                        child: filme['posterUrl'] != null && (filme['posterUrl'] as String).isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: filme['posterUrl'],
                                fit: BoxFit.cover,
                                placeholder: (c, s) => Container(color: Colors.grey[300]),
                                errorWidget: (c, s, e) => Container(
                                  color: Colors.grey[300],
                                  child: Icon(Icons.broken_image, size: 48, color: Colors.grey[600]),
                                ),
                              )
                            : Container(
                                color: Colors.grey[300],
                                child: Center(child: Icon(Icons.movie, size: 48, color: Colors.grey[600])),
                              ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(filme['title'] ?? 'Sem título', style: TextStyle(fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text((filme['year'] ?? '').toString(), style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // favorite icon overlay
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: () {
                    if (onToggleFavorite != null) onToggleFavorite!(filme);
                  },
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.white70,
                    child: Icon(isFav ? Icons.favorite : Icons.favorite_border, size: 18, color: isFav ? Colors.red : Colors.black54),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
