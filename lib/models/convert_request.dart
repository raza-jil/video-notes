class ConvertRequest {
  final String source; // file name or link
  final bool isLink;
  String language;
  String format;
  bool timestamps;
  Map<String, dynamic>? result; // filled in by the server

  ConvertRequest({
    required this.source,
    required this.isLink,
    this.language = 'English',
    this.format = 'Detailed',
    this.timestamps = true,
  });
}
