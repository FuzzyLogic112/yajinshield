import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/inspection.dart';
import 'media_validator.dart';

class PdfFontResolution {
  const PdfFontResolution({
    required this.regular,
    required this.bold,
    required this.sourceLabel,
    required this.usedFallback,
  });

  final pw.Font regular;
  final pw.Font bold;
  final String sourceLabel;
  final bool usedFallback;
}

class PdfGenerationResult {
  const PdfGenerationResult({
    required this.bytes,
    required this.fontSource,
    required this.usedFallbackFont,
    this.skippedPhotos = 0,
  });

  final Uint8List bytes;
  final String fontSource;
  final bool usedFallbackFont;
  final int skippedPhotos;
}

class PdfService {
  static const String _bundledFontAsset = 'assets/fonts/NotoSansSC-Regular.ttf';

  /// 3-tier safe CJK font loading strategy:
  /// 1. Bundled local asset (`assets/fonts/NotoSansSC-Regular.ttf`) for 100% offline use
  /// 2. `PdfGoogleFonts.notoSansSCRegular()` via `printing` package (auto-cached when online)
  /// 3. Built-in Helvetica fallback so PDF generation never throws an unhandled error
  Future<PdfFontResolution> resolveFonts() async {
    // Tier 1: Local asset
    try {
      final data = await rootBundle.load(_bundledFontAsset);
      final font = pw.Font.ttf(data);
      return PdfFontResolution(
        regular: font,
        bold: font,
        sourceLabel: '本地离线字体 (NotoSansSC-Regular.ttf)',
        usedFallback: false,
      );
    } catch (_) {
      // Not bundled; continue to Tier 2.
    }

    // Tier 2: PdfGoogleFonts CJK
    try {
      final regular = await PdfGoogleFonts.notoSansSCRegular();
      final bold = await PdfGoogleFonts.notoSansSCBold();
      return PdfFontResolution(
        regular: regular,
        bold: bold,
        sourceLabel: '在线思源黑体 (PdfGoogleFonts)',
        usedFallback: false,
      );
    } catch (_) {
      // Offline or blocked; continue to Tier 3.
    }

    // Tier 3: Safe fallback
    return PdfFontResolution(
      regular: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
      sourceLabel: '系统默认字体 (离线回退，建议置入 NotoSansSC-Regular.ttf)',
      usedFallback: true,
    );
  }

  Future<PdfGenerationResult> buildReport(InspectionReport report) async {
    final fonts = await resolveFonts();
    final doc = pw.Document(
      title: '押金盾 · 租房交接留证报告',
      author: 'YajinShield',
      theme: pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
      ),
    );

    final nowText = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    final worsened = report.worsenedItems;
    final missingKeys = report.missingKeys;

    const ink = PdfColor.fromInt(0xFF171C24);
    const muted = PdfColor.fromInt(0xFF5A606D);
    const hairline = PdfColor.fromInt(0xFFDCD3D8);
    const surface = PdfColor.fromInt(0xFFFBF6F8);
    const accent = PdfColor.fromInt(0xFFB85D78);
    const danger = PdfColor.fromInt(0xFFA83A52);
    int skippedPhotos = 0;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 40),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: hairline, width: 0.7)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '押金盾 YajinShield · 本地生成留证报告 ($nowText)',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
              pw.Text(
                '第 ${context.pageNumber} / ${context.pagesCount} 页',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '押金盾 · 租房交接留证报告',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: ink,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '当前模式：${report.mode.label}   |   记录状态：${report.isLocked ? '已防篡改锁定' : '编辑中'}',
                    style: const pw.TextStyle(fontSize: 9.5, color: muted),
                  ),
                ],
              ),
              pw.Text(
                '报告编号: ${report.id.length > 8 ? report.id.substring(0, 8) : report.id}',
                style: const pw.TextStyle(fontSize: 8.5, color: muted),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: ink, thickness: 1),
          pw.SizedBox(height: 14),

          // Property & Lease Info
          _sectionTitle('一、房源与租赁信息', ink),
          pw.Table(
            border: pw.TableBorder.all(color: hairline, width: 0.6),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.2),
              1: const pw.FlexColumnWidth(2.8),
              2: const pw.FlexColumnWidth(1.2),
              3: const pw.FlexColumnWidth(2.8),
            },
            children: [
              _kvRow('房源地址', report.meta.address, '房号/门牌', report.meta.unit, surface, ink, muted),
              _kvRow('房东姓名', report.meta.landlordName, '房东电话', report.meta.landlordPhone, surface, ink, muted),
              _kvRow('租客姓名', report.meta.tenantName, '租客电话', report.meta.tenantPhone, surface, ink, muted),
              _kvRow(
                '月租金 (元)',
                report.meta.monthlyRent,
                '押金金额 (元)',
                report.meta.depositAmount,
                surface,
                ink,
                muted,
              ),
              _kvRow(
                '租期起止',
                '${report.meta.leaseStart} 至 ${report.meta.leaseEnd}',
                '交接日期',
                report.mode == InspectionMode.moveIn
                    ? report.meta.moveInDate
                    : report.meta.moveOutDate,
                surface,
                ink,
                muted,
              ),
            ],
          ),
          if (report.meta.remarks.trim().isNotEmpty) ...[
            pw.SizedBox(height: 6),
            pw.Text(
              '补充说明：${report.meta.remarks}',
              style: const pw.TextStyle(fontSize: 9, color: muted),
            ),
          ],
          pw.SizedBox(height: 16),

          // Dispute Summary
          if (report.mode == InspectionMode.moveOut) ...[
            _sectionTitle('二、退房对比争议摘要', danger),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: surface,
                border: pw.Border.all(color: hairline, width: 0.7),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '共检测 ${report.totalItems} 项设施，发现 ${worsened.length} 项评级变差，${missingKeys.length} 类钥匙/卡数量少于入住。',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: worsened.isEmpty && missingKeys.isEmpty ? ink : danger,
                    ),
                  ),
                  if (worsened.isNotEmpty) ...[
                    pw.SizedBox(height: 6),
                    ...worsened.map(
                      (entry) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 3),
                        child: pw.Text(
                          '• [${entry.roomName}] ${entry.item.name}：${entry.item.moveInCondition.label} → ${entry.item.moveOutCondition.label}${entry.item.moveOutNote.isNotEmpty ? '（${entry.item.moveOutNote}）' : ''}',
                          style: const pw.TextStyle(fontSize: 9, color: ink),
                        ),
                      ),
                    ),
                  ],
                  if (missingKeys.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    ...missingKeys.map(
                      (key) => pw.Text(
                        '• [钥匙/卡] ${key.name}：入住 ${key.moveInCount} → 退房 ${key.moveOutCount}（差额 ${key.diff}）',
                        style: const pw.TextStyle(fontSize: 9, color: danger),
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 6),
                  pw.Text(
                    '提示：根据房屋租赁惯例，正常居住产生的自然损耗（如轻微墙面划痕、日常老化）通常不计入押金扣款范围；具体责任由双方协商确定。',
                    style: const pw.TextStyle(fontSize: 8.2, color: muted),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
          ],

          // Utility Meters
          _sectionTitle('三、水电燃气抄表记录', ink),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: hairline, width: 0.6),
            headerDecoration: const pw.BoxDecoration(color: surface),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: ink),
            cellStyle: const pw.TextStyle(fontSize: 8.8, color: ink),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            headers: const ['表具', '表号', '入住读数', '退房读数', '用量差值', '备注'],
            data: report.meters
                .map(
                  (m) => [
                    m.name,
                    m.meterNo.isEmpty ? '—' : m.meterNo,
                    m.moveInReading.isEmpty ? '—' : m.moveInReading,
                    m.moveOutReading.isEmpty ? '—' : m.moveOutReading,
                    m.formattedDelta,
                    m.note.isEmpty ? '—' : m.note,
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 14),

          // Keys Checklist
          _sectionTitle('四、钥匙与门禁卡清单', ink),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: hairline, width: 0.6),
            headerDecoration: const pw.BoxDecoration(color: surface),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: ink),
            cellStyle: const pw.TextStyle(fontSize: 8.8, color: ink),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            headers: const ['物品名称', '入住数量', '退房数量', '差额', '备注'],
            data: report.keys
                .map(
                  (k) => [
                    k.name,
                    '${k.moveInCount}',
                    '${k.moveOutCount}',
                    k.diff == 0 ? '一致' : '${k.diff}',
                    k.note.isEmpty ? '—' : k.note,
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 16),

          // Rooms
          _sectionTitle('五、分房间设施检查明细', ink),
          ...report.rooms.map((room) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 6, bottom: 4),
                    child: pw.Text(
                      '${room.name}（${room.items.length} 项）',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                  pw.TableHelper.fromTextArray(
                    border: pw.TableBorder.all(color: hairline, width: 0.6),
                    headerDecoration: const pw.BoxDecoration(color: surface),
                    headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: ink),
                    cellStyle: const pw.TextStyle(fontSize: 8.3, color: ink),
                    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                    headers: const ['检查项', '入住状态', '退房状态', '变化', '备注与附件'],
                    data: room.items.map((item) {
                      final noteParts = <String>[];
                      if (item.moveInNote.isNotEmpty) noteParts.add('入:${item.moveInNote}');
                      if (item.moveOutNote.isNotEmpty) noteParts.add('退:${item.moveOutNote}');
                      if (item.photos.isNotEmpty) noteParts.add('照片${item.photos.length}张');
                      return [
                        item.name,
                        item.moveInCondition.label,
                        item.moveOutCondition.label,
                        item.isWorsened ? '变差' : '无恶化',
                        noteParts.isEmpty ? '—' : noteParts.join('；'),
                      ];
                    }).toList(),
                  ),
                  // Photo thumbnails with timestamps
                  ...room.items.where((i) => i.photos.isNotEmpty).map(
                        (item) => pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 6, bottom: 4),
                          child: pw.Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: item.photos.map((photo) {
                              pw.MemoryImage? memImg;
                              String? skipReason;
                              final rawBytes = MediaValidator.safeBase64Decode(photo.base64Data);
                              if (rawBytes == null) {
                                skipReason = '数据损坏';
                              } else {
                                final fmt = MediaValidator.detectFormat(rawBytes);
                                final intact = fmt == DetectedImageFormat.jpeg
                                    ? MediaValidator.isJpegIntact(rawBytes)
                                    : fmt == DetectedImageFormat.png
                                        ? MediaValidator.isPngIntact(rawBytes)
                                        : false;
                                if (!fmt.isPdfSafe) {
                                  skipReason = '不支持(${fmt.label})';
                                } else if (!intact) {
                                  skipReason = '文件截断';
                                } else {
                                  try {
                                    memImg = pw.MemoryImage(rawBytes);
                                  } catch (_) {
                                    memImg = null;
                                    skipReason = '解码失败';
                                  }
                                }
                              }
                              if (memImg == null) skippedPhotos++;
                              final ts = photo.timestampIso.replaceFirst('T', ' ').split('.').first;
                              return pw.Container(
                                width: 120,
                                padding: const pw.EdgeInsets.all(4),
                                decoration: pw.BoxDecoration(
                                  border: pw.Border.all(color: hairline, width: 0.5),
                                ),
                                child: pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    if (memImg != null)
                                      pw.Image(memImg, height: 76, fit: pw.BoxFit.cover)
                                    else
                                      pw.Container(
                                        height: 76,
                                        width: double.infinity,
                                        color: surface,
                                        alignment: pw.Alignment.center,
                                        child: pw.Text(
                                          '图片未嵌入\n${skipReason ?? '格式不兼容'}',
                                          textAlign: pw.TextAlign.center,
                                          style: const pw.TextStyle(fontSize: 6.5, color: danger),
                                        ),
                                      ),
                                    pw.SizedBox(height: 3),
                                    pw.Text(
                                      '${item.name} · ${photo.stage.label}',
                                      style: const pw.TextStyle(fontSize: 6.8, color: ink),
                                    ),
                                    pw.Text(
                                      ts,
                                      style: const pw.TextStyle(fontSize: 6.2, color: muted),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                ],
              )),
          pw.SizedBox(height: 18),

          // Dual Signatures
          _sectionTitle('六、双方签字确认', ink),
          pw.Row(
            children: [
              pw.Expanded(
                child: _signatureBox(
                  title: '房东 / 出租方签名',
                  name: report.meta.landlordName,
                  pngBase64: report.signatures.landlordPngBase64,
                  signedAt: report.signatures.landlordSignedAt,
                  hairline: hairline,
                  ink: ink,
                  muted: muted,
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: _signatureBox(
                  title: '租客 / 承租方签名',
                  name: report.meta.tenantName,
                  pngBase64: report.signatures.tenantPngBase64,
                  signedAt: report.signatures.tenantSignedAt,
                  hairline: hairline,
                  ink: ink,
                  muted: muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    return PdfGenerationResult(
      bytes: bytes,
      fontSource: fonts.sourceLabel,
      usedFallbackFont: fonts.usedFallback,
      skippedPhotos: skippedPhotos,
    );
  }

  Future<void> sharePdf(PdfGenerationResult result, String filename) async {
    await Printing.sharePdf(bytes: result.bytes, filename: filename);
  }

  pw.Widget _sectionTitle(String text, PdfColor color) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 11.5,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
      );

  pw.TableRow _kvRow(
    String k1,
    String v1,
    String k2,
    String v2,
    PdfColor labelBg,
    PdfColor ink,
    PdfColor muted,
  ) =>
      pw.TableRow(
        children: [
          pw.Container(
            color: labelBg,
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(k1, style: pw.TextStyle(fontSize: 8.5, color: muted)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(v1.isEmpty ? '—' : v1, style: pw.TextStyle(fontSize: 8.8, color: ink)),
          ),
          pw.Container(
            color: labelBg,
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(k2, style: pw.TextStyle(fontSize: 8.5, color: muted)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(v2.isEmpty ? '—' : v2, style: pw.TextStyle(fontSize: 8.8, color: ink)),
          ),
        ],
      );

  pw.Widget _signatureBox({
    required String title,
    required String name,
    required String? pngBase64,
    required String? signedAt,
    required PdfColor hairline,
    required PdfColor ink,
    required PdfColor muted,
  }) {
    pw.MemoryImage? image;
    final sigBytes = MediaValidator.safeBase64Decode(pngBase64);
    if (sigBytes != null &&
        MediaValidator.detectFormat(sigBytes).isPdfSafe &&
        (MediaValidator.isPngIntact(sigBytes) || MediaValidator.isJpegIntact(sigBytes))) {
      try {
        image = pw.MemoryImage(sigBytes);
      } catch (_) {
        image = null;
      }
    }

    return pw.Container(
      height: 108,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: hairline, width: 0.7),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            name.isEmpty ? title : '$title（$name）',
            style: pw.TextStyle(fontSize: 8.5, color: muted),
          ),
          pw.Expanded(
            child: pw.Center(
              child: image != null
                  ? pw.Image(image, height: 54, fit: pw.BoxFit.contain)
                  : pw.Text(
                      '（未签署，可打印手写）',
                      style: pw.TextStyle(fontSize: 8, color: muted),
                    ),
            ),
          ),
          pw.Text(
            signedAt == null || signedAt.isEmpty
                ? '签署时间：________'
                : '签署时间：${signedAt.replaceFirst('T', ' ').split('.').first}',
            style: pw.TextStyle(fontSize: 7.5, color: ink),
          ),
        ],
      ),
    );
  }
}
