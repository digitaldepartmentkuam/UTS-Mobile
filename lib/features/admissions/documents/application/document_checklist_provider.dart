import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/features/admissions/documents/domain/admission_document.dart';

class DocumentChecklistNotifier extends AsyncNotifier<Set<String>> {
  EducationLevel get level => ref.watch(documentChecklistLevelProvider);

  @override
  Future<Set<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('admission_checklist_${level.name}')?.toSet() ??
        {};
  }

  Future<void> toggle(String id, bool value) async {
    final next = {...?state.value};
    value ? next.add(id) : next.remove(id);
    state = AsyncData(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'admission_checklist_${level.name}',
      next.toList(),
    );
  }
}

class DocumentChecklistLevelNotifier extends Notifier<EducationLevel> {
  @override
  EducationLevel build() => EducationLevel.bachelor;
  void change(EducationLevel value) => state = value;
}

final documentChecklistLevelProvider =
    NotifierProvider<DocumentChecklistLevelNotifier, EducationLevel>(
      DocumentChecklistLevelNotifier.new,
    );

final documentChecklistProvider =
    AsyncNotifierProvider<DocumentChecklistNotifier, Set<String>>(
      DocumentChecklistNotifier.new,
    );
