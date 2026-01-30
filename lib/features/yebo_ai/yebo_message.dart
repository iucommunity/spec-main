class YeboMessage {
  final String id;
  final String message;
  final bool isBot;
  final List<String>? imageUrls;
  YeboMessage(
      {required this.id,
      required this.message,
      required this.isBot,
      this.imageUrls});
}
