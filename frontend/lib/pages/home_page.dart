import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:translator/translator.dart';

class HomePage extends StatefulWidget {
  final bool isLoading;
  final bool isGeneratingPDF;
  final String extractedText;
  final Uint8List? imageBytes;
  final String selectedLanguage;
  final List<Map<String, String>> languages;
  final VoidCallback onPickImage;
  final VoidCallback onGeneratePDF;
  final VoidCallback onExportText;
  final VoidCallback onCopyText;
  final ValueChanged<String?> onLanguageChanged;

  const HomePage({
    super.key,
    required this.isLoading,
    required this.isGeneratingPDF,
    required this.extractedText,
    required this.imageBytes,
    required this.selectedLanguage,
    required this.languages,
    required this.onPickImage,
    required this.onGeneratePDF,
    required this.onExportText,
    required this.onCopyText,
    required this.onLanguageChanged,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FlutterTts flutterTts = FlutterTts();
  final GoogleTranslator translator = GoogleTranslator();
  
  bool isSpeaking = false;
  bool isTranslating = false;
  String? translatedText;

  @override
  void initState() {
    super.initState();
    initTts();
  }

  Future<void> initTts() async {
    await flutterTts.setLanguage("en-US");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);

    flutterTts.setStartHandler(() {
      setState(() {
        isSpeaking = true;
      });
    });

    flutterTts.setCompletionHandler(() {
      setState(() {
        isSpeaking = false;
      });
    });

    flutterTts.setErrorHandler((msg) {
      setState(() {
        isSpeaking = false;
      });
    });
  }

  Future<void> speak() async {
    final textToSpeak = translatedText ?? widget.extractedText;
    if (textToSpeak.isNotEmpty) {
      await flutterTts.speak(textToSpeak);
    }
  }

  Future<void> stop() async {
    await flutterTts.stop();
    setState(() {
      isSpeaking = false;
    });
  }

  Future<void> translateText() async {
    if (widget.extractedText.isEmpty) return;

    setState(() {
      isTranslating = true;
    });

    try {
      // Basic mapping for demo purposes. In a real app, mapping ISO codes might be needed.
      // 'eng' -> 'en', 'fra' -> 'fr', etc.
      String targetLang = 'en'; 
      if (widget.selectedLanguage == 'fra') targetLang = 'fr';
      if (widget.selectedLanguage == 'spa') targetLang = 'es';
      if (widget.selectedLanguage == 'deu') targetLang = 'de';
      if (widget.selectedLanguage == 'ita') targetLang = 'it';
      if (widget.selectedLanguage == 'ara') targetLang = 'ar';

      // Example: Translate to English if detected is not English, or translate to selected language
      // For this demo: Translate to the selected language code logic
      
      final translation = await translator.translate(widget.extractedText, to: targetLang);
      
      setState(() {
        translatedText = translation.text;
        isTranslating = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Translated to ${widget.selectedLanguage}")),
      );
    } catch (e) {
      setState(() {
        isTranslating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Translation failed")),
      );
    }
  }

  void resetTranslation() {
    setState(() {
      translatedText = null;
    });
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Header Section
            _buildLanguageCard(theme),
            const SizedBox(height: 24),

            // Main Actions
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.isLoading ? null : widget.onPickImage,
                    icon: widget.isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.add_photo_alternate_rounded),
                    label: Text(widget.isLoading ? "Processing..." : "Pick Image"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Secondary Actions
            if (widget.extractedText.isNotEmpty || widget.imageBytes != null)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: (widget.extractedText.isEmpty) || widget.isGeneratingPDF ? null : widget.onGeneratePDF,
                      icon: const Icon(Icons.picture_as_pdf_rounded),
                      label: Text(widget.isGeneratingPDF ? "Generating..." : "PDF"),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: widget.extractedText.isEmpty ? null : widget.onExportText,
                      icon: const Icon(Icons.save_alt_rounded),
                      label: const Text("Save txt"),
                    ),
                    const SizedBox(width: 12),
                    // TTS Button
                    IconButton.filledTonal(
                      onPressed: widget.extractedText.isEmpty 
                        ? null 
                        : (isSpeaking ? stop : speak),
                      icon: Icon(isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded),
                      tooltip: isSpeaking ? "Stop Speaking" : "Read Aloud",
                    ),
                    const SizedBox(width: 8),
                    // Translate Button
                    IconButton.filledTonal(
                      onPressed: widget.extractedText.isEmpty || isTranslating 
                        ? null 
                        : (translatedText == null ? translateText : resetTranslation),
                      icon: isTranslating 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(translatedText == null ? Icons.translate_rounded : Icons.undo_rounded),
                      tooltip: translatedText == null ? "Translate" : "Undo Translation",
                    ),
                    const SizedBox(width: 8),
                     IconButton.filledTonal(
                      onPressed: widget.extractedText.isEmpty ? null : widget.onCopyText, 
                      icon: const Icon(Icons.copy_rounded),
                      tooltip: "Copy Text",
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 30),

            // Content Area
            if (widget.isLoading)
              _buildLoadingState(theme)
            else if (widget.imageBytes == null && widget.extractedText.isEmpty)
              _buildEmptyState(theme)
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.imageBytes != null) _buildImagePreview(theme),
                  if (widget.imageBytes != null && widget.extractedText.isNotEmpty) const SizedBox(height: 24),
                  if (widget.extractedText.isNotEmpty) _buildTextResult(theme),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.translate_rounded, color: theme.primaryColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Recognition Language", style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: widget.selectedLanguage,
                      isDense: true,
                      isExpanded: true,
                      icon: Icon(Icons.arrow_drop_down_rounded, color: theme.primaryColor),
                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                      items: widget.languages.map((lang) {
                        return DropdownMenuItem(
                          value: lang['code'],
                          child: Text(lang['name']!),
                        );
                      }).toList(),
                      onChanged: widget.onLanguageChanged,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Original Image", style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(maxHeight: 300),
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.withOpacity(0.2)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Image.memory(
              widget.imageBytes!,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextResult(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              translatedText != null ? "Translated Result" : "Extracted Text", 
              style: theme.textTheme.titleMedium
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Confidence: High", // Placeholder for now
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.green),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.primaryColor.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color: theme.primaryColor.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SelectableText(
            translatedText ?? widget.extractedText,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.primaryColor.withOpacity(0.05),
              ),
              child: Icon(Icons.document_scanner_rounded, size: 64, color: theme.primaryColor.withOpacity(0.5)),
            ),
            const SizedBox(height: 24),
            Text("Ready to Scan", style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              "Upload an image to start extracting text",
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildLoadingState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text("Analyzing Image...", style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              "This may take a few seconds",
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
