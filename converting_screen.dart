import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/convert_models.dart';
import '../models/note_models.dart';
import '../services/notes_api.dart';
import '../services/notes_repository.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/server_dialog.dart';
import 'notes_ready_screen.dart';

/// Step 3: sends the video (or link) to the server and shows live progress.
class ConvertingScreen extends StatefulWidget {
  final VideoSource source;
  final ConvertOptions options;
  const ConvertingScreen({super.key, required this.source, required this.options});

  @override
  State<ConvertingScreen> createState() => _ConvertingScreenState();
}

class _ConvertingScreenState extends State<ConvertingScreen> {
  NotesApi? _api;
  CancelToken? _cancelToken;
  String? _jobId;
  bool _cancelled = false;
  bool _finishing = false;

  double _progress = 0; // 0..100 overall
  String _stage = 'upload'; // upload | download | audio | transcribe | notes | translate | done
  String _message = '';
  String? _error;
  String _baseUrl = '';

  DateTime? _phaseStart;
  double _phaseStartPct = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    final leaving = !_cancelled && !_finishing && _jobId != null;
    _cancelled = true; // stops the polling loop
    _cancelToken?.cancel();
    if (leaving) _api?.cancel(_jobId!); // user left the screen: stop the server job
    super.dispose();
  }

  Future<void> _run() async {
    _cancelled = false;
    _finishing = false;
    _jobId = null;
    setState(() {
      _error = null;
      _progress = 0;
      _stage = widget.source.isLink ? 'download' : 'upload';
      _message = widget.source.isLink ? 'Sending your link…' : 'Uploading your video…';
      _phaseStart = null;
    });

    if (mounted) setState(() => _message = 'Looking for the conversion server…');
    _baseUrl = await SettingsService.resolveBackendUrl();
    final api = NotesApi(_baseUrl);
    _api = api;
    final o = widget.options;

    try {
      _cancelToken = CancelToken();
      final String jobId;
      if (widget.source.isLink) {
        jobId = await api.createLinkJob(widget.source.url!, o, cancel: _cancelToken);
      } else {
        jobId = await api.uploadFile(widget.source, o, cancel: _cancelToken, onProgress: (f) {
          if (mounted) {
            setState(() {
              _progress = f * 10;
              _message = 'Uploading your video… ${(f * 100).toStringAsFixed(0)}%';
            });
          }
        });
      }
      _jobId = jobId;

      while (!_cancelled) {
        await Future.delayed(const Duration(seconds: 2));
        if (_cancelled || !mounted) return;
        JobStatus st;
        try {
          st = await api.status(jobId);
        } on DioException catch (e) {
          if (e.response == null) continue; // short network hiccup: keep waiting
          rethrow;
        }
        if (!mounted) return;
        if (st.status == 'error') throw Exception(st.error ?? st.message);
        if (st.status == 'done' && st.result != null) {
          await _finish(st.result!);
          return;
        }
        final p = st.progress.toDouble();
        setState(() {
          if (_phaseStart == null && p > _progress) {
            _phaseStart = DateTime.now();
            _phaseStartPct = p;
          }
          if (p > _progress) _progress = p;
          if (st.stage.isNotEmpty) _stage = st.stage;
          _message = st.message;
        });
      }
    } catch (e) {
      if (!mounted || _cancelled) return;
      setState(() => _error = describeApiError(e, _baseUrl));
    }
  }

  Future<void> _finish(NotesResult result) async {
    setState(() {
      _finishing = true;
      _progress = 100;
      _stage = 'done';
    });
    final o = widget.options;
    SavedNote note;
    String? warning;
    try {
      note = await NotesRepository().save(
          fileName: result.notesEn?.title ?? result.notesUr?.title ?? widget.source.name,
          result: result,
          options: o,
          source: widget.source.kind);
    } catch (_) {
      warning = 'Your notes are ready but could not be saved (check your internet).';
      note = SavedNote(
        id: '',
        fileName: result.notesEn?.title ?? result.notesUr?.title ?? widget.source.name,
        createdAt: DateTime.now(),
        result: result,
        detail: o.detail,
        timestamps: o.timestamps,
        source: widget.source.kind,
      );
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => NotesReadyScreen(notifier: ValueNotifier<SavedNote>(note))),
      (route) => route.isFirst,
    );
    if (warning != null && navigator.context.mounted) showMessage(navigator.context, warning);
  }

  Future<void> _cancel() async {
    _cancelled = true;
    _cancelToken?.cancel();
    final id = _jobId;
    if (id != null) await _api?.cancel(id);
    if (mounted) Navigator.pop(context);
  }

  String _remaining() {
    final start = _phaseStart;
    if (start == null || _progress >= 100) return 'Estimating time…';
    final gained = _progress - _phaseStartPct;
    if (gained < 4) return 'Estimating time…';
    final secs = (DateTime.now().difference(start).inSeconds / gained * (100 - _progress)).round();
    if (secs < 60) return 'About ${secs < 5 ? 5 : secs} seconds remaining';
    if (secs < 3600) return 'About ${(secs / 60).ceil()} min remaining';
    return 'About ${secs ~/ 3600} h ${((secs % 3600) / 60).ceil()} min remaining';
  }

  // 0 = receiving video, 1 = creating notes, 2 = finishing
  int get _step {
    if (_stage == 'upload' || _stage == 'download' || _stage == 'queued') return 0;
    if (_stage == 'done') return 2;
    return 1;
  }

  Widget _stepTile(int index, String title, String subtitle) {
    final done = _step > index;
    final active = _step == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? AppColors.teal : AppColors.tealSoft,
          ),
          child: done
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : active
                  ? const Padding(
                      padding: EdgeInsets.all(6),
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.teal))
                  : null,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: (done || active) ? AppColors.ink : AppColors.muted)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return _errorView();
    final pct = _progress.clamp(0, 100).toDouble();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          children: [
            const Text('Converting video',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
            const SizedBox(height: 28),
            Center(
              child: SizedBox(
                width: 220,
                height: 220,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: pct / 100,
                      strokeWidth: 16,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFD9E6E2),
                      color: AppColors.tealLight,
                    ),
                  ),
                  Text('${pct.toStringAsFixed(0)}%',
                      style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
            const SizedBox(height: 26),
            const Center(
              child: Text('Turning video into notes',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 6),
            Center(child: Text(_remaining(), style: const TextStyle(color: AppColors.muted))),
            const SizedBox(height: 22),
            _stepTile(
                0,
                'Video ready',
                _step == 0
                    ? (widget.source.isLink ? 'Fetching your video…' : _message)
                    : 'Your video was received'),
            _stepTile(1, 'Creating your notes',
                _step == 1 && _message.isNotEmpty ? _message : 'Organizing key ideas and timestamps'),
            _stepTile(2, 'Finishing touches', 'Your notes will be ready soon'),
            const SizedBox(height: 18),
            const Text(
              'Keep the app open. Long videos can take several minutes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: _finishing ? null : _cancel,
              child: const Text('Cancel conversion'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    return Scaffold(
      appBar: AppBar(title: const Text('Conversion stopped')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 20),
            const Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: Color(0xFFF9DEDC),
                child: Icon(Icons.error_outline, size: 40, color: AppColors.danger),
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text('We could not finish your notes',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 14),
            AppCard(child: SelectableText(_error!, style: const TextStyle(height: 1.4))),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _run, child: const Text('Try again')),
            const SizedBox(height: 10),
            OutlinedButton(
                onPressed: () => showServerDialog(context), child: const Text('Server settings')),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Go back')),
          ],
        ),
      ),
    );
  }
}
