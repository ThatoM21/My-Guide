import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/place_catalog.dart';
import '../services/recognition_api.dart';
import '../theme/app_colors.dart';

class _ChatLine {
  _ChatLine(this.role, this.content, {this.inHistory = true});

  final String role;
  final String content;
  final bool inHistory;
}

/// Pretoria guide used until a photo identifies a catalog landmark.
final Map<String, dynamic> _pretoriaGuide = {
  'title': 'Pretoria',
  'location': 'Pretoria, South Africa',
  'description':
      'Pretoria is the administrative capital of South Africa. MyGuide covers the Union Buildings, Church Square, Freedom Park, the Voortrekker Monument, and the National Zoological Garden.',
};

class FloatingChatbotBox extends StatefulWidget {
  const FloatingChatbotBox({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<FloatingChatbotBox> createState() => _FloatingChatbotBoxState();
}

class _FloatingChatbotBoxState extends State<FloatingChatbotBox> {
  final ImagePicker _picker = ImagePicker();
  final RecognitionApi _api = RecognitionApi();
  final TextEditingController _questionController = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_ChatLine> _messages = [
    _ChatLine(
      'assistant',
      'Hello! Ask me about Pretoria, take a picture, or upload one.',
      inHistory: false,
    ),
  ];

  Map<String, dynamic> _place = _pretoriaGuide;
  bool _busy = false;

  String get _placeTitle => _place['title']?.toString() ?? 'Pretoria';

  @override
  void dispose() {
    _questionController.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<Map<String, String>> _history() {
    return _messages
        .where((line) => line.inHistory && line.content.isNotEmpty)
        .map((line) => {'role': line.role, 'content': line.content})
        .toList();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_busy) return;
    final image = await _picker.pickImage(source: source);
    if (image == null || !mounted) return;

    setState(() {
      _messages.add(
        _ChatLine('user', 'Attached photo: ${image.name}', inHistory: false),
      );
      _busy = true;
    });
    _jumpToEnd();

    try {
      final result = await _api.recognize(image);
      final name = result['landmark']?.toString() ?? 'Unknown';
      if (!mounted) return;
      if (name == 'Unknown') {
        setState(() {
          _messages.add(
            _ChatLine(
              'assistant',
              'I could not identify a landmark in that photo. Try another angle, or ask me about Pretoria.',
            ),
          );
        });
        return;
      }
      final matched = await matchCatalogPlace(name);
      final place = matched ??
          {
            'title': name,
            'description': '',
          };

      _place = place;
      String reply = '';
      try {
        final guided = await _api.guide(result);
        reply = _api.guideText(guided);
      } catch (_) {}
      if (reply.trim().isEmpty) {
        final chat = await _api.chat(place: place, intro: true);
        reply = chat['reply']?.toString() ?? '';
      }
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatLine(
            'assistant',
            reply.trim().isNotEmpty
                ? reply
                : 'I found $_placeTitle. Ask me anything about it.',
          ),
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatLine(
            'assistant',
            'I could not reach the recognition API. ${error.toString()}',
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
      _jumpToEnd();
    }
  }

  Future<void> _send() async {
    final text = _questionController.text.trim();
    if (text.isEmpty || _busy) return;
    _questionController.clear();

    final history = _history();
    setState(() {
      _messages.add(_ChatLine('user', text));
      _busy = true;
    });
    _jumpToEnd();

    try {
      final result = await _api.chat(
        place: _place,
        message: text,
        history: history,
      );
      if (!mounted) return;
      final reply = result['reply']?.toString().trim() ?? '';
      setState(() {
        _messages.add(
          _ChatLine(
            'assistant',
            reply.isEmpty ? 'Qwen did not return a reply.' : reply,
          ),
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatLine(
            'assistant',
            'I could not send that. ${error.toString()}',
          ),
        );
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
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final available = media.size.height - media.viewInsets.bottom - 180;
    final height = available.clamp(220.0, 350.0);

    return Material(
      elevation: 16,
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: height,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.smart_toy, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Place AI Assistant',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        _placeTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: widget.onClose,
                ),
              ],
            ),
            const Divider(color: Colors.white24),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  final mine = message.role == 'user';
                  return Align(
                    alignment:
                        mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(10),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.72,
                      ),
                      decoration: BoxDecoration(
                        color: mine ? AppColors.accent : Colors.white10,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        message.content,
                        style: const TextStyle(color: Colors.white, height: 1.35),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.accent,
                  backgroundColor: Colors.white12,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                  tooltip: 'Take Picture',
                  onPressed: _busy ? null : () => _pickImage(ImageSource.camera),
                ),
                IconButton(
                  icon: const Icon(Icons.photo_library, color: Colors.white),
                  tooltip: 'Upload Picture',
                  onPressed: _busy ? null : () => _pickImage(ImageSource.gallery),
                ),
                Expanded(
                  child: TextField(
                    controller: _questionController,
                    style: const TextStyle(color: Colors.white),
                    enabled: !_busy,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Ask about this place...',
                      hintStyle: TextStyle(color: Colors.white54),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: _busy ? null : _send,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
