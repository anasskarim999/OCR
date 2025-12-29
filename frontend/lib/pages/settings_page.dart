import 'package:flutter/material.dart';


class SettingsPage extends StatelessWidget {
  final String selectedLanguage;
  final List<Map<String, String>> languages;
  final ValueChanged<String?> onLanguageChanged;
  final int historyCount;

  const SettingsPage({
    super.key,
    required this.selectedLanguage,
    required this.languages,
    required this.onLanguageChanged,
    required this.historyCount,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionHeader(context, "Preferences"),
        const SizedBox(height: 12),
        _buildSettingsCard(
          context,
          child: Column(
            children: [
              _buildSettingItem(
                context,
                icon: Icons.language_rounded,
                title: "Default Language",
                subtitle: "Set the default language for OCR",
                trailing: DropdownButton<String>(
                  value: selectedLanguage,
                  underline: const SizedBox(),
                  items: languages.map((lang) {
                    return DropdownMenuItem(
                      value: lang['code'],
                      child: Text(lang['name']!),
                    );
                  }).toList(),
                  onChanged: onLanguageChanged,
                ),
              ),

            ],
          ),
        ),

        const SizedBox(height: 32),
        
        _buildSectionHeader(context, "About"),
        const SizedBox(height: 12),
        _buildSettingsCard(
          context,
          child: Column(
            children: [
              _buildSettingItem(
                context,
                icon: Icons.info_outline_rounded,
                title: "Version",
                trailing: const Text("1.0.0", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const Divider(height: 1, indent: 56),
              _buildSettingItem(
                context,
                icon: Icons.storage_rounded,
                title: "Stored Items",
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "$historyCount",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).primaryColor,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: child,
    );
  }

  Widget _buildSettingItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: Colors.grey[700]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
