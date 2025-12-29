import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme/app_theme.dart';
import 'pages/home_page.dart';
import 'pages/history_page.dart';
import 'pages/settings_page.dart';



void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OCR Scanner',
      theme: AppTheme.lightTheme,
      home: const OCRPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class OCRPage extends StatefulWidget {
  const OCRPage({super.key});

  @override
  State<OCRPage> createState() => _OCRPageState();
}

class _OCRPageState extends State<OCRPage> {
  String extractedText = "";
  Uint8List? imageBytes;
  bool isLoading = false;
  bool isGeneratingPDF = false;
  List<Map<String, dynamic>> history = [];
  int currentPage = 0; // 0: Home, 1: History, 2: Settings
  String selectedLanguage = 'eng';

  final List<Map<String, String>> languages = [
    {'code': 'eng', 'name': 'English'},
    {'code': 'fra', 'name': 'French'},
    {'code': 'spa', 'name': 'Spanish'},
    {'code': 'deu', 'name': 'German'},
    {'code': 'ita', 'name': 'Italian'},
    {'code': 'ara', 'name': 'Arabic'},
  ];

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList('ocr_history') ?? [];
      setState(() {
        history = historyJson.map((json) => jsonDecode(json) as Map<String, dynamic>).toList();
      });
    } catch (e) {
      debugPrint('Error loading history: $e');
    }
  }

  Future<void> saveToHistory() async {
    if (extractedText.isEmpty) return;

    final record = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'text': extractedText,
      'dateTime': DateTime.now().toIso8601String(),
      'language': selectedLanguage,
      'characterCount': extractedText.length,
      'wordCount': extractedText.trim().isEmpty ? 0 : extractedText.trim().split(' ').length,
    };

    setState(() {
      history.insert(0, record);
      if (history.length > 50) {
        history = history.sublist(0, 50);
      }
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = history.map((record) => jsonEncode(record)).toList();
      await prefs.setStringList('ocr_history', historyJson);
    } catch (e) {
      debugPrint('Error saving history: $e');
    }
  }

  Future<void> clearHistory() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Clear History"),
        content: const Text("Are you sure you want to clear all history?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('ocr_history');
              setState(() {
                history.clear();
              });
              Navigator.pop(context);
              showSnackBar("History cleared");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text("Clear All"),
          ),
        ],
      ),
    );
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Select Image Source",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.camera_alt, color: Theme.of(context).primaryColor),
              ),
              title: const Text("Camera"),
              onTap: () => Navigator.pop(context, ImageSource.camera),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.photo_library, color: Theme.of(context).primaryColor),
              ),
              title: const Text("Gallery"),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final image = await picker.pickImage(source: source);
    if (image == null) return;

    setState(() {
      imageBytes = null;
      extractedText = "";
      isLoading = true;
    });

    try {
      final bytes = await image.readAsBytes();
      setState(() {
        imageBytes = bytes;
      });

      await sendToBackend(bytes);
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      showSnackBar("Failed to load image");
    }
  }

  Future<void> sendToBackend(Uint8List bytes) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('http://127.0.0.1:8000/ocr'),
      );

      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: 'image.png'),
      );

      request.fields['language'] = selectedLanguage;

      final response = await request.send();
      
      if (response.statusCode == 200) {
        final res = await response.stream.bytesToString();
        final data = jsonDecode(res);
        
        setState(() {
          extractedText = data['text'];
          isLoading = false;
        });
        
        await saveToHistory();
        
        if (mounted) {
          showSnackBar("Text extracted successfully!");
        }
      } else {
        throw Exception("Server error: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        extractedText = "Error: Failed to extract text. Please try again.";
        isLoading = false;
      });
      showSnackBar("Failed to extract text");
    }
  }

  Future<void> generatePDF() async {
    if (extractedText.isEmpty && imageBytes == null) return;

    setState(() {
      isGeneratingPDF = true;
    });

    try {
      final pdf = pw.Document();
      final font = await PdfGoogleFonts.openSansRegular();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'OCR Extracted Text',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    font: font,
                  ),
                ),
                pw.Text(
                  'Generated on: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  style: pw.TextStyle(
                    fontSize: 10,
                    font: font,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Divider(),
                pw.SizedBox(height: 20),
                
                if (imageBytes != null)
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Image(
                      pw.MemoryImage(imageBytes!),
                      height: 200,
                      fit: pw.BoxFit.contain,
                    ),
                  ),
                
                if (imageBytes != null) pw.SizedBox(height: 30),
                
                pw.Text(
                  'Extracted Text:',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    font: font,
                  ),
                ),
                pw.SizedBox(height: 10),
                
                pw.Text(
                  extractedText,
                  style: pw.TextStyle(
                    fontSize: 12,
                    font: font,
                    lineSpacing: 1.5,
                  ),
                  textAlign: pw.TextAlign.justify,
                ),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
      );
      
      if (mounted) {
        showSnackBar("PDF generated successfully!");
      }
    } catch (e) {
      showSnackBar("Failed to generate PDF");
    } finally {
      if (mounted) {
        setState(() {
          isGeneratingPDF = false;
        });
      }
    }
  }

  Future<void> exportAsTextFile() async {
    if (extractedText.isEmpty) return;

    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/extracted_text_${DateTime.now().millisecondsSinceEpoch}.txt');
      await file.writeAsString(extractedText);
      
      await Share.shareXFiles([XFile(file.path)], text: 'Extracted Text');
    } catch (e) {
      showSnackBar("Failed to export text file");
    }
  }

  void copyToClipboard() {
    if (extractedText.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: extractedText));
      showSnackBar("Text copied to clipboard!");
    }
  }

  void clearAll() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Clear All"),
        content: const Text("Are you sure you want to clear all data?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                imageBytes = null;
                extractedText = "";
                isLoading = false;
              });
              Navigator.pop(context);
              showSnackBar("Cleared successfully");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text("Clear"),
          ),
        ],
      ),
    );
  }

  void showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          currentPage == 0 ? "OCR Scanner" : 
          currentPage == 1 ? "History" : "Settings",
        ),
        actions: currentPage == 0 ? [
          if (extractedText.isNotEmpty || imageBytes != null)
            IconButton(
              onPressed: clearAll,
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: "Clear all",
            ),
        ] : null,
      ),
      
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentPage,
        onTap: (index) {
          setState(() {
            currentPage = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
      
      body: currentPage == 0 ? HomePage(
        isLoading: isLoading,
        isGeneratingPDF: isGeneratingPDF,
        extractedText: extractedText,
        imageBytes: imageBytes,
        selectedLanguage: selectedLanguage,
        languages: languages,
        onPickImage: pickImage,
        onGeneratePDF: generatePDF,
        onExportText: exportAsTextFile,
        onCopyText: copyToClipboard,
        onLanguageChanged: (value) {
          if (value != null) {
            setState(() {
              selectedLanguage = value;
            });
          }
        },
      ) : currentPage == 1 ? HistoryPage(
        history: history,
        onClearHistory: clearHistory,
        onLoadRecord: (record) {
          setState(() {
            extractedText = record['text'];
            currentPage = 0;
          });
          showSnackBar("Loaded from history");
        },
      ) : SettingsPage(
        selectedLanguage: selectedLanguage,
        languages: languages,
        historyCount: history.length,
        onLanguageChanged: (value) {
          if (value != null) {
            setState(() {
              selectedLanguage = value;
            });
          }
        },
      ),
    );
  }
}