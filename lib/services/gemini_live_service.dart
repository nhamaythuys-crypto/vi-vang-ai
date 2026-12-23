import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/recipe.dart';
import 'audio_service.dart';

enum LiveStatus { idle, connecting, listening, speaking, error }

class LiveTranscriptEntry {
  final bool isUser;
  String text;

  LiveTranscriptEntry({required this.isUser, required this.text});
}

/// Real-time bidirectional voice service powered by `gemini-4-live` over WebSocket (`v1beta`).
class GeminiLiveService {
  WebSocketChannel? _channel;
  StreamSubscription? _wsSub;
  StreamSubscription<Uint8List>? _micSub;
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _playerCompleteSub;

  final List<int> _pcmTurnBuffer = <int>[];
  final Queue<Uint8List> _wavPlaybackQueue = Queue<Uint8List>();
  bool _isPlayingChunk = false;
  bool _isMicMuted = false;

  LiveStatus status = LiveStatus.idle;
  String? errorMessage;
  final List<LiveTranscriptEntry> transcript = [];

  final void Function() onUpdate;

  GeminiLiveService({required this.onUpdate}) {
    _playerCompleteSub = _player.onPlayerComplete.listen((_) {
      _isPlayingChunk = false;
      _drainPlaybackQueue();
    });
  }

  bool get isConnected => _channel != null && status != LiveStatus.idle && status != LiveStatus.error;
  bool get isMicMuted => _isMicMuted;

  Future<void> connect({
    required AppSettings settings,
    Recipe? activeRecipe,
  }) async {
    if (!settings.hasApiKey) {
      status = LiveStatus.error;
      errorMessage = 'Chưa có Gemini API key. Vui lòng nhập key ở tab Sổ tay & Cài đặt.';
      onUpdate();
      return;
    }

    final micOk = await Permission.microphone.request();
    if (!micOk.isGranted) {
      status = LiveStatus.error;
      errorMessage = 'Cần cấp quyền Micro để trò chuyện trực tiếp với Bếp Trưởng AI.';
      onUpdate();
      return;
    }

    await disconnect();
    status = LiveStatus.connecting;
    errorMessage = null;
    transcript.clear();
    _pcmTurnBuffer.clear();
    _wavPlaybackQueue.clear();
    _isMicMuted = false;
    onUpdate();

    final uri = Uri.parse(
      'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=${settings.apiKey.trim()}',
    );

    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      await channel.ready;

      final recipeContext = activeRecipe != null
          ? '\n\nCông thức người dùng đang mở:\n${activeRecipe.toReadableText()}'
          : '';

      final setupMessage = {
        'setup': {
          'model': 'models/gemini-4-live',
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {'voiceName': settings.voiceName},
              },
            },
          },
          'systemInstruction': {
            'parts': [
              {
                'text':
                    'Bạn là Vị Vàng AI — Bếp trưởng và chuyên gia pha chế trực tiếp trong bếp. Trả lời bằng tiếng Việt tự nhiên, ngắn gọn, rõ ràng (vì người dùng đang bận nấu/pha), luôn bám sát Tỷ lệ vàng của vị giác (Ngọt, Mặn, Chua, Đắng, Umami, Hương thơm).$recipeContext',
              }
            ],
          },
          'inputAudioTranscription': {},
          'outputAudioTranscription': {},
        },
      };

      channel.sink.add(jsonEncode(setupMessage));

      _wsSub = channel.stream.listen(
        _handleServerEvent,
        onError: (err) {
          status = LiveStatus.error;
          errorMessage = 'Lỗi kết nối Live API: $err';
          onUpdate();
          unawaited(disconnect(keepError: true));
        },
        onDone: () {
          if (status != LiveStatus.idle && status != LiveStatus.error) {
            status = LiveStatus.idle;
            onUpdate();
          }
          _cleanupStreams();
        },
      );

      // Start mic streaming at native 16kHz 16-bit LE mono PCM
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
      );

      status = LiveStatus.listening;
      onUpdate();

      _micSub = stream.listen((chunk) {
        if (_isMicMuted || _channel == null) return;
        if (chunk.isEmpty) return;
        _channel?.sink.add(jsonEncode({
          'realtimeInput': {
            'audio': {
              'data': base64Encode(chunk),
              'mimeType': 'audio/pcm;rate=16000',
            },
          },
        }));
      });
    } catch (e) {
      status = LiveStatus.error;
      errorMessage = 'Không thể khởi động phiên Live: $e';
      onUpdate();
      await disconnect(keepError: true);
    }
  }

  void _handleServerEvent(dynamic raw) {
    try {
      String text;
      if (raw is String) {
        text = raw;
      } else if (raw is List<int>) {
        text = utf8.decode(raw);
      } else {
        return;
      }

      final data = jsonDecode(text);
      if (data is! Map) return;

      final serverContent = data['serverContent'];
      if (serverContent is! Map) return;

      // Barge-in interruption: clear pending audio immediately
      if (serverContent['interrupted'] == true) {
        _pcmTurnBuffer.clear();
        _wavPlaybackQueue.clear();
        _isPlayingChunk = false;
        unawaited(_player.stop());
        status = LiveStatus.listening;
        onUpdate();
        return;
      }

      // User speech transcript
      final inTrans = serverContent['inputTranscription'];
      if (inTrans is Map && inTrans['text'] is String) {
        final t = (inTrans['text'] as String).trim();
        if (t.isNotEmpty) _appendTranscript(isUser: true, chunk: t);
      }

      // Model speech transcript
      final outTrans = serverContent['outputTranscription'];
      if (outTrans is Map && outTrans['text'] is String) {
        final t = (outTrans['text'] as String).trim();
        if (t.isNotEmpty) _appendTranscript(isUser: false, chunk: t);
      }

      // Process ALL parts in modelTurn (may contain audio + other parts)
      final modelTurn = serverContent['modelTurn'];
      if (modelTurn is Map && modelTurn['parts'] is List) {
        for (final part in modelTurn['parts'] as List) {
          if (part is Map && part['inlineData'] is Map) {
            final inline = part['inlineData'] as Map;
            final b64 = inline['data'];
            if (b64 is String && b64.isNotEmpty) {
              final pcmBytes = base64Decode(b64);
              _pcmTurnBuffer.addAll(pcmBytes);
              status = LiveStatus.speaking;
              // Flush ~0.6s chunks (24000 * 2 bytes/s * 0.6 ≈ 28800 bytes) for responsive playback
              if (_pcmTurnBuffer.length >= 28800) {
                _enqueueBufferedPcm();
              }
            }
          }
        }
      }

      if (serverContent['turnComplete'] == true) {
        if (_pcmTurnBuffer.isNotEmpty) {
          _enqueueBufferedPcm();
        }
        if (!_isPlayingChunk && _wavPlaybackQueue.isEmpty) {
          status = LiveStatus.listening;
        }
      }
      onUpdate();
    } catch (_) {}
  }

  void _appendTranscript({required bool isUser, required String chunk}) {
    if (transcript.isNotEmpty && transcript.last.isUser == isUser) {
      final prev = transcript.last.text;
      transcript.last.text = '$prev $chunk'.trim();
    } else {
      transcript.add(LiveTranscriptEntry(isUser: isUser, text: chunk));
      if (transcript.length > 40) transcript.removeAt(0);
    }
  }

  void _enqueueBufferedPcm() {
    if (_pcmTurnBuffer.isEmpty) return;
    final bytes = Uint8List.fromList(_pcmTurnBuffer);
    _pcmTurnBuffer.clear();
    final wav = AudioService.wrapPcmInWav(bytes, sampleRate: 24000);
    _wavPlaybackQueue.add(wav);
    _drainPlaybackQueue();
  }

  Future<void> _drainPlaybackQueue() async {
    if (_isPlayingChunk) return;
    if (_wavPlaybackQueue.isEmpty) {
      if (isConnected) {
        status = LiveStatus.listening;
        onUpdate();
      }
      return;
    }
    _isPlayingChunk = true;
    final wav = _wavPlaybackQueue.removeFirst();
    try {
      final dir = await getTemporaryDirectory();
      final f = File(
        '${dir.path}/vivang_live_${DateTime.now().microsecondsSinceEpoch}.wav',
      );
      await f.writeAsBytes(wav, flush: true);
      await _player.play(DeviceFileSource(f.path));
    } catch (_) {
      _isPlayingChunk = false;
      _drainPlaybackQueue();
    }
  }

  void toggleMute() {
    _isMicMuted = !_isMicMuted;
    if (_isMicMuted) {
      _channel?.sink.add(jsonEncode({
        'realtimeInput': {'audioStreamEnd': true},
      }));
    }
    onUpdate();
  }

  void sendText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _channel == null) return;
    _appendTranscript(isUser: true, chunk: trimmed);
    _channel?.sink.add(jsonEncode({
      'realtimeInput': {'text': trimmed},
    }));
    onUpdate();
  }

  Future<void> _cleanupStreams() async {
    await _micSub?.cancel();
    _micSub = null;
    try {
      await _recorder.stop();
    } catch (_) {}
    await _wsSub?.cancel();
    _wsSub = null;
    _channel = null;
  }

  Future<void> disconnect({bool keepError = false}) async {
    try {
      _channel?.sink.add(jsonEncode({
        'realtimeInput': {'audioStreamEnd': true},
      }));
      await _channel?.sink.close();
    } catch (_) {}
    await _cleanupStreams();
    _pcmTurnBuffer.clear();
    _wavPlaybackQueue.clear();
    _isPlayingChunk = false;
    try {
      await _player.stop();
    } catch (_) {}
    if (!keepError) {
      status = LiveStatus.idle;
      errorMessage = null;
    }
    onUpdate();
  }

  Future<void> dispose() async {
    await disconnect();
    await _playerCompleteSub?.cancel();
    await _recorder.dispose();
    await _player.dispose();
  }
}
