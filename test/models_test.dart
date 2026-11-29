import 'package:flutter_test/flutter_test.dart';
import 'package:mentis_ai/core/utils/validators.dart';
import 'package:mentis_ai/data/models/app_settings.dart';
import 'package:mentis_ai/data/models/conversation.dart';
import 'package:mentis_ai/data/models/message.dart';

void main() {
  test('conversation survives a JSON round trip', () {
    final now = DateTime(2026, 11, 27, 10, 30);
    final convo = Conversation(
      id: 'c1',
      title: 'Hello',
      personaId: 'mentis',
      createdAt: now,
      updatedAt: now,
      pinned: true,
      messages: [
        ChatMessage(id: 'm1', role: MessageRole.user, content: 'Hi', createdAt: now),
        ChatMessage(id: 'm2', role: MessageRole.assistant, content: 'Hello!', createdAt: now),
      ],
    );
    final restored = Conversation.fromJson(convo.toJson());
    expect(restored.id, 'c1');
    expect(restored.pinned, isTrue);
    expect(restored.messages.length, 2);
    expect(restored.messages.last.isUser, isFalse);
  });

  test('attachment text is included in the API payload only', () {
    final msg = ChatMessage(
      id: 'm',
      role: MessageRole.user,
      content: 'Summarise this',
      createdAt: DateTime(2026),
      attachmentName: 'notes.txt',
      attachmentText: 'secret body',
    );
    expect(msg.content, 'Summarise this');
    expect(msg.apiText, contains('notes.txt'));
    expect(msg.apiText, contains('secret body'));
  });

  test('settings fall back to the provider default model', () {
    const s = AppSettings();
    expect(s.model, AiProvider.anthropic.defaultModel);
    final custom = s.copyWith(models: {'anthropic': 'my-model'});
    expect(custom.model, 'my-model');
    expect(AppSettings.fromJson(custom.toJson()).model, 'my-model');
  });

  test('validators', () {
    expect(validateApiKey(''), isNotNull);
    expect(validateApiKey('has space inside key'), isNotNull);
    expect(validateApiKey('sk-valid-key-123'), isNull);
    expect(validateBaseUrl('http://insecure.example'), isNotNull);
    expect(validateBaseUrl('https://api.example.com/v1'), isNull);
    expect(validateBaseUrl(''), isNull);
  });
}
