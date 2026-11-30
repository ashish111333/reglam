import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../features/glam_routine/models/glam_routine_models.dart';
import '../features/glam_routine/services/product_match_service.dart';
import '../models/selfie_calibration.dart';
import 'web_local_storage_stub.dart'
    if (dart.library.js_interop) 'web_local_storage_web.dart' as web_store;

/// Locally persisted Try-On result paired with its generated [GlamRoutinePlan]
/// and cached step-level [StepProductMatch] recommendations.
class SavedGlamEntry {
  final String id;
  final DateTime createdAt;
  final String lookTitle;
  final String beforeImagePath;
  final String afterImagePath;
  final String nbMakeupPrompt;
  final SelfieCalibration? calibration;
  final GlamRoutinePlan routinePlan;
  final Map<int, List<StepProductMatch>> productsByStep;

  const SavedGlamEntry({
    required this.id,
    required this.createdAt,
    required this.lookTitle,
    required this.beforeImagePath,
    required this.afterImagePath,
    required this.nbMakeupPrompt,
    required this.routinePlan,
    this.calibration,
    this.productsByStep = const {},
  });

  SavedGlamEntry copyWith({
    Map<int, List<StepProductMatch>>? productsByStep,
  }) {
    return SavedGlamEntry(
      id: id,
      createdAt: createdAt,
      lookTitle: lookTitle,
      beforeImagePath: beforeImagePath,
      afterImagePath: afterImagePath,
      nbMakeupPrompt: nbMakeupPrompt,
      routinePlan: routinePlan,
      calibration: calibration,
      productsByStep: productsByStep ?? this.productsByStep,
    );
  }

  Future<Uint8List?> readBeforeBytes() async {
    if (beforeImagePath.startsWith('data:image/')) {
      final comma = beforeImagePath.indexOf(',');
      if (comma > 0) {
        return base64Decode(beforeImagePath.substring(comma + 1));
      }
    }
    if (kIsWeb) return null;
    final file = File(beforeImagePath);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  Future<Uint8List?> readAfterBytes() async {
    if (afterImagePath.startsWith('data:image/')) {
      final comma = afterImagePath.indexOf(',');
      if (comma > 0) {
        return base64Decode(afterImagePath.substring(comma + 1));
      }
    }
    if (kIsWeb) return null;
    final file = File(afterImagePath);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  factory SavedGlamEntry.fromJson(Map<String, dynamic> json) {
    final planMap = json['routinePlan'] as Map<String, dynamic>? ?? const {};
    final calMap = json['calibration'] as Map<String, dynamic>?;
    final prompt = json['nbMakeupPrompt']?.toString() ?? '';
    final title = json['lookTitle']?.toString() ?? 'Custom Glam';
    final plan = planMap.isNotEmpty
        ? GlamRoutinePlan.fromJson(planMap)
        : GlamRoutinePlan.fallback(
            lookTitle: title,
            nbMakeupPrompt: prompt,
          );

    final parsedProducts = <int, List<StepProductMatch>>{};
    final rawProducts = json['productsByStep'];
    if (rawProducts is Map) {
      rawProducts.forEach((key, value) {
        final stepNum = int.tryParse(key.toString());
        if (stepNum != null && value is List) {
          final matchingStep = plan.steps.firstWhere(
            (s) => s.stepNumber == stepNum,
            orElse: () => plan.steps.first,
          );
          final list = value.whereType<Map<String, dynamic>>().toList();
          if (list.isNotEmpty) {
            parsedProducts[stepNum] = [
              for (var i = 0; i < list.length; i++)
                StepProductMatch.fromJson(
                  list[i],
                  index: i,
                  step: matchingStep,
                ),
            ];
          }
        }
      });
    }

    return SavedGlamEntry(
      id: json['id']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      lookTitle: title,
      beforeImagePath: json['beforeImagePath']?.toString() ?? '',
      afterImagePath: json['afterImagePath']?.toString() ?? '',
      nbMakeupPrompt: prompt,
      calibration: calMap != null ? SelfieCalibration.fromJson(calMap) : null,
      routinePlan: plan,
      productsByStep: parsedProducts,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'lookTitle': lookTitle,
    'beforeImagePath': beforeImagePath,
    'afterImagePath': afterImagePath,
    'nbMakeupPrompt': nbMakeupPrompt,
    'calibration': calibration?.toJson(),
    'routinePlan': routinePlan.toJson(),
    'productsByStep': {
      for (final entry in productsByStep.entries)
        entry.key.toString(): entry.value.map((m) => m.toJson()).toList(),
    },
  };
}

/// On-device store persisting Try-On before/after images, generated
/// [GlamRoutinePlan]s, and fetched [StepProductMatch] lists locally.
class LocalGlamStore {
  static final LocalGlamStore instance = LocalGlamStore();
  static const int maxStoredEntries = 40;
  static const String _webStorageKey = 'reglam_saved_glams_v1';

  final Future<Directory> Function()? _rootDirectoryProvider;
  final ValueNotifier<int> version = ValueNotifier<int>(0);

  LocalGlamStore({Future<Directory> Function()? rootDirectoryProvider})
    : _rootDirectoryProvider = rootDirectoryProvider;

  Future<Directory> _baseDir() async {
    final docs = _rootDirectoryProvider != null
        ? await _rootDirectoryProvider()
        : await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/reglam_local');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> _imagesDir() async {
    final base = await _baseDir();
    final dir = Directory('${base.path}/images');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _indexFile() async {
    final base = await _baseDir();
    return File('${base.path}/index.json');
  }

  /// Loads all saved Try-On + routine entries sorted newest-first.
  Future<List<SavedGlamEntry>> loadEntries() async {
    if (kIsWeb) {
      try {
        final raw = web_store.readWebLocalStorage(_webStorageKey);
        if (raw == null || raw.trim().isEmpty) return const [];
        final decoded = jsonDecode(raw);
        if (decoded is! List) return const [];
        final entries = <SavedGlamEntry>[];
        for (final item in decoded.whereType<Map<String, dynamic>>()) {
          final entry = SavedGlamEntry.fromJson(item);
          if (entry.id.isNotEmpty && entry.afterImagePath.isNotEmpty) {
            entries.add(entry);
          }
        }
        entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return entries;
      } catch (e) {
        debugPrint('LocalGlamStore web load error: $e');
        return const [];
      }
    }
    try {
      final indexFile = await _indexFile();
      if (!await indexFile.exists()) return const [];
      final raw = await indexFile.readAsString();
      if (raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];

      final entries = <SavedGlamEntry>[];
      for (final item in decoded.whereType<Map<String, dynamic>>()) {
        final entry = SavedGlamEntry.fromJson(item);
        if (entry.id.isNotEmpty && await File(entry.afterImagePath).exists()) {
          entries.add(entry);
        }
      }
      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return entries;
    } catch (e) {
      debugPrint('LocalGlamStore load error: $e');
      return const [];
    }
  }

  /// Saves a completed Try-On (`beforeBytes`, `afterBytes`) and its generated
  /// [plan] locally so both Recents and Routines persist across restarts.
  Future<SavedGlamEntry> saveTryOn({
    required Uint8List beforeBytes,
    required Uint8List afterBytes,
    required String nbMakeupPrompt,
    required GlamRoutinePlan plan,
    SelfieCalibration? calibration,
    Map<int, List<StepProductMatch>> productsByStep = const {},
  }) async {
    if (kIsWeb) {
      final now = DateTime.now();
      final id = 'glam_${now.microsecondsSinceEpoch}';
      final entry = SavedGlamEntry(
        id: id,
        createdAt: now,
        lookTitle: plan.lookTitle,
        beforeImagePath: 'data:image/jpeg;base64,${base64Encode(beforeBytes)}',
        afterImagePath: 'data:image/jpeg;base64,${base64Encode(afterBytes)}',
        nbMakeupPrompt: nbMakeupPrompt,
        routinePlan: plan,
        calibration: calibration,
        productsByStep: productsByStep,
      );
      final existing = await loadEntries();
      final updated = [entry, ...existing];
      // Evict oldest entries if browser localStorage quota is tight.
      while (updated.length > 1) {
        final ok = web_store.writeWebLocalStorage(
          _webStorageKey,
          jsonEncode(updated.map((e) => e.toJson()).toList()),
        );
        if (ok) break;
        updated.removeLast();
      }
      if (updated.length == 1) {
        web_store.writeWebLocalStorage(
          _webStorageKey,
          jsonEncode(updated.map((e) => e.toJson()).toList()),
        );
      }
      version.value++;
      return entry;
    }
    final imgDir = await _imagesDir();
    final now = DateTime.now();
    final id = 'glam_${now.microsecondsSinceEpoch}';
    final beforePath = '${imgDir.path}/${id}_before.jpg';
    final afterPath = '${imgDir.path}/${id}_after.jpg';

    await Future.wait([
      File(beforePath).writeAsBytes(beforeBytes, flush: true),
      File(afterPath).writeAsBytes(afterBytes, flush: true),
    ]);

    final entry = SavedGlamEntry(
      id: id,
      createdAt: now,
      lookTitle: plan.lookTitle,
      beforeImagePath: beforePath,
      afterImagePath: afterPath,
      nbMakeupPrompt: nbMakeupPrompt,
      calibration: calibration,
      routinePlan: plan,
      productsByStep: productsByStep,
    );

    final existing = await loadEntries();
    final updated = [entry, ...existing];

    if (updated.length > maxStoredEntries) {
      final evicted = updated.sublist(maxStoredEntries);
      updated.removeRange(maxStoredEntries, updated.length);
      for (final old in evicted) {
        await _deleteEntryFiles(old);
      }
    }

    await _writeIndex(updated);
    version.value++;
    return entry;
  }

  /// Persists fetched product matches for [stepNumber] inside an existing local
  /// [SavedGlamEntry] so reopening from Saved Glams works 100% offline.
  Future<void> saveStepProducts({
    required String entryId,
    required int stepNumber,
    required List<StepProductMatch> matches,
  }) async {
    if (entryId.isEmpty || matches.isEmpty) return;
    final existing = await loadEntries();
    final idx = existing.indexWhere((e) => e.id == entryId);
    if (idx < 0) return;

    final current = existing[idx];
    final nextMap = Map<int, List<StepProductMatch>>.of(current.productsByStep);
    nextMap[stepNumber] = List<StepProductMatch>.unmodifiable(matches);
    existing[idx] = current.copyWith(productsByStep: nextMap);

    await _writeIndex(existing);
    version.value++;
  }

  /// Deletes a single local Try-On + routine entry and its image files.
  Future<void> deleteEntry(String id) async {
    final existing = await loadEntries();
    final target = existing.where((e) => e.id == id).toList();
    final remaining = existing.where((e) => e.id != id).toList();
    for (final entry in target) {
      await _deleteEntryFiles(entry);
    }
    await _writeIndex(remaining);
    version.value++;
  }

  Future<void> _writeIndex(List<SavedGlamEntry> entries) async {
    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    if (kIsWeb) {
      web_store.writeWebLocalStorage(_webStorageKey, encoded);
      return;
    }
    final indexFile = await _indexFile();
    await indexFile.writeAsString(encoded, flush: true);
  }

  Future<void> _deleteEntryFiles(SavedGlamEntry entry) async {
    if (kIsWeb) return;
    try {
      final b = File(entry.beforeImagePath);
      if (await b.exists()) await b.delete();
      final a = File(entry.afterImagePath);
      if (await a.exists()) await a.delete();
    } catch (_) {}
  }
}
