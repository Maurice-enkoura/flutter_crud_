import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../models/post.dart';
import '../repositories/post_repository.dart';

class FormScreen extends StatefulWidget {
  final int? postId;

  const FormScreen({
    super.key,
    this.postId,
  });

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _userIdController = TextEditingController();

  bool _isLoading = false;
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.postId != null;
    if (_isEditMode) {
      _loadPostData();
    }
  }

  Future<void> _loadPostData() async {
    setState(() => _isLoading = true);

    try {
      final repository = context.read<PostRepository>();
      final post = await repository.getPostById(widget.postId!);

      if (post != null) {
        _titleController.text = post.title;
        _bodyController.text = post.body;
        _userIdController.text = post.userId?.toString() ?? '';
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _userIdController.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le titre est requis';
    }
    if (value.length < 3) {
      return 'Le titre doit contenir au moins 3 caractères';
    }
    return null;
  }

  String? _validateBody(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le contenu est requis';
    }
    if (value.length < 10) {
      return 'Le contenu doit contenir au moins 10 caractères';
    }
    return null;
  }

  String? _validateUserId(String? value) {
    if (value == null || value.isEmpty) {
      return 'L\'ID utilisateur est requis';
    }
    if (int.tryParse(value) == null) {
      return 'Veuillez entrer un nombre valide';
    }
    return null;
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repository = context.read<PostRepository>();
      final post = Post(
        id: _isEditMode ? widget.postId : null,
        title: _titleController.text,
        body: _bodyController.text,
        userId: int.parse(_userIdController.text),
        createdAt: DateTime.now(),
      );

      bool success;
      if (_isEditMode) {
        final updated = await repository.updatePost(widget.postId!, post);
        success = updated != null;
      } else {
        final created = await repository.createPost(post);
        success = created != null;
      }

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Publication modifiée avec succès'
                  : 'Publication créée avec succès',
            ),
            backgroundColor: Colors.green,
          ),
        );
        context.go('/');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Modifier' : 'Nouvelle publication'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Titre
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Titre',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.title),
                        hintText: 'Entrez le titre de votre publication',
                      ),
                      validator: _validateTitle,
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading,
                    ),

                    const SizedBox(height: 16),

                    // Contenu
                    TextFormField(
                      controller: _bodyController,
                      decoration: InputDecoration(
                        labelText: 'Contenu',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.description),
                        hintText: 'Décrivez votre publication',
                        alignLabelWithHint: true,
                      ),
                      validator: _validateBody,
                      maxLines: 5,
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading,
                    ),

                    const SizedBox(height: 16),

                    // ID Utilisateur
                    TextFormField(
                      controller: _userIdController,
                      decoration: InputDecoration(
                        labelText: 'ID Utilisateur',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.person),
                        hintText: 'Entrez l\'ID de l\'utilisateur',
                      ),
                      validator: _validateUserId,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      enabled: !_isLoading,
                      onFieldSubmitted: (_) => _submitForm(),
                    ),

                    const SizedBox(height: 24),

                    // Bouton de soumission
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isEditMode ? 'Mettre à jour' : 'Créer',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Bouton annuler
                    OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Confirmation'),
                                  content: const Text(
                                      'Voulez-vous vraiment annuler ? Les modifications ne seront pas sauvegardées.'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Continuer'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        context.go('/');
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                      child: const Text('Annuler'),
                                    ),
                                  ],
                                ),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Annuler'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
