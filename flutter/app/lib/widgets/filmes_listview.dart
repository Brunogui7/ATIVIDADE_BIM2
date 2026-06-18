import 'package:flutter/material.dart';

class FilmesListView extends StatelessWidget {
  final List<Map<String, dynamic>> filmes;
  const FilmesListView({required this.filmes, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: filmes.length,
      itemBuilder: (context, index) {
        final filme = filmes[index];
        final title = filme['title'] ?? 'Sem título';
        final year = filme['year']?.toString() ?? '';
        final poster = filme['posterUrl'];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Selecionado: $title')),
              );
            },
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: ListTile(
                leading: poster != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.network(poster, width: 50, fit: BoxFit.cover),
                      )
                    : CircleAvatar(child: Text(title[0])),
                title: Text(title),
                subtitle: Text(year),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
          ),
        );
      },
    );
  }
}
