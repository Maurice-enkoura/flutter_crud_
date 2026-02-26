import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'repositories/post_repository.dart';
import 'services/api_client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser le client API
  ApiClient().init();

  // Initialiser Hive
  await PostRepository.initHive();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PostRepository()),
      ],
      child: const MyApp(),
    ),
  );
}
