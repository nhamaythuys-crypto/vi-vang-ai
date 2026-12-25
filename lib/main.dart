import 'dart:async';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'models/recipe.dart';
import 'screens/chat_screen.dart';
import 'screens/library_settings_screen.dart';
import 'screens/live_screen.dart';
import 'screens/studio_screen.dart';
import 'services/audio_service.dart';
import 'services/gemini_service.dart';
import 'services/storage_service.dart';
import 'theme.dart';
import 'widgets/recipe_detail_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ViVangApp());
}

class ViVangApp extends StatelessWidget {
  const ViVangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vị Vàng AI',
      debugShowCheckedModeBanner: false,
      theme: buildViVangTheme(),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final StorageService _storage = StorageService();
  final GeminiService _gemini = GeminiService();
  final AudioService _audio = AudioService();

  StreamSubscription<PlayerState>? _playerSub;

  int _tabIndex = 0;
  AppSettings _settings = const AppSettings();
  List<Recipe> _savedRecipes = [];
  List<ChatMessage> _chatMessages = [];
  String? _lastInteractionId;
  Recipe? _liveRecipeContext;

  bool _isGeneratingRecipe = false;
  bool _isSendingChat = false;
  bool _isRecordingVoice = false;
  bool _isTranscribing = false;
  String? _speakingMessageId;
  bool _isSpeakingRecipe = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _playerSub = _audio.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state == PlayerState.completed || state == PlayerState.stopped) {
        setState(() {
          _speakingMessageId = null;
          _isSpeakingRecipe = false;
        });
      }
    });
  }

  Future<void> _loadInitialData() async {
    final settings = await _storage.loadSettings();
    final saved = await _storage.loadSavedRecipes();
    final chat = await _storage.loadChatHistory();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _savedRecipes = saved;
      _chatMessages = chat;
    });
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _audio.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.terracotta : AppColors.espresso,
        content: Text(message),
      ),
    );
  }

  Future<void> _saveSettings(AppSettings updated) async {
    await _storage.saveSettings(updated);
    if (!mounted) return;
    setState(() => _settings = updated);
  }

  void _toggleSaveRecipe(Recipe recipe) {
    final exists = _savedRecipes.any((r) => r.id == recipe.id);
    setState(() {
      if (exists) {
        _savedRecipes.removeWhere((r) => r.id == recipe.id);
      } else {
        _savedRecipes.insert(0, recipe);
      }
    });
    _storage.saveRecipes(_savedRecipes);
    _showSnack(exists ? 'Đã bỏ khỏi sổ tay' : 'Đã lưu công thức vào sổ tay');
  }

  void _deleteSavedRecipe(String id) {
    setState(() {
      _savedRecipes.removeWhere((r) => r.id == id);
    });
    _storage.saveRecipes(_savedRecipes);
    _showSnack('Đã xóa công thức khỏi sổ tay');
  }

  void _openRecipe(Recipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModalState) {
            return RecipeDetailScreen(
              recipe: recipe,
              isSaved: _savedRecipes.any((r) => r.id == recipe.id),
              onToggleSave: () {
                _toggleSaveRecipe(recipe);
                setModalState(() {});
              },
              isSpeaking: _isSpeakingRecipe,
              onSpeak: (text) async {
                setModalState(() => _isSpeakingRecipe = true);
                setState(() => _isSpeakingRecipe = true);
                try {
                  final wav = await _gemini.synthesizeSpeech(
                    settings: _settings,
                    text: text,
                  );
                  await _audio.playWavBytes(wav);
                } catch (e) {
                  setModalState(() => _isSpeakingRecipe = false);
                  setState(() => _isSpeakingRecipe = false);
                  _showSnack(e.toString(), isError: true);
                }
              },
              onStopSpeech: () {
                _audio.stopPlayback();
                setModalState(() => _isSpeakingRecipe = false);
                setState(() => _isSpeakingRecipe = false);
              },
              onAskChef: (r) {
                Navigator.of(ctx).pop();
                setState(() => _tabIndex = 1);
                _sendChatMessage(
                  'Dựa trên công thức "${r.title}" (tỷ lệ vàng: ${r.goldenRatioFormula}), hãy gợi ý 2 biến tấu nâng tầm hương vị và mẹo chuẩn bị nhanh nhất.',
                );
              },
              onOpenLive: (r) {
                Navigator.of(ctx).pop();
                setState(() {
                  _liveRecipeContext = r;
                  _tabIndex = 2;
                });
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _generateRecipe({
    required String prompt,
    required String category,
    required String cuisineOrStyle,
    required String cookingStyle,
    required int servings,
    required TasteProfile targetTaste,
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
    String imageAnalysisMode = 'dish',
  }) async {
    if (!_settings.hasApiKey) {
      _showSnack(
        'Bạn chưa nhập Gemini API key. Hãy vào tab Sổ tay để gắn key trước nhé!',
        isError: true,
      );
      setState(() => _tabIndex = 3);
      return;
    }

    setState(() => _isGeneratingRecipe = true);
    try {
      final recipe = await _gemini.generateGoldenRecipe(
        settings: _settings,
        prompt: prompt,
        category: category,
        cuisineOrStyle: cuisineOrStyle,
        cookingStyle: cookingStyle,
        servings: servings,
        targetTaste: targetTaste,
        imageBytes: imageBytes,
        imageMimeType: imageMimeType,
        imageAnalysisMode: imageAnalysisMode,
      );
      setState(() {
        _savedRecipes.insert(0, recipe);
      });
      await _storage.saveRecipes(_savedRecipes);
      if (!mounted) return;
      _openRecipe(recipe);
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isGeneratingRecipe = false);
    }
  }

  Future<String?> _toggleVoiceInput() async {
    if (_isRecordingVoice) {
      setState(() {
        _isRecordingVoice = false;
        _isTranscribing = true;
      });
      try {
        final wavBytes = await _audio.stopRecordingWav();
        if (wavBytes == null || wavBytes.length < 1000) {
          _showSnack('Chưa thu được giọng nói rõ. Bạn thử nói lại nhé.');
          return null;
        }
        final text = await _gemini.transcribeAudio(
          settings: _settings,
          audioBytes: wavBytes,
        );
        if (text.isEmpty) {
          _showSnack('Không nhận diện được lời nói. Vui lòng thử lại.');
          return null;
        }
        return text;
      } catch (e) {
        _showSnack(e.toString(), isError: true);
        return null;
      } finally {
        if (mounted) setState(() => _isTranscribing = false);
      }
    }

    if (!_settings.hasApiKey) {
      _showSnack(
          'Hãy nhập Gemini API key ở tab Sổ tay để dùng nhận diện giọng nói.',
          isError: true);
      setState(() => _tabIndex = 3);
      return null;
    }

    final ok = await _audio.startRecordingWav();
    if (!ok) {
      _showSnack('Cần cấp quyền Micro để ghi âm giọng nói.', isError: true);
      return null;
    }
    setState(() => _isRecordingVoice = true);
    _showSnack('Đang ghi âm... Bấm lại nút Micro để dừng và chuyển thành chữ.');
    return null;
  }

  Future<void> _sendChatMessage(
    String text, {
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
  }) async {
    if (!_settings.hasApiKey) {
      _showSnack('Hãy nhập Gemini API key ở tab Sổ tay để trò chuyện cùng AI.',
          isError: true);
      setState(() => _tabIndex = 3);
      return;
    }

    final userMsg = ChatMessage(
      id: 'u-${DateTime.now().microsecondsSinceEpoch}',
      isUser: true,
      text: text,
      timestamp: DateTime.now(),
      hasImage: imageBytes != null,
    );
    setState(() {
      _chatMessages.add(userMsg);
      _isSendingChat = true;
    });
    await _storage.saveChatHistory(_chatMessages);

    try {
      final result = await _gemini.sendChatMessage(
        settings: _settings,
        message: text,
        previousInteractionId: _lastInteractionId,
        imageBytes: imageBytes,
        imageMimeType: imageMimeType,
      );
      _lastInteractionId = result.interactionId;
      final aiMsg = ChatMessage(
        id: 'a-${DateTime.now().microsecondsSinceEpoch}',
        isUser: false,
        text: result.text,
        timestamp: DateTime.now(),
      );
      if (!mounted) return;
      setState(() {
        _chatMessages.add(aiMsg);
      });
      await _storage.saveChatHistory(_chatMessages);
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isSendingChat = false);
    }
  }

  Future<void> _speakChatMessage(String msgId, String text) async {
    if (!_settings.hasApiKey) {
      _showSnack('Hãy gắn Gemini API key để dùng giọng đọc TTS.', isError: true);
      return;
    }
    setState(() => _speakingMessageId = msgId);
    try {
      final wav = await _gemini.synthesizeSpeech(
        settings: _settings,
        text: text,
      );
      await _audio.playWavBytes(wav);
    } catch (e) {
      if (mounted) setState(() => _speakingMessageId = null);
      _showSnack(e.toString(), isError: true);
    }
  }

  void _stopSpeech() {
    _audio.stopPlayback();
    setState(() {
      _speakingMessageId = null;
      _isSpeakingRecipe = false;
    });
  }

  void _resetChat() {
    setState(() {
      _chatMessages.clear();
      _lastInteractionId = null;
    });
    _storage.clearChatHistory();
  }

  String get _appBarTitle {
    switch (_tabIndex) {
      case 0:
        return 'Vị Vàng AI';
      case 1:
        return 'Bếp Trưởng AI';
      case 2:
        return 'Live Bếp Trưởng';
      default:
        return 'Sổ Tay & Cài Đặt';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      StudioScreen(
        settings: _settings,
        isGenerating: _isGeneratingRecipe,
        isRecordingPrompt: _isRecordingVoice,
        isTranscribingPrompt: _isTranscribing,
        sampleRecipes: kStarterRecipes,
        onGenerate: _generateRecipe,
        onToggleVoicePrompt: _toggleVoiceInput,
        onOpenRecipe: _openRecipe,
        onOpenSettings: () => setState(() => _tabIndex = 3),
      ),
      ChatScreen(
        messages: _chatMessages,
        isSending: _isSendingChat,
        isRecording: _isRecordingVoice,
        isTranscribing: _isTranscribing,
        speakingMessageId: _speakingMessageId,
        onSend: _sendChatMessage,
        onToggleVoice: _toggleVoiceInput,
        onSpeakMessage: _speakChatMessage,
        onStopSpeech: _stopSpeech,
        onResetChat: _resetChat,
      ),
      LiveScreen(
        settings: _settings,
        activeRecipe: _liveRecipeContext,
        onClearRecipeContext: () => setState(() => _liveRecipeContext = null),
        onOpenSettings: () => setState(() => _tabIndex = 3),
      ),
      LibrarySettingsScreen(
        settings: _settings,
        savedRecipes: _savedRecipes,
        sampleRecipes: kStarterRecipes,
        onSaveSettings: _saveSettings,
        onVerifyKey: (key, model) =>
            _gemini.verifyApiKey(apiKey: key, model: model),
        onOpenRecipe: _openRecipe,
        onDeleteSaved: _deleteSavedRecipe,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (_tabIndex == 0) ...[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.espresso,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.balance_rounded,
                  size: 16,
                  color: AppColors.goldBright,
                ),
              ),
              const SizedBox(width: 9),
            ],
            Text(_appBarTitle),
          ],
        ),
        actions: [
          if (_tabIndex != 3)
            IconButton(
              tooltip: 'Cài đặt API Key',
              icon: Icon(
                Icons.settings_outlined,
                color: _settings.hasApiKey
                    ? AppColors.textPrimary
                    : AppColors.goldDeep,
              ),
              onPressed: () => setState(() => _tabIndex = 3),
            ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome_rounded),
              label: 'Tạo món',
            ),
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded),
              label: 'Bếp Trưởng',
            ),
            NavigationDestination(
              icon: Icon(Icons.graphic_eq_rounded),
              selectedIcon: Icon(Icons.graphic_eq_rounded),
              label: 'Live Voice',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Sổ tay',
            ),
          ],
        ),
      ),
    );
  }
}
