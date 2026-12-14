import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase setup is required before AI chat can be used.
  }
  runApp(const SarthakAIApp());
}

class SarthakAIApp extends StatelessWidget {
  const SarthakAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sarthak AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7186FF),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF101522),
        useMaterial3: true,
      ),
      home: const ChatPage(),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage(this.text, this.isUser);
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  ChatSession? _chat;
  bool _loading = false;
  String? _setupError;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _initializeAI();
  }

  Future<void> _initializeAI() async {
    try {
      if (Firebase.apps.isEmpty) {
        setState(() => _setupError =
            'Firebase जोडलेले नाही. README मधील Firebase setup पूर्ण करा.');
        return;
      }
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-2.5-flash',
        systemInstruction: Content.text(
          'You are Sarthak AI, a helpful, respectful assistant. '
          'Reply in the language used by the user. Be clear and age-appropriate.'
        ),
      );
      _chat = model.startChat();
      if (mounted) setState(() => _setupError = null);
    } catch (e) {
      if (mounted) {
        setState(() => _setupError =
            'AI सुरू झाले नाही. Firebase configuration तपासा.');
      }
    }
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('sarthak_chat') ?? [];
    if (!mounted) return;
    setState(() {
      for (final item in saved) {
        final split = item.startsWith('U|');
        _messages.add(ChatMessage(item.substring(2), split));
      }
    });
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'sarthak_chat',
      _messages.map((m) => '${m.isUser ? 'U' : 'A'}|${m.text}').toList(),
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _loading) return;
    _controller.clear();
    setState(() {
      _messages.add(ChatMessage(text, true));
      _loading = true;
    });
    _saveHistory();
    _jumpToBottom();

    try {
      if (_chat == null) {
        throw Exception('Firebase setup required');
      }
      final response = await _chat!.sendMessage(Content.text(text));
      final answer = response.text?.trim();
      setState(() {
        _messages.add(ChatMessage(
          (answer == null || answer.isEmpty)
              ? 'मला उत्तर मिळाले नाही. पुन्हा प्रयत्न करा.'
              : answer,
          false,
        ));
      });
      await _saveHistory();
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          'AI शी संपर्क झाला नाही. इंटरनेट आणि Firebase AI Logic सेटअप तपासा.',
          false,
        ));
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _jumpToBottom();
      }
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _clearChat() async {
    setState(() => _messages.clear());
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sarthak_chat');
    await _initializeAI();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: Color(0xFF7186FF),
              child: Icon(Icons.auto_awesome, color: Colors.white, size: 19),
            ),
            SizedBox(width: 10),
            Text('Sarthak AI', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Clear chat',
            onPressed: _clearChat,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_setupError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.withValues(alpha: .4)),
              ),
              child: Text(_setupError!, style: const TextStyle(fontSize: 12)),
            ),
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome,
                              size: 54, color: Color(0xFF91A2FF)),
                          const SizedBox(height: 18),
                          const Text('नमस्कार! मी Sarthak AI',
                              style: TextStyle(
                                  fontSize: 23, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(
                            'तुम्हाला कशात मदत करू शकतो?',
                            style: TextStyle(color: Colors.grey.shade400),
                          ),
                          const SizedBox(height: 20),
                          const Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              _Suggestion('मला इंग्रजी शिकवा'),
                              _Suggestion('Python समजावून सांगा'),
                              _Suggestion('एक ईमेल लिहा'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(14),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      final m = _messages[index];
                      return Align(
                        alignment: m.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 330),
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: m.isUser
                                ? const Color(0xFF4659B8)
                                : const Color(0xFF202A3D),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: SelectableText(m.text),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Sarthak AI ला काही विचारा...',
                        filled: true,
                        fillColor: const Color(0xFF202A3D),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: const Color(0xFF7186FF),
                    child: IconButton(
                      onPressed: _loading ? null : _send,
                      icon: const Icon(Icons.send, color: Colors.white),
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

class _Suggestion extends StatelessWidget {
  final String label;
  const _Suggestion(this.label);

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      onPressed: () {
        final state = context.findAncestorStateOfType<_ChatPageState>();
        if (state != null) {
          state._controller.text = label;
          state._send();
        }
      },
    );
  }
}
