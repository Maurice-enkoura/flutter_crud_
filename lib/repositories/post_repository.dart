import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart'; // Changé de hive à hive_flutter
import '../models/post.dart';
import '../services/api_client.dart';

class PostRepository extends ChangeNotifier {
  static final PostRepository _instance = PostRepository._internal();
  factory PostRepository() => _instance;
  PostRepository._internal();

  final ApiClient _apiClient = ApiClient();
  List<Post> _posts = [];
  bool _isLoading = false;
  String? _error;
  bool _isOffline = false;

  // Cache keys
  static const String _postsCacheKey = 'cached_posts';
  static const String _lastSyncKey = 'last_sync';

  List<Post> get posts => _posts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isOffline => _isOffline;

  // Initialisation Hive
  static Future<void> initHive() async {
    await Hive.initFlutter(); // Maintenant disponible avec hive_flutter
    // Note: L'adaptateur sera généré par build_runner
    await Hive.openBox<Post>('posts_cache');
  }

  // Récupérer tous les posts (avec cache)
  Future<void> getAllPosts({bool forceRefresh = false}) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Charger depuis le cache d'abord
      await _loadFromCache();

      // Si force refresh ou pas de cache, charger depuis l'API
      if (forceRefresh || _posts.isEmpty) {
        await _fetchFromApi();
      } else {
        // Rafraîchir en arrière-plan
        _fetchFromApi(background: true);
      }
    } catch (e) {
      _error = 'Erreur lors du chargement: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Charger depuis le cache
  Future<void> _loadFromCache() async {
    try {
      // Charger depuis SharedPreferences d'abord
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(_postsCacheKey);

      if (cachedData != null) {
        final List<dynamic> jsonList = json.decode(cachedData);
        _posts = jsonList.map((json) => Post.fromJson(json)).toList();
        _isOffline = true;
        notifyListeners();
      }

      // Puis charger depuis Hive (plus récent)
      final box = await Hive.openBox<Post>('posts_cache');
      if (box.isNotEmpty) {
        _posts = box.values.toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Erreur chargement cache: $e');
    }
  }

  // Récupérer depuis l'API
  Future<void> _fetchFromApi({bool background = false}) async {
    try {
      final response = await _apiClient.dio.get('/posts');

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = response.data;
        final newPosts = jsonList.map((json) => Post.fromJson(json)).toList();

        _posts = newPosts;
        _isOffline = false;
        _error = null;

        // Sauvegarder dans le cache
        await _saveToCache(newPosts);

        if (!background) {
          _isLoading = false;
        }
        notifyListeners();
      }
    } catch (e) {
      if (!background) {
        _error = 'Erreur réseau. Affichage des données en cache.';
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // Sauvegarder dans le cache
  Future<void> _saveToCache(List<Post> posts) async {
    try {
      // SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final jsonList = posts.map((post) => post.toJson()).toList();
      await prefs.setString(_postsCacheKey, json.encode(jsonList));
      await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());

      // Hive
      final box = await Hive.openBox<Post>('posts_cache');
      await box.clear();
      for (var post in posts) {
        if (post.id != null) {
          await box.put(post.id, post);
        }
      }
    } catch (e) {
      debugPrint('Erreur sauvegarde cache: $e');
    }
  }

  // Récupérer un post par ID
  Future<Post?> getPostById(int id) async {
    try {
      // Essayer l'API d'abord
      final response = await _apiClient.dio.get('/posts/$id');
      if (response.statusCode == 200) {
        return Post.fromJson(response.data);
      }
    } catch (e) {
      // En cas d'erreur, chercher dans le cache
      try {
        final box = await Hive.openBox<Post>('posts_cache');
        return box.get(id);
      } catch (cacheError) {
        debugPrint('Erreur cache: $cacheError');
      }
    }
    return null;
  }

  // Créer un post
  Future<Post?> createPost(Post post) async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _apiClient.dio.post(
        '/posts',
        data: post.toJson(),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final newPost = Post.fromJson(response.data);

        // Ajouter à la liste locale
        _posts.insert(0, newPost);
        await _saveToCache(_posts);

        _isLoading = false;
        notifyListeners();
        return newPost;
      }
    } catch (e) {
      _error = 'Erreur lors de la création: $e';
    }

    _isLoading = false;
    notifyListeners();
    return null;
  }

  // Mettre à jour un post
  Future<Post?> updatePost(int id, Post post) async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _apiClient.dio.put(
        '/posts/$id',
        data: post.toJson(),
      );

      if (response.statusCode == 200) {
        final updatedPost = Post.fromJson(response.data);

        // Mettre à jour dans la liste locale
        final index = _posts.indexWhere((p) => p.id == id);
        if (index != -1) {
          _posts[index] = updatedPost;
          await _saveToCache(_posts);
        }

        _isLoading = false;
        notifyListeners();
        return updatedPost;
      }
    } catch (e) {
      _error = 'Erreur lors de la mise à jour: $e';
    }

    _isLoading = false;
    notifyListeners();
    return null;
  }

  // Supprimer un post
  Future<bool> deletePost(int id) async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _apiClient.dio.delete('/posts/$id');

      if (response.statusCode == 200 || response.statusCode == 204) {
        // Supprimer de la liste locale
        _posts.removeWhere((p) => p.id == id);
        await _saveToCache(_posts);

        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      _error = 'Erreur lors de la suppression: $e';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  // Obtenir la date de dernière synchronisation
  Future<String?> getLastSync() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastSyncKey);
  }
}
