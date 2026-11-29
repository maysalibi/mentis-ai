import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/persona.dart';
import 'providers.dart';

class PersonasNotifier extends Notifier<List<Persona>> {
  @override
  List<Persona> build() => [
        ...BuiltInPersonas.all,
        ...ref.read(storageServiceProvider).loadCustomPersonas(),
      ];

  Persona byId(String id) => state.firstWhere(
        (p) => p.id == id,
        orElse: () => BuiltInPersonas.mentis,
      );

  Persona? byIdOrNull(String id) {
    for (final p in state) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> upsert(Persona persona) async {
    final list = [...state];
    final i = list.indexWhere((p) => p.id == persona.id);
    if (i >= 0) {
      list[i] = persona;
    } else {
      list.add(persona);
    }
    state = list;
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((p) => p.id != id).toList();
    await _persist();
  }

  Future<void> _persist() => ref
      .read(storageServiceProvider)
      .saveCustomPersonas(state.where((p) => p.isCustom).toList());
}

final personasProvider =
    NotifierProvider<PersonasNotifier, List<Persona>>(PersonasNotifier.new);
