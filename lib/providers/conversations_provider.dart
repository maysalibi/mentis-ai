import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/conversation.dart';
import 'providers.dart';

class ConversationsNotifier extends Notifier<List<Conversation>> {
  @override
  List<Conversation> build() {
    final list = ref.read(storageServiceProvider).loadConversations();
    list.sort(_compare);
    return list;
  }

  static int _compare(Conversation a, Conversation b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    return b.updatedAt.compareTo(a.updatedAt);
  }

  Conversation? find(String id) {
    for (final c in state) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> upsert(Conversation c) async {
    final list = [...state];
    final i = list.indexWhere((x) => x.id == c.id);
    if (i >= 0) {
      list[i] = c;
    } else {
      list.add(c);
    }
    list.sort(_compare);
    state = list;
    await ref.read(storageServiceProvider).saveConversation(c);
  }

  Future<void> remove(String id) async {
    state = state.where((c) => c.id != id).toList();
    await ref.read(storageServiceProvider).deleteConversation(id);
  }

  Future<void> rename(String id, String title) async {
    final c = find(id);
    if (c == null) return;
    await upsert(c.copyWith(title: title.trim()));
  }

  Future<void> togglePin(String id) async {
    final c = find(id);
    if (c == null) return;
    await upsert(c.copyWith(pinned: !c.pinned));
  }

  Future<void> clearAll() async {
    state = const [];
    await ref.read(storageServiceProvider).clearConversations();
  }
}

final conversationsProvider =
    NotifierProvider<ConversationsNotifier, List<Conversation>>(ConversationsNotifier.new);
