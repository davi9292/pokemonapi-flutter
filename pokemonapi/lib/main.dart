import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class Pokemon {
  final int id;
  final String name;
  final String imageUrl;

  Pokemon({required this.id, required this.name, required this.imageUrl});

  factory Pokemon.fromJson(Map<String, dynamic> json) {
    return Pokemon(
      id: json['id'] as int,
      name: json['name'] as String,
      imageUrl: json['sprites']?['front_default'] as String? ?? '',
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        // This is the theme of your application.
        //
        // TRY THIS: Try running your application with "flutter run". You'll see
        // the application has a purple toolbar. Then, without quitting the app,
        // try changing the seedColor in the colorScheme below to Colors.green
        // and then invoke "hot reload" (save your changes or press the "hot
        // reload" button in a Flutter-supported IDE, or press "r" if you used
        // the command line to start the app).
        //
        // Notice that the counter didn't reset back to zero; the application
        // state is not lost during the reload. To reset the state, use hot
        // restart instead.
        //
        // This works for code too, not just values: Most code changes can be
        // tested with just a hot reload.
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
      ),
      home: const MyHomePage(title: 'Pokédex'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final TextEditingController _searchController = TextEditingController();
  final List<Pokemon> _defaultPokemons = [];
  final List<Pokemon> _displayedPokemons = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadInitialPokemons();
  }

  Future<void> _loadInitialPokemons() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _displayedPokemons.clear();
    });

    try {
      final response = await http.get(
        Uri.parse('https://pokeapi.co/api/v2/pokemon?limit=20'),
      );

      if (response.statusCode != 200) {
        throw Exception('Falha ao carregar a lista inicial.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>;

      final futures = results.map((item) async {
        final itemMap = item as Map<String, dynamic>;
        final detailResponse = await http.get(Uri.parse(itemMap['url'] as String));
        if (detailResponse.statusCode != 200) {
          throw Exception('Falha ao carregar detalhes de ${itemMap['name']}.');
        }
        final detailData = jsonDecode(detailResponse.body) as Map<String, dynamic>;
        return Pokemon.fromJson(detailData);
      });

      final pokemons = await Future.wait(futures);
      setState(() {
        _defaultPokemons.addAll(pokemons);
        _displayedPokemons.addAll(pokemons);
        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _errorMessage = 'Erro ao carregar a Pokédex. Verifique sua conexão.';
        _isLoading = false;
      });
    }
  }

  Future<void> _searchPokemon() async {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() {
        _displayedPokemons
          ..clear()
          ..addAll(_defaultPokemons);
        _errorMessage = '';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _displayedPokemons.clear();
    });

    try {
      final response = await http.get(
        Uri.parse('https://pokeapi.co/api/v2/pokemon/$query'),
      );

      if (response.statusCode == 404) {
        setState(() {
          _errorMessage = 'Pokémon não encontrado. Tente outro nome ou ID.';
          _isLoading = false;
        });
        return;
      }

      if (response.statusCode != 200) {
        throw Exception('Falha na busca.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final pokemon = Pokemon.fromJson(data);
      setState(() {
        _displayedPokemons
          ..clear()
          ..add(pokemon);
        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _errorMessage = 'Erro ao buscar Pokémon. Verifique sua conexão.';
        _isLoading = false;
      });
    }
  }

  Widget _buildPokemonTile(Pokemon pokemon) {
    final displayName = pokemon.name[0].toUpperCase() + pokemon.name.substring(1);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: pokemon.imageUrl.isNotEmpty
            ? Image.network(
                pokemon.imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_not_supported),
              )
            : const Icon(Icons.catching_pokemon, size: 40),
        title: Text(displayName),
        subtitle: Text('ID: ${pokemon.id}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Nome ou ID do Pokémon',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _searchPokemon(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _searchPokemon,
                    child: const Text('Buscar'),
                  ),
                ],
              ),
            ),
            if (_isLoading)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_errorMessage.isNotEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      _errorMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, color: Colors.redAccent),
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    if (_searchController.text.trim().isEmpty) {
                      await _loadInitialPokemons();
                    } else {
                      await _searchPokemon();
                    }
                  },
                  child: ListView.builder(
                    itemCount: _displayedPokemons.length,
                    itemBuilder: (context, index) {
                      final pokemon = _displayedPokemons[index];
                      return _buildPokemonTile(pokemon);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
