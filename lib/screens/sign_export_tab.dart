import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../state/inspection_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hairline_card.dart';
import '../widgets/section_header.dart';
import '../widgets/signature_pad.dart';

class SignExportTab extends ConsumerStatefulWidget {
  const SignExportTab({super.key});

  @override
  ConsumerState<SignExportTab> createState() => _SignExportTabState();
}

class _SignExportTabState extends ConsumerState<SignExportTab> {
  bool _exportingPdf = false;
  String? _lastFontNotice;

  Future<void> _confirmUnlock({required bool hasSignatures}) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('解锁记录确认'),
        content: Text(
          hasSignatures
              ? '解锁后将允许修改交接明细。为防止“签字内容被篡改”，建议解锁时同步清空现有签名。'
              : '解锁后将允许继续编辑房源信息、抄表及房间检查记录。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          if (hasSignatures)
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, 'keep'),
              child: const Text('仅解锁（保留签名）'),
            ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, hasSignatures ? 'clear' : 'keep'),
            child: Text(hasSignatures ? '解锁并清空签名' : '确认解锁'),
          ),
        ],
      ),
    );
    if (choice == null) return;
    ref
        .read(inspectionProvider.notifier)
        .unlockRecord(clearSignatures: choice == 'clear');
  }

  void _showSnack(String text, {int seconds = 4}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(content: Text(text), duration: Duration(seconds: seconds)),
    );
  }

  Future<void> _exportPdf() async {
    setState(() => _exportingPdf = true);
    try {
      await ref.read(inspectionProvider.notifier).flushSave();
      final report = ref.read(inspectionProvider);
      final pdfService = ref.read(pdfServiceProvider);
      final result = await pdfService.buildReport(report);
      final dateTag = DateTime.now().toIso8601String().split('T').first;
      await pdfService.sharePdf(result, 'yajinshield-report-$dateTag.pdf');
      if (mounted) {
        setState(() => _lastFontNotice = result.fontSource);
        final skipNote = result.skippedPhotos > 0
            ? '（已安全跳过 ${result.skippedPhotos} 张不兼容/损坏图片）'
            : '';
        _showSnack(
          result.usedFallbackFont
              ? 'PDF 已导出$skipNote（离线默认字体回退）'
              : 'PDF 报告已生成$skipNote（${result.fontSource}）',
        );
      }
    } catch (e) {
      _showSnack('PDF 导出失败：$e');
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  Future<void> _previewPdf() async {
    final report = ref.read(inspectionProvider);
    final pdfService = ref.read(pdfServiceProvider);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => Scaffold(
          appBar: AppBar(title: const Text('PDF 报告预览')),
          body: PdfPreview(
            canChangeOrientation: false,
            canChangePageFormat: false,
            pdfFileName: 'yajinshield-report.pdf',
            build: (_) async => (await pdfService.buildReport(report)).bytes,
          ),
        ),
      ),
    );
  }

  Future<void> _exportJson() async {
    try {
      await ref.read(inspectionProvider.notifier).flushSave();
      final report = ref.read(inspectionProvider);
      final saved = await ref.read(mediaServiceProvider).exportJsonBackup(report);
      if (mounted && saved != null) {
        _showSnack('JSON 备份已导出：$saved');
      }
    } catch (e) {
      _showSnack('导出备份失败：$e');
    }
  }

  Future<void> _importJson() async {
    if (ref.read(inspectionProvider).isLocked) {
      _showSnack('当前记录已锁定，请先解锁后再导入 JSON 备份');
      return;
    }
    try {
      final outcome =
          await ref.read(mediaServiceProvider).importJsonBackupValidated();
      if (outcome.cancelled) return;
      if (!mounted) return;
      if (outcome.report == null) {
        _showSnack(outcome.errorMessage ?? '导入失败，请检查文件格式');
        return;
      }
      final saveRes = await ref
          .read(inspectionProvider.notifier)
          .replaceReport(outcome.report!);
      if (!mounted) return;
      if (saveRes != null && !saveRes.success) {
        _showSnack(
          saveRes.errorMessage ?? '已载入内存，但超出本地存储 4.5 MB 上限无法持久化，刷新后将丢失！',
          seconds: 6,
        );
        return;
      }
      final warn = outcome.warnings.isNotEmpty
          ? '；提示：${outcome.warnings.first}'
          : '';
      _showSnack('已导入 JSON 备份并覆盖当前记录$warn');
    } catch (e) {
      _showSnack('导入失败，请检查文件格式：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(inspectionProvider);
    final controller = ref.read(inspectionProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
      children: [
        // Lock banner
        HairlineCard(
          backgroundColor: report.isLocked ? AppColors.accentSoft : AppColors.canvas,
          borderColor: report.isLocked
              ? AppColors.accent.withAlpha(90)
              : AppColors.hairline,
          child: Row(
            children: [
              Icon(
                report.isLocked ? Icons.lock_outline : Icons.lock_open_outlined,
                color: report.isLocked ? AppColors.accent : AppColors.muted,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.isLocked ? '记录已防篡改锁定' : '记录处于编辑状态',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      report.isLocked
                          ? '当前无法修改抄表、检查项与签名，如需更改请先解锁。'
                          : '双方核对无误并签字后，建议一键锁定留证记录。',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              report.isLocked
                  ? OutlinedButton(
                      onPressed: () =>
                          _confirmUnlock(hasSignatures: report.signatures.hasAny),
                      child: const Text('解锁'),
                    )
                  : ElevatedButton(
                      onPressed: controller.lockRecord,
                      child: const Text('锁定记录'),
                    ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const SectionHeader(
          title: '双方手写签名',
          subtitle: '支持触控笔、手指或鼠标手写，签名自动附带时间戳',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 680;
            final landlordCard = SignaturePadCard(
              title: '房东 / 出租方签名',
              subtitle: report.meta.landlordName.isEmpty
                  ? '可在概览页填写房东姓名'
                  : report.meta.landlordName,
              savedPngBase64: report.signatures.landlordPngBase64,
              signedAtIso: report.signatures.landlordSignedAt,
              isLocked: report.isLocked,
              onSave: controller.saveLandlordSignature,
              onClear: controller.clearLandlordSignature,
            );
            final tenantCard = SignaturePadCard(
              title: '租客 / 承租方签名',
              subtitle: report.meta.tenantName.isEmpty
                  ? '可在概览页填写租客姓名'
                  : report.meta.tenantName,
              savedPngBase64: report.signatures.tenantPngBase64,
              signedAtIso: report.signatures.tenantSignedAt,
              isLocked: report.isLocked,
              onSave: controller.saveTenantSignature,
              onClear: controller.clearTenantSignature,
            );

            if (twoCol) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: landlordCard),
                  const SizedBox(width: 14),
                  Expanded(child: tenantCard),
                ],
              );
            }
            return Column(
              children: [
                landlordCard,
                const SizedBox(height: 12),
                tenantCard,
              ],
            );
          },
        ),
        const SizedBox(height: 24),

        const SectionHeader(
          title: '报告导出与本地备份',
          subtitle: '所有数据均在本地生成，不上传任何云端服务器',
        ),
        HairlineCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: _exportingPdf ? null : _exportPdf,
                    icon: _exportingPdf
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: Text(_exportingPdf ? '生成中...' : '导出 A4 中文 PDF'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _previewPdf,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('预览 PDF'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _exportJson,
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('导出 JSON 备份'),
                  ),
                  OutlinedButton.icon(
                    onPressed: report.isLocked ? null : _importJson,
                    icon: const Icon(Icons.upload_file_outlined, size: 18),
                    label: Text(report.isLocked ? '导入 JSON（需先解锁）' : '导入 JSON 备份'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _lastFontNotice == null
                    ? '中文字体策略：优先加载本地 assets/fonts/NotoSansSC-Regular.ttf（离线可用），其次自动尝试在线思源黑体（PdfGoogleFonts），失败时安全回退默认字体不崩溃。'
                    : '上次导出字体来源：$_lastFontNotice',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
