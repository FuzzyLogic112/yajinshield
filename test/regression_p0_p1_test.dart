import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yajinshield/main.dart';
import 'package:yajinshield/models/inspection.dart';
import 'package:yajinshield/services/image_processor.dart';
import 'package:yajinshield/services/media_validator.dart';
import 'package:yajinshield/services/pdf_service.dart';
import 'package:yajinshield/services/storage_service.dart';
import 'package:yajinshield/state/inspection_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('P0-1 离线中文字体与 A4 PDF 导出验证', () {
    test('Tier-1 内置 NotoSansSC-Regular.ttf 离线加载成功且不回退 Helvetica', () async {
      final pdfService = PdfService();
      final fonts = await pdfService.resolveFonts();
      expect(fonts.usedFallback, isFalse);
      expect(fonts.sourceLabel, contains('本地离线字体'));
    });

    test('离线构建完整退房对比 A4 中文 PDF 成功（零网络依赖）', () async {
      final pdfService = PdfService();
      final result = await pdfService.buildReport(InspectionReport.demo());
      expect(result.usedFallbackFont, isFalse);
      expect(result.skippedPhotos, 0);
      expect(result.bytes.length, greaterThan(5000));
    });
  });

  group('P1-1 防篡改锁定严格拦截所有绕过路径', () {
    test('锁定后禁止切换模式、加载示例、重置空白、导入覆盖与所有修改', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      final controller = InspectionController(
        storage,
        saveDebounce: Duration.zero,
      );
      addTearDown(controller.dispose);

      // 先载入演示数据并锁定
      expect(controller.loadDemoData(), isTrue);
      expect(controller.state.mode, InspectionMode.moveOut);
      final lockedId = controller.state.id;
      controller.lockRecord();
      expect(controller.state.isLocked, isTrue);

      // 尝试绕过锁定
      expect(controller.setMode(InspectionMode.moveIn), isFalse);
      expect(controller.state.mode, InspectionMode.moveOut);

      expect(controller.loadDemoData(), isFalse);
      expect(controller.resetEmpty(), isFalse);
      expect(controller.state.id, lockedId);
      expect(controller.state.isLocked, isTrue);

      final replaced = await controller.replaceReport(InspectionReport.empty());
      expect(replaced, isNull);
      expect(controller.state.id, lockedId);

      // 解锁并清空签名后可恢复编辑
      controller.unlockRecord(clearSignatures: true);
      expect(controller.state.isLocked, isFalse);
      expect(controller.setMode(InspectionMode.moveIn), isTrue);
      expect(controller.state.mode, InspectionMode.moveIn);
    });
  });

  group('P1-2 超配额持久化失败回传与防抖（拒绝静默丢数据）', () {
    test('超 4.5 MB 报告写入返回明确失败结果并通知回调', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      StorageSaveResult? observed;
      final controller = InspectionController(
        storage,
        onSaveResult: (r) => observed = r,
        saveDebounce: Duration.zero,
      );
      addTearDown(controller.dispose);

      // 构造一份超过 4.5 MB 配额的报告
      final hugeB64 = 'A' * (MediaValidator.storageHardLimitBytes + 102400);
      final base = InspectionReport.empty();
      final oversized = base.copyWith(
        id: 'oversized-report',
        rooms: [
          RoomSection(
            id: 'r1',
            name: '客厅',
            items: [
              InspectionItem(
                id: 'i1',
                name: '墙面',
                photos: [
                  PhotoAttachment(
                    id: 'p1',
                    base64Data: hugeB64,
                    timestampIso: '2026-12-24T10:00:00',
                    stage: InspectionMode.moveOut,
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      final res = await controller.replaceReport(oversized);
      expect(res, isNotNull);
      expect(res!.success, isFalse);
      expect(res.errorMessage, contains('5 MB'));
      expect(observed?.success, isFalse);
    });

    test('快速连续文本编辑防抖后 flushSave 持久化最终值', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      final controller = InspectionController(
        storage,
        saveDebounce: const Duration(milliseconds: 200),
      );
      addTearDown(controller.dispose);

      controller.updateMeta(controller.state.meta.copyWith(address: '上海'));
      controller.updateMeta(controller.state.meta.copyWith(address: '上海市浦东新区'));
      controller.updateMeta(
        controller.state.meta.copyWith(address: '上海市浦东新区陆家嘴滨江花园'),
      );

      final saveRes = await controller.flushSave();
      expect(saveRes.success, isTrue);

      final reloaded = await storage.loadReport();
      expect(reloaded?.meta.address, '上海市浦东新区陆家嘴滨江花园');
    });

    testWidgets('HomeShell 在本地存储失败时展示顶部持久红底告警条', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const YajinShieldApp(),
        ),
      );
      await tester.pumpAndSettle();

      container.read(storageSaveResultProvider.notifier).state =
          const StorageSaveResult(
        success: false,
        serializedBytes: 5000000,
        errorMessage: '本地存储空间已超出浏览器 5 MB 安全上限，刷新后将丢失！',
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('超出浏览器 5 MB 安全上限'), findsOneWidget);
    });
  });

  group('P1-3 伪装后缀透明 PNG 与边界校验', () {
    test('PNG 改名 .jpg 触发后缀不符提示且大尺寸转码铺白底而非黑底', () {
      final alphaImg = img.Image(width: 1800, height: 1200, numChannels: 4);
      img.fill(alphaImg, color: img.ColorRgba8(0, 0, 0, 0));
      final pngBytes = Uint8List.fromList(img.encodePng(alphaImg));

      final validation = MediaValidator.validatePhotoBytes(
        bytes: pngBytes,
        currentItemPhotoCount: 0,
        currentTotalPhotoCount: 0,
        currentReportBytes: 0,
        originalFilename: 'spoofed.jpg',
        checkQuota: false,
      );
      expect(validation.isValid, isTrue);
      expect(validation.format, DetectedImageFormat.png);
      expect(validation.warnings.any((w) => w.contains('文件后缀为 .jpg')), isTrue);

      final out = ImageProcessor.processSync(
        bytes: pngBytes,
        format: validation.format,
      );
      expect(out.format, DetectedImageFormat.jpeg);
      final decoded = img.decodeJpg(out.bytes)!;
      final corner = decoded.getPixel(0, 0);
      expect(corner.r.toInt(), greaterThan(240));
      expect(corner.g.toInt(), greaterThan(240));
      expect(corner.b.toInt(), greaterThan(240));
    });
  });

  group('P1-4 表具数值安全、负读数异常检测与存储估算', () {
    test('NaN/Infinity 表读数安全返回 null，浮点精度 3.3-2.3 整洁显示为 1', () {
      const nanMeter = UtilityMeter(
        id: 'm-nan',
        name: '电表',
        unit: '度',
        moveInReading: 'NaN',
        moveOutReading: '100',
      );
      expect(nanMeter.delta, isNull);
      expect(nanMeter.formattedDelta, '—');

      const infMeter = UtilityMeter(
        id: 'm-inf',
        name: '电表',
        unit: '度',
        moveInReading: '10',
        moveOutReading: 'Infinity',
      );
      expect(infMeter.delta, isNull);

      const floatMeter = UtilityMeter(
        id: 'm-f',
        name: '水表',
        unit: '吨',
        moveInReading: '2.3',
        moveOutReading: '3.3',
      );
      expect(floatMeter.formattedDelta, '1 吨');
    });

    test('negativeMeters 检出退房读数低于入住的表具', () {
      final report = InspectionReport.empty().copyWith(
        meters: const [
          UtilityMeter(
            id: 'm1',
            name: '热水表',
            unit: '吨',
            moveInReading: '92.3',
            moveOutReading: '91.3',
          ),
        ],
      );
      expect(report.negativeMeters.length, 1);
      expect(report.negativeMeters.first.name, '热水表');
    });

    test('estimatedStorageBytes 计入房源元数据与备注增长', () {
      final base = InspectionReport.empty();
      final heavier = base.copyWith(
        meta: base.meta.copyWith(remarks: '长备注内容' * 200),
      );
      expect(heavier.estimatedStorageBytes, greaterThan(base.estimatedStorageBytes + 2000));
    });
  });
}
