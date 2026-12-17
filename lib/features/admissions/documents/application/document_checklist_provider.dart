import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_storage_keys.dart';

import 'package:flutter_application_1/features/admissions/documents/domain/admission_document.dart';

class DocumentChecklistNotifier extends AsyncNotifier<Set<String>> {
  EducationLevel get level => ref.watch(documentChecklistLevelProvider);
  String get _storageKey =>
      '${AppStorageKeys.admissionChecklistPrefix}${level.name}';

  @override
  Future<Set<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_storageKey)?.toSet() ?? {};
  }

  Future<void> toggle(String id, bool value) async {
    final next = {...?state.value};
    value ? next.add(id) : next.remove(id);
    state = AsyncData(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, next.toList());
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
