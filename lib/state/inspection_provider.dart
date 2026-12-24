import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/inspection.dart';
import '../services/media_service.dart';
import '../services/pdf_service.dart';
import '../services/storage_service.dart';

const _uuid = Uuid();

final storageServiceProvider = Provider<StorageService>((ref) => StorageService());
final mediaServiceProvider = Provider<MediaService>((ref) => MediaService());
final pdfServiceProvider = Provider<PdfService>((ref) => PdfService());

/// Exposes the latest local persistence outcome (errors/warnings) so the UI
/// never fails silently when approaching or exceeding the 4.5 MB storage cap.
final storageSaveResultProvider = StateProvider<StorageSaveResult?>((ref) => null);

final inspectionProvider =
    StateNotifierProvider<InspectionController, InspectionReport>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return InspectionController(
    storage,
    onSaveResult: (result) {
      ref.read(storageSaveResultProvider.notifier).state = result;
    },
  );
});

class InspectionController extends StateNotifier<InspectionReport> {
  InspectionController(
    this._storage, {
    void Function(StorageSaveResult)? onSaveResult,
    Duration saveDebounce = const Duration(milliseconds: 350),
  })  : _onSaveResult = onSaveResult,
        _saveDebounce = saveDebounce,
        super(InspectionReport.empty()) {
    _hydrate();
  }

  final StorageService _storage;
  final void Function(StorageSaveResult)? _onSaveResult;
  final Duration _saveDebounce;

  Timer? _debounceTimer;
  bool _hasLocalEdits = false;
  StorageSaveResult? _lastSaveResult;

  StorageSaveResult? get lastSaveResult => _lastSaveResult;

  Future<void> _hydrate() async {
    final loaded = await _storage.loadReport();
    if (loaded != null && mounted && !_hasLocalEdits) {
      state = loaded;
    }
  }

  Future<StorageSaveResult> _persistNow(InspectionReport report) async {
    final res = await _storage.saveReport(report);
    _lastSaveResult = res;
    if (mounted) {
      _onSaveResult?.call(res);
    }
    return res;
  }

  /// Flushes any pending debounced save immediately (useful in tests or before export).
  Future<StorageSaveResult> flushSave() async {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    return _persistNow(state);
  }

  void _commit(InspectionReport next, {bool immediate = true}) {
    _hasLocalEdits = true;
    final stamped = next.copyWith(updatedAt: DateTime.now().toIso8601String());
    state = stamped;
    _debounceTimer?.cancel();
    if (immediate || _saveDebounce == Duration.zero) {
      unawaited(_persistNow(stamped));
    } else {
      _debounceTimer = Timer(_saveDebounce, () {
        if (mounted) {
          unawaited(_persistNow(state));
        }
      });
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  bool setMode(InspectionMode mode) {
    if (state.isLocked) return false;
    _commit(state.copyWith(mode: mode));
    return true;
  }

  bool loadDemoData() {
    if (state.isLocked) return false;
    _commit(InspectionReport.demo());
    return true;
  }

  bool resetEmpty() {
    if (state.isLocked) return false;
    _commit(InspectionReport.empty());
    return true;
  }

  Future<StorageSaveResult?> replaceReport(InspectionReport report) async {
    if (state.isLocked) return null;
    _hasLocalEdits = true;
    _debounceTimer?.cancel();
    final stamped = report.copyWith(updatedAt: DateTime.now().toIso8601String());
    state = stamped;
    return _persistNow(stamped);
  }

  void updateMeta(PropertyMeta meta) {
    if (state.isLocked) return;
    _commit(state.copyWith(meta: meta), immediate: false);
  }

  void updateMeter(UtilityMeter updated) {
    if (state.isLocked) return;
    final meters = state.meters
        .map((m) => m.id == updated.id ? updated : m)
        .toList(growable: false);
    _commit(state.copyWith(meters: meters), immediate: false);
  }

  void updateKey(KeyItem updated) {
    if (state.isLocked) return;
    final keys = state.keys
        .map((k) => k.id == updated.id ? updated : k)
        .toList(growable: false);
    _commit(state.copyWith(keys: keys));
  }

  void addKey(String name) {
    if (state.isLocked || name.trim().isEmpty) return;
    final next = [
      ...state.keys,
      KeyItem(id: _uuid.v4(), name: name.trim(), moveInCount: 1, moveOutCount: 1),
    ];
    _commit(state.copyWith(keys: next));
  }

  void removeKey(String keyId) {
    if (state.isLocked) return;
    _commit(state.copyWith(keys: state.keys.where((k) => k.id != keyId).toList()));
  }

  void addRoom(String name) {
    if (state.isLocked || name.trim().isEmpty) return;
    final nextRooms = [
      ...state.rooms,
      RoomSection(
        id: _uuid.v4(),
        name: name.trim(),
        items: [
          InspectionItem(id: _uuid.v4(), name: '墙面与地面'),
          InspectionItem(id: _uuid.v4(), name: '门窗与照明'),
        ],
      ),
    ];
    _commit(state.copyWith(rooms: nextRooms));
  }

  void removeRoom(String roomId) {
    if (state.isLocked) return;
    _commit(
      state.copyWith(rooms: state.rooms.where((r) => r.id != roomId).toList()),
    );
  }

  void addItem(String roomId, String name) {
    if (state.isLocked || name.trim().isEmpty) return;
    final nextRooms = state.rooms.map((room) {
      if (room.id != roomId) return room;
      return room.copyWith(
        items: [
          ...room.items,
          InspectionItem(id: _uuid.v4(), name: name.trim()),
        ],
      );
    }).toList();
    _commit(state.copyWith(rooms: nextRooms));
  }

  void removeItem(String roomId, String itemId) {
    if (state.isLocked) return;
    final nextRooms = state.rooms.map((room) {
      if (room.id != roomId) return room;
      return room.copyWith(
        items: room.items.where((i) => i.id != itemId).toList(),
      );
    }).toList();
    _commit(state.copyWith(rooms: nextRooms));
  }

  void updateItem(String roomId, InspectionItem updated) {
    if (state.isLocked) return;
    final nextRooms = state.rooms.map((room) {
      if (room.id != roomId) return room;
      return room.copyWith(
        items: room.items.map((i) => i.id == updated.id ? updated : i).toList(),
      );
    }).toList();
    _commit(state.copyWith(rooms: nextRooms), immediate: false);
  }

  void addPhoto(String roomId, String itemId, PhotoAttachment photo) {
    if (state.isLocked) return;
    final nextRooms = state.rooms.map((room) {
      if (room.id != roomId) return room;
      return room.copyWith(
        items: room.items.map((item) {
          if (item.id != itemId) return item;
          return item.copyWith(photos: [...item.photos, photo]);
        }).toList(),
      );
    }).toList();
    _commit(state.copyWith(rooms: nextRooms));
  }

  void removePhoto(String roomId, String itemId, String photoId) {
    if (state.isLocked) return;
    final nextRooms = state.rooms.map((room) {
      if (room.id != roomId) return room;
      return room.copyWith(
        items: room.items.map((item) {
          if (item.id != itemId) return item;
          return item.copyWith(
            photos: item.photos.where((p) => p.id != photoId).toList(),
          );
        }).toList(),
      );
    }).toList();
    _commit(state.copyWith(rooms: nextRooms));
  }

  void saveLandlordSignature(String base64Png) {
    if (state.isLocked) return;
    _commit(
      state.copyWith(
        signatures: state.signatures.copyWith(
          landlordPngBase64: base64Png,
          landlordSignedAt: DateTime.now().toIso8601String(),
        ),
      ),
    );
  }

  void clearLandlordSignature() {
    if (state.isLocked) return;
    _commit(
      state.copyWith(
        signatures: state.signatures.copyWith(clearLandlord: true),
      ),
    );
  }

  void saveTenantSignature(String base64Png) {
    if (state.isLocked) return;
    _commit(
      state.copyWith(
        signatures: state.signatures.copyWith(
          tenantPngBase64: base64Png,
          tenantSignedAt: DateTime.now().toIso8601String(),
        ),
      ),
    );
  }

  void clearTenantSignature() {
    if (state.isLocked) return;
    _commit(
      state.copyWith(
        signatures: state.signatures.copyWith(clearTenant: true),
      ),
    );
  }

  void lockRecord() {
    _commit(state.copyWith(isLocked: true));
  }

  /// Explicit unlock clears lock state; optionally clears existing signatures to prevent silent tampering.
  void unlockRecord({bool clearSignatures = false}) {
    _commit(
      state.copyWith(
        isLocked: false,
        signatures: clearSignatures ? const SignatureRecord() : state.signatures,
      ),
    );
  }
}
