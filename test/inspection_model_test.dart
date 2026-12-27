import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yajinshield/models/inspection.dart';

void main() {
  group('UtilityMeter delta calculation', () {
    test('overflow in the difference or rounding never breaks the report', () {
      const meter = UtilityMeter(
        id: 'extreme',
        name: '水表',
        unit: '吨',
        moveInReading: '-1e308',
        moveOutReading: '1e308',
      );
      expect(meter.delta, isNull);
      expect(meter.formattedDelta, '—');
      expect(meter.copyWith(moveInReading: '0').formattedDelta, '—');
    });

    test('calculates positive numeric delta accurately', () {
      const meter = UtilityMeter(
        id: 'm1',
        name: '电表',
        unit: '度 (kWh)',
        moveInReading: '1245.5',
        moveOutReading: '2680.0',
      );
      expect(meter.delta, closeTo(1434.5, 0.001));
      expect(meter.formattedDelta, '1434.50 度 (kWh)');
    });

    test('returns null delta when reading is missing or non-numeric', () {
      const meter = UtilityMeter(
        id: 'm2',
        name: '冷水表',
        unit: '吨 (m³)',
        moveInReading: '312',
        moveOutReading: '',
      );
      expect(meter.delta, isNull);
      expect(meter.formattedDelta, '—');
    });
  });

  group('InspectionItem comparison logic', () {
    test('detects worsened condition from good to damaged', () {
      const item = InspectionItem(
        id: 'i1',
        name: '沙发与茶几',
        moveInCondition: ItemCondition.good,
        moveOutCondition: ItemCondition.damaged,
      );
      expect(item.isWorsened, isTrue);
    });

    test('ignores na items when computing worsened state', () {
      const item = InspectionItem(
        id: 'i2',
        name: '燃气灶',
        moveInCondition: ItemCondition.na,
        moveOutCondition: ItemCondition.damaged,
      );
      expect(item.isWorsened, isFalse);
    });
  });

  group('InspectionReport JSON round-trip & demo data', () {
    test('demo dataset highlights worsened items and missing keys', () {
      final demo = InspectionReport.demo();
      expect(demo.mode, InspectionMode.moveOut);
      expect(demo.worsenedItems.length, 2);
      expect(demo.missingKeys.length, 1);
      expect(demo.missingKeys.first.name, '地库门禁卡');
    });

    test('serializes and deserializes cleanly', () {
      final original = InspectionReport.demo().copyWith(isLocked: true);
      final encoded = original.toPrettyJson();
      final decoded =
          InspectionReport.fromJson(jsonDecode(encoded) as Map<String, dynamic>);

      expect(decoded.id, original.id);
      expect(decoded.isLocked, isTrue);
      expect(decoded.mode, original.mode);
      expect(decoded.meta.address, original.meta.address);
      expect(decoded.meters.length, original.meters.length);
      expect(decoded.rooms.length, original.rooms.length);
      expect(decoded.worsenedItems.length, original.worsenedItems.length);
    });
  });
}
