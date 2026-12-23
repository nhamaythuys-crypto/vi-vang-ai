import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../services/gemini_live_service.dart';
import '../theme.dart';

class LiveScreen extends StatefulWidget {
  final AppSettings settings;
  final Recipe? activeRecipe;
  final VoidCallback onClearRecipeContext;
  final VoidCallback onOpenSettings;

  const LiveScreen({
    super.key,
    required this.settings,
    required this.activeRecipe,
    required this.onClearRecipeContext,
    required this.onOpenSettings,
  });

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with SingleTickerProviderStateMixin {
  late final GeminiLiveService _live;
  late final AnimationController _pulseCtrl;
  final TextEditingController _textCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _live = GeminiLiveService(onUpdate: () {
      if (mounted) setState(() {});
    });
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _textCtrl.dispose();
    _live.dispose();
    super.dispose();
  }

  String get _statusLabel {
    switch (_live.status) {
      case LiveStatus.idle:
        return 'Sẵn sàng trò chuyện rảnh tay';
      case LiveStatus.connecting:
        return 'Đang kết nối Gemini 4 Live...';
      case LiveStatus.listening:
        return _live.isMicMuted
            ? 'Đã tạm tắt micro'
            : 'Đang lắng nghe bạn nói...';
      case LiveStatus.speaking:
        return 'Bếp Trưởng đang trả lời...';
      case LiveStatus.error:
        return 'Có lỗi kết nối';
    }
  }

  Color get _orbColor {
    switch (_live.status) {
      case LiveStatus.idle:
        return AppColors.espressoSoft;
      case LiveStatus.connecting:
        return AppColors.gold;
      case LiveStatus.listening:
        return _live.isMicMuted ? AppColors.textMuted : AppColors.herb;
      case LiveStatus.speaking:
        return AppColors.goldBright;
      case LiveStatus.error:
        return AppColors.terracotta;
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _live.isConnected || _live.status == LiveStatus.connecting;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          if (widget.activeRecipe != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.menu_book_rounded,
                      size: 18, color: AppColors.goldDeep),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Đang gắn ngữ cảnh: ${widget.activeRecipe!.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.8,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDeep,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded,
                        size: 16, color: AppColors.goldDeep),
                    onPressed: widget.onClearRecipeContext,
                  ),
                ],
              ),
            ),

          // Center Orb Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.espresso, Color(0xFF2B2118)],
              ),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              children: [
                const Text(
                  'GEMINI 4 LIVE · ÂM THANH 2 CHIỀU',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.goldBright,
                  ),
                ),
                const SizedBox(height: 18),
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (context, child) {
                    final scale = active
                        ? 1.0 + _pulseCtrl.value * (_live.status == LiveStatus.speaking ? 0.16 : 0.08)
                        : 1.0;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 138 * scale,
                          height: 138 * scale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _orbColor.withValues(alpha: active ? 0.18 : 0.08),
                          ),
                        ),
                        Container(
                          width: 102,
                          height: 102,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _orbColor,
                            boxShadow: [
                              BoxShadow(
                                color: _orbColor.withValues(alpha: 0.45),
                                blurRadius: active ? 28 : 10,
                                spreadRadius: active ? 4 : 0,
                              ),
                            ],
                          ),
                          child: Icon(
                            _live.status == LiveStatus.speaking
                                ? Icons.graphic_eq_rounded
                                : (_live.isMicMuted
                                    ? Icons.mic_off_rounded
                                    : Icons.mic_rounded),
                            size: 42,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  _statusLabel,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (_live.errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _live.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFFFFB4A8),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 6),
                  Text(
                    'Đeo tai nghe khi nấu để âm thanh rõ & không bị vọng micro.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.2,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (!widget.settings.hasApiKey)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.goldBright,
                      foregroundColor: AppColors.espresso,
                    ),
                    onPressed: widget.onOpenSettings,
                    icon: const Icon(Icons.key_rounded, size: 18),
                    label: const Text('Nhập API key để bắt đầu'),
                  )
                else
                  Wrap(
                    spacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      if (active)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white30),
                          ),
                          onPressed: _live.toggleMute,
                          icon: Icon(
                            _live.isMicMuted
                                ? Icons.mic_off_rounded
                                : Icons.mic_rounded,
                            size: 18,
                          ),
                          label: Text(_live.isMicMuted ? 'Bật mic' : 'Tắt mic'),
                        ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: active
                              ? AppColors.terracotta
                              : AppColors.goldBright,
                          foregroundColor: active ? Colors.white : AppColors.espresso,
                        ),
                        onPressed: active
                            ? () => _live.disconnect()
                            : () => _live.connect(
                                  settings: widget.settings,
                                  activeRecipe: widget.activeRecipe,
                                ),
                        icon: Icon(
                          active ? Icons.call_end_rounded : Icons.call_rounded,
                          size: 19,
                        ),
                        label: Text(active ? 'Kết thúc' : 'Bắt đầu trò chuyện'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Live transcript
          Expanded(
            child: Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Text(
                      'Phụ đề trực tiếp',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: _live.transcript.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'Khi bạn nói chuyện với Live Bếp Trưởng, phụ đề cả hai chiều sẽ hiển thị tại đây.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: _live.transcript.length,
                            itemBuilder: (context, i) {
                              final item = _live.transcript[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Column(
                                  crossAxisAlignment: item.isUser
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.isUser ? 'Bạn' : 'Vị Vàng AI',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: item.isUser
                                            ? AppColors.herb
                                            : AppColors.goldDeep,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: item.isUser
                                            ? AppColors.herbSoft
                                            : AppColors.surfaceWarm,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        item.text,
                                        style: const TextStyle(
                                            fontSize: 13.5, height: 1.4),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  if (_live.isConnected)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _textCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Hoặc gõ nhanh vào phiên live...',
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                              ),
                              onSubmitted: (v) {
                                _live.sendText(v);
                                _textCtrl.clear();
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.espresso,
                              foregroundColor: AppColors.goldBright,
                            ),
                            icon: const Icon(Icons.send_rounded, size: 18),
                            onPressed: () {
                              _live.sendText(_textCtrl.text);
                              _textCtrl.clear();
                            },
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
