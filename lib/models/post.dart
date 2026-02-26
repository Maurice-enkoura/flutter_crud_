import 'package:json_annotation/json_annotation.dart';
import 'package:hive/hive.dart';

part 'post.g.dart';

@JsonSerializable()
@HiveType(typeId: 0)
class Post {
  @HiveField(0)
  final int? id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String body;

  @HiveField(3)
  final int? userId;

  @HiveField(4)
  final DateTime? createdAt;

  Post({
    this.id,
    required this.title,
    required this.body,
    this.userId,
    this.createdAt,
  });

  factory Post.fromJson(Map<String, dynamic> json) => _$PostFromJson(json);
  Map<String, dynamic> toJson() => _$PostToJson(this);

  Post copyWith({
    int? id,
    String? title,
    String? body,
    int? userId,
    DateTime? createdAt,
  }) {
    return Post(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'Post{id: $id, title: $title, body: $body, userId: $userId}';
  }
}
