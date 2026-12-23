import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../theme.dart';

class ChatScreen extends StatefulWidget {
  final List<ChatMessage> messages;
  final bool isSending;
  final bool isRecording;
  final bool isTranscribing;
  final String? speakingMessageId;
  final Future<void> Function(String text) onSend;
  final Future<String?> Function() onToggleVoice;
  final Future<void> Function(String msgId, String text) onSpeakMessage;
  final VoidCallback onStopSpeech;
  final VoidCallback onResetChat;

  const ChatScreen({
    super.key,
    required this.messages,
    required this.isSending,
    required this.isRecording,
    required this.isTranscribing,
    required this.speakingMessageId,
    required this.onSend,
    required this.onToggleVoice,
    required this.onSpeakMessage,
    required this.onStopSpeech,
    required this.onResetChat,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  static const _quickPrompts = [
    'Tỷ lệ vàng cho nước sốt salad Vinaigrette là gì?',
    'Cocktail chua ngọt nào dễ pha tại nhà nhất?',
    'Món kho của tôi bị hơi mặn và gắt đường, sửa sao?',
    'Cách cân bằng Umami cho món chay không dùng bột ngọt?',
  ];

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.messages.length != oldWidget.messages.length || widget.isSending) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent + 120,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit([String? preset]) async {
    final text = (preset ?? _inputCtrl.text).trim();
    if (text.isEmpty || widget.isSending) return;
    if (preset == null) _inputCtrl.clear();
    await widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 6),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Hỏi đáp mọi kỹ thuật nấu, pha chế & cứu lệch vị',
                  style: TextStyle(fontSize: 12.8, color: AppColors.textSecondary),
                ),
              ),
              if (widget.messages.isNotEmpty)
                TextButton.icon(
                  onPressed: widget.onResetChat,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Chat mới'),
                ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: widget.messages.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.gold.withValues(alpha: 0.25)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              size: 36, color: AppColors.goldDeep),
                          SizedBox(height: 10),
                          Text(
                            'Bếp Trưởng & Master Bartender AI',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Nhập chữ hoặc bấm Micro để hỏi về tỷ lệ gia vị, thay thế nguyên liệu, ghép đồ uống – món ăn hoặc xử lý lỗi khi đang đứng bếp.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.2,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Gợi ý hỏi nhanh',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    ..._quickPrompts.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              dense: true,
                              leading: const Icon(Icons.tips_and_updates_rounded,
                                  color: AppColors.goldDeep, size: 19),
                              title: Text(p, style: const TextStyle(fontSize: 13.2)),
                              trailing: const Icon(Icons.arrow_forward_ios_rounded,
                                  size: 13, color: AppColors.textMuted),
                              onTap: () => _submit(p),
                            ),
                          ),
                        )),
                  ],
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  itemCount: widget.messages.length + (widget.isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == widget.messages.length) {
                      return const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.gold,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Bếp Trưởng đang cân chỉnh câu trả lời...',
                                style: TextStyle(
                                  fontSize: 12.8,
                                  color: AppColors.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final msg = widget.messages[index];
                    final isPlayingThis = widget.speakingMessageId == msg.id;
                    return Align(
                      alignment:
                          msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.84,
                        ),
                        padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
                        decoration: BoxDecoration(
                          color: msg.isUser ? AppColors.espresso : AppColors.surface,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
                            bottomRight: Radius.circular(msg.isUser ? 4 : 18),
                          ),
                          border: msg.isUser
                              ? null
                              : Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectableText(
                              msg.text,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.48,
                                color: msg.isUser
                                    ? const Color(0xFFFBEED0)
                                    : AppColors.textPrimary,
                              ),
                            ),
                            if (!msg.isUser) ...[
                              const SizedBox(height: 6),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  if (isPlayingThis) {
                                    widget.onStopSpeech();
                                  } else {
                                    widget.onSpeakMessage(msg.id, msg.text);
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 3),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isPlayingThis
                                            ? Icons.stop_circle_rounded
                                            : Icons.volume_up_rounded,
                                        size: 16,
                                        color: isPlayingThis
                                            ? AppColors.terracotta
                                            : AppColors.goldDeep,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isPlayingThis ? 'Dừng đọc' : 'Nghe trả lời',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: isPlayingThis
                                              ? AppColors.terracotta
                                              : AppColors.goldDeep,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        // Bottom Composer
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                IconButton(
                  tooltip: widget.isRecording ? 'Dừng ghi âm' : 'Nói để nhập câu hỏi',
                  style: IconButton.styleFrom(
                    backgroundColor: widget.isRecording
                        ? AppColors.terracotta
                        : AppColors.goldSoft,
                    foregroundColor:
                        widget.isRecording ? Colors.white : AppColors.goldDeep,
                  ),
                  onPressed: widget.isTranscribing
                      ? null
                      : () async {
                          final text = await widget.onToggleVoice();
                          if (text != null && text.isNotEmpty) {
                            await _submit(text);
                          }
                        },
                  icon: widget.isTranscribing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          widget.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                          size: 20,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      hintText: 'Hỏi Bếp Trưởng AI...',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.espresso,
                    foregroundColor: AppColors.goldBright,
                  ),
                  onPressed: widget.isSending ? null : _submit,
                  icon: const Icon(Icons.send_rounded, size: 19),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
