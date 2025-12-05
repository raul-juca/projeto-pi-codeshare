class Post {
  final String id;
  final String userName;
  final String userAvatarUrl;
  final String description;
  final String codeSnippet;
  final String language;
  final int likes;
  final int comments;

  const Post({
    required this.id,
    required this.userName,
    required this.userAvatarUrl,
    required this.description,
    required this.codeSnippet,
    required this.language,
    this.likes = 0,
    this.comments = 0,
  });
}
