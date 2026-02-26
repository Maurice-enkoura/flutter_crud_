import 'package:go_router/go_router.dart';
import 'screens/list_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/form_screen.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'home',
      builder: (context, state) => const ListScreen(),
    ),
    GoRoute(
      path: '/detail/:postId',
      name: 'detail',
      builder: (context, state) {
        final postId = int.parse(state.pathParameters['postId']!);
        return DetailScreen(postId: postId);
      },
    ),
    GoRoute(
      path: '/form',
      name: 'form',
      builder: (context, state) {
        final postId = state.uri.queryParameters['postId'];
        return FormScreen(
          postId: postId != null ? int.parse(postId) : null,
        );
      },
    ),
  ],
);
