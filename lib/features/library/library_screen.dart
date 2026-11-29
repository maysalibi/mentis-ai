import 'package:flutter/material.dart';

import '../../core/widgets/screen_header.dart';
import 'documents_tab.dart';
import 'knowledge_tab.dart';

/// Document Library and Knowledge Library in one tab.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ScreenHeader(
          title: 'Library',
          subtitle: 'Your documents and saved knowledge',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('Documents'), icon: Icon(Icons.picture_as_pdf_outlined)),
                ButtonSegment(value: 1, label: Text('Knowledge'), icon: Icon(Icons.lightbulb_outline)),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
        ),
        Expanded(child: _tab == 0 ? const DocumentsTab() : const KnowledgeTab()),
      ],
    );
  }
}
