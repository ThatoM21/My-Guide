import 'package:flutter/material.dart';

import '../services/recognition_api.dart';
import '../theme/app_colors.dart';

class LandmarkChatScreen extends StatefulWidget {
  const LandmarkChatScreen({
    super.key,
    required this.place,
    this.initialAssistantMessage,
  });

  final Map<String, dynamic> place;
  final String? initialAssistantMessage;

  @override
  State<LandmarkChatScreen> createState() => _LandmarkChatScreenState();
}

class _LandmarkChatScreenState extends State<LandmarkChatScreen> {
  final _api = RecognitionApi();
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _busy = false;

  String get _title => widget.place['title']?.toString() ?? 'Landmark';

  @override
  void initState() {
    super.initState();
    final intro = widget.initialAssistantMessage?.trim();
    if (intro != null && intro.isNotEmpty) {
      _messages.add({'role': 'assistant', 'content': intro});
    } else {
      _loadIntro();
    }
  }

  Future<void> _loadIntro() async {
    setState(() => _busy = true);
    try {
      final result = await _api.chat(place: widget.place, intro: true);
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': result['reply']?.toString() ?? '',
        });
      });
      _jumpToEnd();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content':
              'I could not reach Qwen yet. You can still ask about $_title using the catalog notes: ${widget.place['description'] ?? ''}',
        });
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    _controller.clear();
    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _busy = true;
    });
    _jumpToEnd();
    try {
      final history = _messages
          .where((m) => m['content']?.isNotEmpty == true)
          .map((m) => {'role': m['role']!, 'content': m['content']!})
          .toList();
      history.removeLast();
      final result = await _api.chat(
        place: widget.place,
        message: text,
        history: history,
      );
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': result['reply']?.toString() ?? '',
        });
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'I could not send that. ${error.toString()}',
        });
      });
    } finally {
      if (mounted) setState(() => _busy = false);
      _jumpToEnd();
    }
  }

  void _jumpToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_title),
            Text(
              widget.place['location']?.toString() ?? 'Pretoria',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final mine = message['role'] == 'user';
                return Align(
                  alignment:
                      mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.8,
                    ),
                    decoration: BoxDecoration(
                      color: mine ? AppColors.accent : AppColors.card,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      message['content'] ?? '',
                      style: const TextStyle(color: Colors.white, height: 1.4),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_busy)
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppColors.accent,
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask about $_title...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: AppColors.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.accent,
                    ),
                    icon: const Icon(Icons.send, color: Colors.white),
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
