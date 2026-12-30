import 'package:image_picker/image_picker.dart';

/// What the user wants converted: a file from the phone OR a link.
class VideoSource {
  final XFile? file;
  final int size;
  final String? url;
  const VideoSource.file(XFile f, int bytes)
      : file = f,
        size = bytes,
        url = null;
  const VideoSource.link(String link)
      : file = null,
        size = 0,
        url = link;

  bool get isLink => url != null;
  String get name => isLink ? url! : file!.name;
  String get kind => isLink ? 'link' : 'file';
}

/// Choices from the "Make the notes yours" screen.
class ConvertOptions {
  final String sourceLang; // auto | en | ur   (language spoken in the video)
  final String outputs; // both | en | ur      (language of the notes)
  final String detail; // summary | detailed
  final bool timestamps;
  const ConvertOptions({
    this.sourceLang = 'auto',
    this.outputs = 'en',
    this.detail = 'detailed',
    this.timestamps = true,
  });
}
