import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/place_catalog.dart';
import '../screens/landmark_chat_screen.dart';
import '../services/api_config.dart';
import '../services/recognition_api.dart';
import '../theme/app_colors.dart';

class SearchBarWidget extends StatefulWidget {
  const SearchBarWidget({super.key, this.onChatBotTap});

  final VoidCallback? onChatBotTap;

  @override
  State<SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<SearchBarWidget> {
  final ImagePicker _picker = ImagePicker();
  final RecognitionApi _api = RecognitionApi();
  bool _recognizing = false;

  Future<void> _pick(ImageSource source) async {
    final image = await _picker.pickImage(source: source);
    if (image == null || !mounted) return;
    setState(() => _recognizing = true);
    try {
      final result = await _api.recognize(image);
      final name = result['landmark']?.toString() ?? 'Unknown';
      if (name == 'Unknown') {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No landmark was identified in that photo.')),
        );
        return;
      }
      final matched = await matchCatalogPlace(name);
      final place = matched ??
          {
            'title': name,
            'description': '',
          };
      String? intro;
      try {
        final guided = await _api.guide(result);
        final text = _api.guideText(guided);
        if (text.trim().isNotEmpty) intro = text;
      } catch (_) {}
      if (intro == null) {
        final chat = await _api.chat(place: place, intro: true);
        intro = chat['reply']?.toString();
      }
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LandmarkChatScreen(
            place: place,
            initialAssistantMessage: intro,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not reach the recognition API at ${ApiConfig.recognitionBase}. $error',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _recognizing = false);
    }
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.white),
                title: const Text(
                  'Take photo',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pick(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.white),
                title: const Text(
                  'Choose from gallery',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pick(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      height: 55,
      decoration: BoxDecoration(
        color: AppColors.searchBar,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 18),
          const Expanded(
            child: Text(
              'Scan a landmark',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ),
          if (_recognizing)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            GestureDetector(
              onTap: _showImageOptions,
              child: Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          GestureDetector(
            onTap: widget.onChatBotTap,
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.smart_toy,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
