import 'dart:convert';

import 'package:uuid/uuid.dart';

const _uuid = Uuid();

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

enum InspectionMode {
  moveIn,
  moveOut;

  String get label => switch (this) {
        InspectionMode.moveIn => '入住交接',
        InspectionMode.moveOut => '退房对比',
      };

  static InspectionMode fromJson(String? value) =>
      value == 'moveOut' ? InspectionMode.moveOut : InspectionMode.moveIn;
}

enum ItemCondition {
  good,
  worn,
  damaged,
  na;

  String get label => switch (this) {
        ItemCondition.good => '完好',
        ItemCondition.worn => '轻微磨损',
        ItemCondition.damaged => '损坏',
        ItemCondition.na => '不适用',
      };

  /// Lower rank means better condition; used to detect worsened items at move-out.
  int get severity => switch (this) {
        ItemCondition.na => -1,
        ItemCondition.good => 0,
        ItemCondition.worn => 1,
        ItemCondition.damaged => 2,
      };

  static ItemCondition fromJson(String? value) {
    return switch (value) {
      'good' => ItemCondition.good,
      'worn' => ItemCondition.worn,
      'damaged' => ItemCondition.damaged,
      'na' => ItemCondition.na,
      _ => ItemCondition.good,
    };
  }
}

class PropertyMeta {
  const PropertyMeta({
    this.address = '',
    this.unit = '',
    this.landlordName = '',
    this.landlordPhone = '',
    this.tenantName = '',
    this.tenantPhone = '',
    this.monthlyRent = '',
    this.depositAmount = '',
    this.leaseStart = '',
    this.leaseEnd = '',
    this.moveInDate = '',
    this.moveOutDate = '',
    this.remarks = '',
  });

  final String address;
  final String unit;
  final String landlordName;
  final String landlordPhone;
  final String tenantName;
  final String tenantPhone;
  final String monthlyRent;
  final String depositAmount;
  final String leaseStart;
  final String leaseEnd;
  final String moveInDate;
  final String moveOutDate;
  final String remarks;

  PropertyMeta copyWith({
    String? address,
    String? unit,
    String? landlordName,
    String? landlordPhone,
    String? tenantName,
    String? tenantPhone,
    String? monthlyRent,
    String? depositAmount,
    String? leaseStart,
    String? leaseEnd,
    String? moveInDate,
    String? moveOutDate,
    String? remarks,
  }) {
    return PropertyMeta(
      address: address ?? this.address,
      unit: unit ?? this.unit,
      landlordName: landlordName ?? this.landlordName,
      landlordPhone: landlordPhone ?? this.landlordPhone,
      tenantName: tenantName ?? this.tenantName,
      tenantPhone: tenantPhone ?? this.tenantPhone,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      depositAmount: depositAmount ?? this.depositAmount,
      leaseStart: leaseStart ?? this.leaseStart,
      leaseEnd: leaseEnd ?? this.leaseEnd,
      moveInDate: moveInDate ?? this.moveInDate,
      moveOutDate: moveOutDate ?? this.moveOutDate,
      remarks: remarks ?? this.remarks,
    );
  }

  Map<String, dynamic> toJson() => {
        'address': address,
        'unit': unit,
        'landlordName': landlordName,
        'landlordPhone': landlordPhone,
        'tenantName': tenantName,
        'tenantPhone': tenantPhone,
        'monthlyRent': monthlyRent,
        'depositAmount': depositAmount,
        'leaseStart': leaseStart,
        'leaseEnd': leaseEnd,
        'moveInDate': moveInDate,
        'moveOutDate': moveOutDate,
        'remarks': remarks,
      };

  factory PropertyMeta.fromJson(Map<String, dynamic> json) => PropertyMeta(
        address: json['address'] as String? ?? '',
        unit: json['unit'] as String? ?? '',
        landlordName: json['landlordName'] as String? ?? '',
        landlordPhone: json['landlordPhone'] as String? ?? '',
        tenantName: json['tenantName'] as String? ?? '',
        tenantPhone: json['tenantPhone'] as String? ?? '',
        monthlyRent: json['monthlyRent'] as String? ?? '',
        depositAmount: json['depositAmount'] as String? ?? '',
        leaseStart: json['leaseStart'] as String? ?? '',
        leaseEnd: json['leaseEnd'] as String? ?? '',
        moveInDate: json['moveInDate'] as String? ?? '',
        moveOutDate: json['moveOutDate'] as String? ?? '',
        remarks: json['remarks'] as String? ?? '',
      );
}

class UtilityMeter {
  const UtilityMeter({
    required this.id,
    required this.name,
    required this.unit,
    this.meterNo = '',
    this.moveInReading = '',
    this.moveOutReading = '',
    this.note = '',
  });

  final String id;
  final String name;
  final String unit;
  final String meterNo;
  final String moveInReading;
  final String moveOutReading;
  final String note;

  /// Returns `退房 - 入住` if both values are finite valid numbers, otherwise null.
  double? get delta {
    final start = double.tryParse(moveInReading.trim());
    final end = double.tryParse(moveOutReading.trim());
    if (start == null || end == null || !start.isFinite || !end.isFinite) {
      return null;
    }
    final difference = end - start;
    return difference.isFinite ? difference : null;
  }

  String get formattedDelta {
    final d = delta;
    if (d == null || !(d * 100).isFinite) return '—';
    final normalized = (d * 100).round() / 100;
    final isWhole = (normalized - normalized.truncateToDouble()).abs() < 1e-9;
    final rounded = normalized.toStringAsFixed(isWhole ? 0 : 2);
    return '$rounded $unit';
  }

  UtilityMeter copyWith({
    String? id,
    String? name,
    String? unit,
    String? meterNo,
    String? moveInReading,
    String? moveOutReading,
    String? note,
  }) {
    return UtilityMeter(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      meterNo: meterNo ?? this.meterNo,
      moveInReading: moveInReading ?? this.moveInReading,
      moveOutReading: moveOutReading ?? this.moveOutReading,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'unit': unit,
        'meterNo': meterNo,
        'moveInReading': moveInReading,
        'moveOutReading': moveOutReading,
        'note': note,
      };

  factory UtilityMeter.fromJson(Map<String, dynamic> json) => UtilityMeter(
        id: json['id'] as String? ?? _uuid.v4(),
        name: json['name'] as String? ?? '',
        unit: json['unit'] as String? ?? '',
        meterNo: json['meterNo'] as String? ?? '',
        moveInReading: json['moveInReading'] as String? ?? '',
        moveOutReading: json['moveOutReading'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );
}

class KeyItem {
  const KeyItem({
    required this.id,
    required this.name,
    this.moveInCount = 0,
    this.moveOutCount = 0,
    this.note = '',
  });

  final String id;
  final String name;
  final int moveInCount;
  final int moveOutCount;
  final String note;

  int get diff => moveOutCount - moveInCount;

  KeyItem copyWith({
    String? id,
    String? name,
    int? moveInCount,
    int? moveOutCount,
    String? note,
  }) {
    return KeyItem(
      id: id ?? this.id,
      name: name ?? this.name,
      moveInCount: moveInCount ?? this.moveInCount,
      moveOutCount: moveOutCount ?? this.moveOutCount,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'moveInCount': moveInCount,
        'moveOutCount': moveOutCount,
        'note': note,
      };

  factory KeyItem.fromJson(Map<String, dynamic> json) => KeyItem(
        id: json['id'] as String? ?? _uuid.v4(),
        name: json['name'] as String? ?? '',
        moveInCount: _asInt(json['moveInCount']),
        moveOutCount: _asInt(json['moveOutCount']),
        note: json['note'] as String? ?? '',
      );
}

class PhotoAttachment {
  const PhotoAttachment({
    required this.id,
    required this.base64Data,
    required this.timestampIso,
    required this.stage,
    this.caption = '',
    this.mimeType = '',
    this.byteSize = 0,
    this.width,
    this.height,
  });

  final String id;
  final String base64Data;
  final String timestampIso;
  final InspectionMode stage;
  final String caption;
  final String mimeType;
  final int byteSize;
  final int? width;
  final int? height;

  Map<String, dynamic> toJson() => {
        'id': id,
        'base64Data': base64Data,
        'timestampIso': timestampIso,
        'stage': stage.name,
        'caption': caption,
        if (mimeType.isNotEmpty) 'mimeType': mimeType,
        if (byteSize > 0) 'byteSize': byteSize,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
      };

  factory PhotoAttachment.fromJson(Map<String, dynamic> json) =>
      PhotoAttachment(
        id: json['id'] as String? ?? _uuid.v4(),
        base64Data: json['base64Data'] as String? ?? '',
        timestampIso: json['timestampIso'] as String? ?? '',
        stage: InspectionMode.fromJson(json['stage'] as String?),
        caption: json['caption'] as String? ?? '',
        mimeType: json['mimeType'] as String? ?? '',
        byteSize: _asInt(json['byteSize']),
        width: json['width'] == null ? null : _asInt(json['width']),
        height: json['height'] == null ? null : _asInt(json['height']),
      );
}

class InspectionItem {
  const InspectionItem({
    required this.id,
    required this.name,
    this.moveInCondition = ItemCondition.good,
    this.moveOutCondition = ItemCondition.good,
    this.moveInNote = '',
    this.moveOutNote = '',
    this.photos = const [],
  });

  final String id;
  final String name;
  final ItemCondition moveInCondition;
  final ItemCondition moveOutCondition;
  final String moveInNote;
  final String moveOutNote;
  final List<PhotoAttachment> photos;

  /// True when move-out condition is strictly worse than move-in condition.
  bool get isWorsened {
    if (moveInCondition == ItemCondition.na ||
        moveOutCondition == ItemCondition.na) {
      return false;
    }
    return moveOutCondition.severity > moveInCondition.severity;
  }

  InspectionItem copyWith({
    String? id,
    String? name,
    ItemCondition? moveInCondition,
    ItemCondition? moveOutCondition,
    String? moveInNote,
    String? moveOutNote,
    List<PhotoAttachment>? photos,
  }) {
    return InspectionItem(
      id: id ?? this.id,
      name: name ?? this.name,
      moveInCondition: moveInCondition ?? this.moveInCondition,
      moveOutCondition: moveOutCondition ?? this.moveOutCondition,
      moveInNote: moveInNote ?? this.moveInNote,
      moveOutNote: moveOutNote ?? this.moveOutNote,
      photos: photos ?? this.photos,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'moveInCondition': moveInCondition.name,
        'moveOutCondition': moveOutCondition.name,
        'moveInNote': moveInNote,
        'moveOutNote': moveOutNote,
        'photos': photos.map((p) => p.toJson()).toList(),
      };

  factory InspectionItem.fromJson(Map<String, dynamic> json) => InspectionItem(
        id: json['id'] as String? ?? _uuid.v4(),
        name: json['name'] as String? ?? '',
        moveInCondition:
            ItemCondition.fromJson(json['moveInCondition'] as String?),
        moveOutCondition:
            ItemCondition.fromJson(json['moveOutCondition'] as String?),
        moveInNote: json['moveInNote'] as String? ?? '',
        moveOutNote: json['moveOutNote'] as String? ?? '',
        photos: (json['photos'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(PhotoAttachment.fromJson)
            .toList(),
      );
}

class RoomSection {
  const RoomSection({
    required this.id,
    required this.name,
    this.items = const [],
  });

  final String id;
  final String name;
  final List<InspectionItem> items;

  int get worsenedCount => items.where((i) => i.isWorsened).length;

  RoomSection copyWith({
    String? id,
    String? name,
    List<InspectionItem>? items,
  }) {
    return RoomSection(
      id: id ?? this.id,
      name: name ?? this.name,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory RoomSection.fromJson(Map<String, dynamic> json) => RoomSection(
        id: json['id'] as String? ?? _uuid.v4(),
        name: json['name'] as String? ?? '',
        items: (json['items'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(InspectionItem.fromJson)
            .toList(),
      );
}

class SignatureRecord {
  const SignatureRecord({
    this.landlordPngBase64,
    this.landlordSignedAt,
    this.tenantPngBase64,
    this.tenantSignedAt,
  });

  final String? landlordPngBase64;
  final String? landlordSignedAt;
  final String? tenantPngBase64;
  final String? tenantSignedAt;

  bool get hasAny =>
      (landlordPngBase64?.isNotEmpty ?? false) ||
      (tenantPngBase64?.isNotEmpty ?? false);

  SignatureRecord copyWith({
    String? landlordPngBase64,
    String? landlordSignedAt,
    String? tenantPngBase64,
    String? tenantSignedAt,
    bool clearLandlord = false,
    bool clearTenant = false,
  }) {
    return SignatureRecord(
      landlordPngBase64:
          clearLandlord ? null : (landlordPngBase64 ?? this.landlordPngBase64),
      landlordSignedAt:
          clearLandlord ? null : (landlordSignedAt ?? this.landlordSignedAt),
      tenantPngBase64:
          clearTenant ? null : (tenantPngBase64 ?? this.tenantPngBase64),
      tenantSignedAt:
          clearTenant ? null : (tenantSignedAt ?? this.tenantSignedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'landlordPngBase64': landlordPngBase64,
        'landlordSignedAt': landlordSignedAt,
        'tenantPngBase64': tenantPngBase64,
        'tenantSignedAt': tenantSignedAt,
      };

  factory SignatureRecord.fromJson(Map<String, dynamic> json) =>
      SignatureRecord(
        landlordPngBase64: json['landlordPngBase64'] as String?,
        landlordSignedAt: json['landlordSignedAt'] as String?,
        tenantPngBase64: json['tenantPngBase64'] as String?,
        tenantSignedAt: json['tenantSignedAt'] as String?,
      );
}

class WorsenedEntry {
  const WorsenedEntry({
    required this.roomName,
    required this.item,
  });

  final String roomName;
  final InspectionItem item;
}

class InspectionReport {
  const InspectionReport({
    required this.id,
    this.schemaVersion = 1,
    this.mode = InspectionMode.moveIn,
    this.isLocked = false,
    this.updatedAt = '',
    this.meta = const PropertyMeta(),
    this.meters = const [],
    this.keys = const [],
    this.rooms = const [],
    this.signatures = const SignatureRecord(),
  });

  final String id;
  final int schemaVersion;
  final InspectionMode mode;
  final bool isLocked;
  final String updatedAt;
  final PropertyMeta meta;
  final List<UtilityMeter> meters;
  final List<KeyItem> keys;
  final List<RoomSection> rooms;
  final SignatureRecord signatures;

  List<WorsenedEntry> get worsenedItems {
    final result = <WorsenedEntry>[];
    for (final room in rooms) {
      for (final item in room.items) {
        if (item.isWorsened) {
          result.add(WorsenedEntry(roomName: room.name, item: item));
        }
      }
    }
    return result;
  }

  int get totalItems => rooms.fold(0, (sum, r) => sum + r.items.length);

  int get totalPhotos => rooms.fold(
        0,
        (sum, r) =>
            sum + r.items.fold(0, (itemSum, i) => itemSum + i.photos.length),
      );

  /// Estimates serialized UTF-8 byte footprint for live storage quota feedback.
  int get estimatedStorageBytes {
    int total = 512;
    total += (meta.address.length +
            meta.unit.length +
            meta.landlordName.length +
            meta.landlordPhone.length +
            meta.tenantName.length +
            meta.tenantPhone.length +
            meta.monthlyRent.length +
            meta.depositAmount.length +
            meta.leaseStart.length +
            meta.leaseEnd.length +
            meta.moveInDate.length +
            meta.moveOutDate.length +
            meta.remarks.length) *
        3;
    for (final m in meters) {
      total += 160 + (m.name.length + m.unit.length + m.meterNo.length + m.note.length) * 3;
    }
    for (final k in keys) {
      total += 120 + (k.name.length + k.note.length) * 3;
    }
    for (final room in rooms) {
      total += 128 + room.name.length * 3;
      for (final item in room.items) {
        total += 192 +
            (item.name.length + item.moveInNote.length + item.moveOutNote.length) * 3;
        for (final p in item.photos) {
          total += p.base64Data.length + p.caption.length * 3 + 180;
        }
      }
    }
    total += (signatures.landlordPngBase64?.length ?? 0);
    total += (signatures.tenantPngBase64?.length ?? 0);
    return total;
  }

  List<UtilityMeter> get negativeMeters =>
      meters.where((m) => (m.delta ?? 0) < 0).toList();

  List<KeyItem> get missingKeys =>
      keys.where((k) => k.moveOutCount < k.moveInCount).toList();

  InspectionReport copyWith({
    String? id,
    int? schemaVersion,
    InspectionMode? mode,
    bool? isLocked,
    String? updatedAt,
    PropertyMeta? meta,
    List<UtilityMeter>? meters,
    List<KeyItem>? keys,
    List<RoomSection>? rooms,
    SignatureRecord? signatures,
  }) {
    return InspectionReport(
      id: id ?? this.id,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      mode: mode ?? this.mode,
      isLocked: isLocked ?? this.isLocked,
      updatedAt: updatedAt ?? this.updatedAt,
      meta: meta ?? this.meta,
      meters: meters ?? this.meters,
      keys: keys ?? this.keys,
      rooms: rooms ?? this.rooms,
      signatures: signatures ?? this.signatures,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'schemaVersion': schemaVersion,
        'mode': mode.name,
        'isLocked': isLocked,
        'updatedAt': updatedAt,
        'meta': meta.toJson(),
        'meters': meters.map((m) => m.toJson()).toList(),
        'keys': keys.map((k) => k.toJson()).toList(),
        'rooms': rooms.map((r) => r.toJson()).toList(),
        'signatures': signatures.toJson(),
      };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory InspectionReport.fromJson(Map<String, dynamic> json) =>
      InspectionReport(
        id: json['id'] as String? ?? _uuid.v4(),
        schemaVersion: _asInt(json['schemaVersion'], 1),
        mode: InspectionMode.fromJson(json['mode'] as String?),
        isLocked: json['isLocked'] as bool? ?? false,
        updatedAt: json['updatedAt'] as String? ?? '',
        meta: PropertyMeta.fromJson(
          (json['meta'] as Map<String, dynamic>?) ?? const {},
        ),
        meters: (json['meters'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(UtilityMeter.fromJson)
            .toList(),
        keys: (json['keys'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(KeyItem.fromJson)
            .toList(),
        rooms: (json['rooms'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RoomSection.fromJson)
            .toList(),
        signatures: SignatureRecord.fromJson(
          (json['signatures'] as Map<String, dynamic>?) ?? const {},
        ),
      );

  factory InspectionReport.empty() => InspectionReport(
        id: _uuid.v4(),
        updatedAt: DateTime.now().toIso8601String(),
        meters: const [
          UtilityMeter(id: 'm-elec', name: '电表', unit: '度 (kWh)'),
          UtilityMeter(id: 'm-cold', name: '冷水表', unit: '吨 (m³)'),
          UtilityMeter(id: 'm-hot', name: '热水表', unit: '吨 (m³)'),
          UtilityMeter(id: 'm-gas', name: '燃气表', unit: '方 (m³)'),
        ],
        keys: const [
          KeyItem(id: 'k-door', name: '入户门钥匙', moveInCount: 2, moveOutCount: 2),
          KeyItem(id: 'k-card', name: '单元门禁卡', moveInCount: 2, moveOutCount: 2),
          KeyItem(id: 'k-park', name: '停车卡/遥控器', moveInCount: 0, moveOutCount: 0),
          KeyItem(id: 'k-mail', name: '信箱钥匙', moveInCount: 1, moveOutCount: 1),
        ],
        rooms: [
          RoomSection(
            id: 'r-living',
            name: '客厅',
            items: const [
              InspectionItem(id: 'i-lv-1', name: '墙面与顶面'),
              InspectionItem(id: 'i-lv-2', name: '地板/瓷砖'),
              InspectionItem(id: 'i-lv-3', name: '空调及遥控器'),
              InspectionItem(id: 'i-lv-4', name: '沙发与茶几'),
              InspectionItem(id: 'i-lv-5', name: '门窗与窗帘'),
            ],
          ),
          RoomSection(
            id: 'r-master',
            name: '主卧',
            items: const [
              InspectionItem(id: 'i-ms-1', name: '床架与床垫'),
              InspectionItem(id: 'i-ms-2', name: '衣柜与五金'),
              InspectionItem(id: 'i-ms-3', name: '墙面与踢脚线'),
              InspectionItem(id: 'i-ms-4', name: '空调与灯具'),
            ],
          ),
          RoomSection(
            id: 'r-second',
            name: '次卧',
            items: const [
              InspectionItem(id: 'i-sc-1', name: '床架与书桌'),
              InspectionItem(id: 'i-sc-2', name: '衣柜推拉门'),
              InspectionItem(id: 'i-sc-3', name: '墙面与窗户'),
            ],
          ),
          RoomSection(
            id: 'r-kitchen',
            name: '厨房',
            items: const [
              InspectionItem(id: 'i-kt-1', name: '油烟机与燃气灶'),
              InspectionItem(id: 'i-kt-2', name: '橱柜台面与门板'),
              InspectionItem(id: 'i-kt-3', name: '冰箱（内部洁净度）'),
              InspectionItem(id: 'i-kt-4', name: '水槽龙头与下水'),
            ],
          ),
          RoomSection(
            id: 'r-bath',
            name: '卫生间',
            items: const [
              InspectionItem(id: 'i-bt-1', name: '热水器/花洒'),
              InspectionItem(id: 'i-bt-2', name: '马桶冲水与密封'),
              InspectionItem(id: 'i-bt-3', name: '洗手台镜柜'),
              InspectionItem(id: 'i-bt-4', name: '排风扇与地漏'),
            ],
          ),
          RoomSection(
            id: 'r-balcony',
            name: '阳台',
            items: const [
              InspectionItem(id: 'i-bl-1', name: '洗衣机及进排水'),
              InspectionItem(id: 'i-bl-2', name: '晾衣架与护栏'),
              InspectionItem(id: 'i-bl-3', name: '推拉门与密封条'),
            ],
          ),
        ],
      );

  /// Realistic China rental handover demo dataset for instant exploration.
  factory InspectionReport.demo() => InspectionReport(
        id: 'demo-yajinshield-2026',
        mode: InspectionMode.moveOut,
        isLocked: false,
        updatedAt: DateTime.now().toIso8601String(),
        meta: const PropertyMeta(
          address: '上海市静安区愚园路 1088 弄静安府',
          unit: '3 号楼 1202 室',
          landlordName: '陈明远',
          landlordPhone: '138-0013-8021',
          tenantName: '林若溪',
          tenantPhone: '139-0013-9146',
          monthlyRent: '6800',
          depositAmount: '6800',
          leaseStart: '2025-12-23',
          leaseEnd: '2026-12-22',
          moveInDate: '2025-12-23',
          moveOutDate: '2026-12-23',
          remarks: '常规一年期整租（押一付三），水电燃气按抄表实结。',
        ),
        meters: const [
          UtilityMeter(
            id: 'm-elec',
            name: '电表',
            unit: '度 (kWh)',
            meterNo: 'E-310106-8821',
            moveInReading: '1245.5',
            moveOutReading: '2680.0',
            note: '峰谷总表',
          ),
          UtilityMeter(
            id: 'm-cold',
            name: '冷水表',
            unit: '吨 (m³)',
            meterNo: 'W-045912',
            moveInReading: '312',
            moveOutReading: '408',
          ),
          UtilityMeter(
            id: 'm-hot',
            name: '热水表',
            unit: '吨 (m³)',
            meterNo: 'H-009812',
            moveInReading: '84',
            moveOutReading: '112',
            note: '小区集中供热热水',
          ),
          UtilityMeter(
            id: 'm-gas',
            name: '燃气表',
            unit: '方 (m³)',
            meterNo: 'G-772341',
            moveInReading: '518.2',
            moveOutReading: '642.7',
          ),
        ],
        keys: const [
          KeyItem(
            id: 'k-door',
            name: '入户门钥匙',
            moveInCount: 3,
            moveOutCount: 3,
            note: '指纹锁机械应急钥匙',
          ),
          KeyItem(
            id: 'k-card',
            name: '单元门禁卡',
            moveInCount: 2,
            moveOutCount: 2,
          ),
          KeyItem(
            id: 'k-park',
            name: '地库门禁卡',
            moveInCount: 1,
            moveOutCount: 0,
            note: '退房时未找到，需补办费核对',
          ),
          KeyItem(
            id: 'k-mail',
            name: '信箱钥匙',
            moveInCount: 1,
            moveOutCount: 1,
          ),
        ],
        rooms: const [
          RoomSection(
            id: 'r-living',
            name: '客厅',
            items: [
              InspectionItem(
                id: 'i-lv-1',
                name: '墙面与顶面',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.worn,
                moveInNote: '入住时刚粉刷完，无明显污渍。',
                moveOutNote: '沙发靠背处有轻微摩擦痕（正常使用磨损）。',
              ),
              InspectionItem(
                id: 'i-lv-2',
                name: '地板/瓷砖',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
              ),
              InspectionItem(
                id: 'i-lv-3',
                name: '空调及遥控器',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
                moveInNote: '制冷制热正常。',
              ),
              InspectionItem(
                id: 'i-lv-4',
                name: '沙发与茶几',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.damaged,
                moveOutNote: '茶几玻璃一角出现明显磕碰裂纹约 3cm。',
              ),
            ],
          ),
          RoomSection(
            id: 'r-master',
            name: '主卧',
            items: [
              InspectionItem(
                id: 'i-ms-1',
                name: '床架与床垫',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
              ),
              InspectionItem(
                id: 'i-ms-2',
                name: '衣柜与五金',
                moveInCondition: ItemCondition.worn,
                moveOutCondition: ItemCondition.worn,
                moveInNote: '右侧柜门铰链轻微松动。',
                moveOutNote: '与入住时一致，未恶化。',
              ),
            ],
          ),
          RoomSection(
            id: 'r-kitchen',
            name: '厨房',
            items: [
              InspectionItem(
                id: 'i-kt-1',
                name: '油烟机与燃气灶',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
                moveOutNote: '退房前已深度保洁。',
              ),
              InspectionItem(
                id: 'i-kt-2',
                name: '橱柜台面与门板',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
              ),
            ],
          ),
          RoomSection(
            id: 'r-bath',
            name: '卫生间',
            items: [
              InspectionItem(
                id: 'i-bt-1',
                name: '热水器/花洒',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
              ),
              InspectionItem(
                id: 'i-bt-2',
                name: '马桶冲水与密封',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
              ),
            ],
          ),
          RoomSection(
            id: 'r-balcony',
            name: '阳台',
            items: [
              InspectionItem(
                id: 'i-bl-1',
                name: '洗衣机及进排水',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
              ),
              InspectionItem(
                id: 'i-bl-2',
                name: '晾衣架与护栏',
                moveInCondition: ItemCondition.good,
                moveOutCondition: ItemCondition.good,
              ),
            ],
          ),
        ],
      );
}
