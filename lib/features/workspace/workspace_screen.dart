import 'package:flutter/material.dart';

import '../../core/utils/navigation.dart';
import '../../core/widgets/screen_header.dart';
import '../history/history_screen.dart';
import '../modes/modes_screen.dart';

/// AI Workspace: conversations (history) and modes in one place.
class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ScreenHeader(
          title: 'AI Workspace',
          subtitle: 'Chat with Claude, OpenAI or Gemini',
          actions: [
            IconButton.filledTonal(
              tooltip: 'New chat',
              onPressed: () => startChat(context),
              icon: const Icon(Icons.add_comment_outlined),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('Conversations'), icon: Icon(Icons.forum_outlined)),
                ButtonSegment(value: 1, label: Text('Modes'), icon: Icon(Icons.auto_awesome_outlined)),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
        ),
        Expanded(
          child: _tab == 0
              ? const HistoryScreen(embedded: true)
              : const ModesScreen(embedded: true),
        ),
      ],
    );
  }
}
