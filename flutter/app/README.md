# Filmes App (completo)

Projeto criado para a Atividade Avaliativa 1 — Flutter / Movie App.

Recursos implementados:
- Grid com `GridView.builder` e carregamento sob demanda (paginação simulada).
- `CachedNetworkImage` para imagens remotas com placeholder e fallback.
- Tela de detalhes ao tocar num filme.

Como rodar:
```bash
cd flutter/app
flutter pub get
flutter run -d chrome
```

Observações:
 - Por padrão o app usa dados gerados localmente (placeholder). Para buscar filmes reais use a API do The Movie Database (TMDB).

Configurar TMDB
1. Crie uma conta em https://www.themoviedb.org/ e gere uma API Key (v3).
2. Abra `lib/main.dart` e cole sua chave em `TMDB_API_KEY`.
3. Rode:
```bash
flutter pub get
flutter run -d chrome
```

O app buscará filmes entre 2000 e 2026 e exibirá poster, título e ano. Caso a chave esteja vazia, o app continuará usando imagens placeholder.
# Filmes App (minimal)

Projeto mínimo para a Atividade Avaliativa 1 — Flutter / Movie App.

Passos para rodar:

```bash
cd flutter/app
flutter pub get
flutter run
```

O app demonstra uso de `ListView.builder` para renderização sob demanda e `InkWell` com `SnackBar` para feedback ao toque.
