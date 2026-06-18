import 'package:flutter/material.dart';
import 'widgets/filmes_listview.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  MyApp({Key? key}) : super(key: key);

  final List<Map<String, dynamic>> filmes = List.generate(
    100,
    (i) => {
      'title': 'Filme ${i + 1}',
      'year': 2000 + (i % 23),
      'posterUrl': null,
    },
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Filmes',
      home: Scaffold(
        appBar: AppBar(title: Text('Filmes')),
        body: FilmesListView(filmes: filmes),
      ),
    );
  }
}
