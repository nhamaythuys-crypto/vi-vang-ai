import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class AudioService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  String? _currentRecordPath;
  bool _isRecording = false;
  bool _isPlaying = false;

  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;
  Stream<PlayerState> get playerStateStream => _player.onPlayerStateChanged;

  AudioService() {
    _player.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
    });
  }

  Future<bool> ensureMicPermission() async {
    var status = await Permission.microphone.status;
    if (status.isGranted) return true;
    status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<bool> startRecordingWav() async {
    final ok = await ensureMicPermission();
    if (!ok) return false;

    final dir = await getTemporaryDirectory();
    _currentRecordPath =
        '${dir.path}/vivang_stt_${DateTime.now().millisecondsSinceEpoch}.wav';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: _currentRecordPath!,
    );
    _isRecording = true;
    return true;
  }

  Future<Uint8List?> stopRecordingWav() async {
    if (!_isRecording) return null;
    final path = await _recorder.stop();
    _isRecording = false;
    final targetPath = path ?? _currentRecordPath;
    if (targetPath == null) return null;
    final file = File(targetPath);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    try {
      await file.delete();
    } catch (_) {}
    return bytes;
  }

  Future<void> cancelRecording() async {
    if (!_isRecording) return;
    await _recorder.cancel();
    _isRecording = false;
  }

  Future<void> playWavBytes(Uint8List wavBytes) async {
    await stopPlayback();
    final dir = await getTemporaryDirectory();
    final tempFile = File(
      '${dir.path}/vivang_play_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    await tempFile.writeAsBytes(wavBytes, flush: true);
    _isPlaying = true;
    await _player.play(DeviceFileSource(tempFile.path));
  }

  Future<void> stopPlayback() async {
    _isPlaying = false;
    await _player.stop();
  }

  /// Wraps raw 16-bit signed LE mono PCM bytes into a playable WAV container.
  static Uint8List wrapPcmInWav(
    Uint8List pcmBytes, {
    int sampleRate = 24000,
    int channels = 1,
    int bitsPerSample = 16,
  }) {
    final byteRate = sampleRate * channels * (bitsPerSample ~/ 8);
    final blockAlign = channels * (bitsPerSample ~/ 8);
    final dataLength = pcmBytes.length;
    final fileLength = 36 + dataLength;

    final header = ByteData(44);
    // RIFF
    header.setUint8(0, 0x52); // R
    header.setUint8(1, 0x49); // I
    header.setUint8(2, 0x46); // F
    header.setUint8(3, 0x46); // F
    header.setUint32(4, fileLength, Endian.little);
    // WAVE
    header.setUint8(8, 0x57); // W
    header.setUint8(9, 0x41); // A
    header.setUint8(10, 0x56); // V
    header.setUint8(11, 0x45); // E
    // fmt 
    header.setUint8(12, 0x66); // f
    header.setUint8(13, 0x6D); // m
    header.setUint8(14, 0x74); // t
    header.setUint8(15, 0x20); // space
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // PCM format
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    // data
    header.setUint8(36, 0x64); // d
    header.setUint8(37, 0x61); // a
    header.setUint8(38, 0x74); // t
    header.setUint8(39, 0x61); // a
    header.setUint32(40, dataLength, Endian.little);

    final out = Uint8List(44 + dataLength);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataLength, pcmBytes);
    return out;
  }

  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
  }
}
