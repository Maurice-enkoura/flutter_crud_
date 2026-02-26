import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../lib/models/post.dart';
import '../lib/repositories/post_repository.dart';
import '../lib/screens/list_screen.dart';

class MockPostRepository implements PostRepository {
  @override
  List<Post> get posts => [
        Post(id: 1, title: 'Test Post', body: 'Test Body', userId: 1),
      ];

  @override
  bool get isLoading => false;

  @override
  String? get error => null;
}

void main() {
  testWidgets('ListScreen affiche les posts', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<PostRepository>(
          create: (_) => MockPostRepository(),
          child: const ListScreen(),
        ),
      ),
    );

    expect(find.text('Test Post'), findsOneWidget);
    expect(find.text('Test Body'), findsOneWidget);
  });

  test('Post model serialization', () {
    final post = Post(id: 1, title: 'Test', body: 'Content', userId: 1);
    final json = post.toJson();
    final decoded = Post.fromJson(json);

    expect(decoded.id, post.id);
    expect(decoded.title, post.title);
    expect(decoded.body, post.body);
  });
}
