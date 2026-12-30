import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/convert_models.dart';
import '../models/note_models.dart';

/// Talks to the Python conversion server (backend/ folder).
class NotesApi {
  final String baseUrl;
  final Dio _dio;

  NotesApi(this.baseUrl)
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 60),
        ));

  Future<Map<String, dynamic>> _auth() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    return token == null ? {} : {'Authorization': 'Bearer $token'};
  }

  /// Quick connection test used by the server-settings dialog.
  Future<Map<String, dynamic>> health() async {
    final r = await _dio.get('/health');
    return Map<String, dynamic>.from(r.data as Map);
  }

  /// Uploads a video file. It is streamed from disk, so 500 MB never fills the phone's memory.
  Future<String> uploadFile(
    VideoSource source,
    ConvertOptions o, {
    required void Function(double) onProgress,
    CancelToken? cancel,
  }) async {
    final file = source.file!;
    final res = await _dio.post(
      '/api/jobs',
      queryParameters: {
        'filename': file.name,
        'source_lang': o.sourceLang,
        'outputs': o.outputs,
        'detail': o.detail,
      },
      data: file.openRead(),
      options: Options(
        headers: {
          ...await _auth(),
          Headers.contentLengthHeader: source.size,
          Headers.contentTypeHeader: 'application/octet-stream',
        },
        receiveTimeout: const Duration(minutes: 5),
      ),
      cancelToken: cancel,
      onSendProgress: (sent, _) => onProgress(source.size == 0 ? 0 : sent / source.size),
    );
    return (res.data as Map)['job_id'].toString();
  }

  /// The server downloads the video from the link itself.
  Future<String> createLinkJob(String url, ConvertOptions o, {CancelToken? cancel}) async {
    final res = await _dio.post(
      '/api/jobs/url',
      data: {'url': url, 'source_lang': o.sourceLang, 'outputs': o.outputs, 'detail': o.detail},
      options: Options(headers: await _auth()),
      cancelToken: cancel,
    );
    return (res.data as Map)['job_id'].toString();
  }

  Future<JobStatus> status(String jobId) async {
    final r = await _dio.get('/api/jobs/$jobId', options: Options(headers: await _auth()));
    return JobStatus.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<void> cancel(String jobId) async {
    try {
      await _dio.delete('/api/jobs/$jobId', options: Options(headers: await _auth()));
    } catch (_) {}
  }
}

/// Turns network errors into messages a normal user can act on.
String describeApiError(Object e, String baseUrl) {
  if (e is DioException) {
    if (e.type == DioExceptionType.cancel) return 'Cancelled.';
    final code = e.response?.statusCode;
    final data = e.response?.data;
    var detail = (data is Map && data['detail'] != null) ? data['detail'].toString() : null;
    if (data is Map && data['detail'] is List) detail = 'The request was not valid. Please check your link and options.';
    if (code == 413) return detail ?? 'The file is larger than 500 MB.';
    if (code == 401) return detail ?? 'Please log in again.';
    if (detail != null) return detail;
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return 'The app could not find the conversion server on USB or on your Wi-Fi network '
          '(last tried $baseUrl).\n\n'
          '1. On your computer, run start_backend.bat and keep the black window open until it '
          'says "Uvicorn running".\n'
          '2. Phone and computer must be on the SAME Wi-Fi, or the phone must be plugged in by USB '
          'before you run start_backend.bat.\n'
          '3. Windows Firewall may block the phone. Allow port 8000 (see the help from your helper).\n'
          '4. Tap "Try again".\n\n'
          'You can also tap "Server settings" and type the Wi-Fi address shown in the black window.';
    }
    return 'Network error: ${e.message ?? e.type.name}';
  }
  return e.toString().replaceFirst('Exception: ', '');
}
