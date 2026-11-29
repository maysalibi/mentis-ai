class AppConstants {
  const AppConstants._();

  static const String appName = 'Mentis AI';
  static const String version = '1.0.0';

  static const int maxAttachmentChars = 30000;
  static const int maxAttachmentBytes = 2 * 1024 * 1024;

  static const List<String> textExtensions = [
    'txt', 'md', 'markdown', 'csv', 'json', 'log', 'xml', 'yaml', 'yml',
    'html', 'css', 'js', 'ts', 'dart', 'py', 'java', 'kt', 'sql',
  ];

  static const List<int> tokenChoices = [512, 1024, 2048, 4096, 8192];

  static const List<String> dailyPrompts = [
    'Help me plan a calm, focused day.',
    'Explain something I have always found confusing.',
    'Help me untangle a decision I am weighing.',
    'Give me a gentle journaling prompt for tonight.',
    'Teach me one useful idea in five minutes.',
    'Help me rewrite a message so it sounds kind and clear.',
    'Quiz me on a topic I am studying.',
    'Help me break a big goal into small steps.',
  ];
}
