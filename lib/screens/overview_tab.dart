import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/inspection.dart';
import '../state/inspection_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hairline_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_chip.dart';

class OverviewTab extends ConsumerWidget {
  const OverviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(inspectionProvider);
    final controller = ref.read(inspectionProvider.notifier);
    final worsened = report.worsenedItems;
    final missingKeys = report.missingKeys;
    final negativeMeters = report.negativeMeters;
    final hasAnomalies =
        worsened.isNotEmpty || missingKeys.isNotEmpty || negativeMeters.isNotEmpty;
    final meta = report.meta;
    final isLocked = report.isLocked;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
      children: [
        // Top status summary band
        HairlineCard(
          child: Wrap(
            spacing: 24,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MetricCell(label: '当前模式', value: report.mode.label),
              _MetricCell(label: '检查项', value: '${report.totalItems} 项'),
              _MetricCell(label: '照片凭证', value: '${report.totalPhotos} 张'),
              _MetricCell(
                label: '变差项',
                value: '${worsened.length} 项',
                highlight: worsened.isNotEmpty ? AppColors.damaged : null,
              ),
              _MetricCell(
                label: '缺失钥匙/卡',
                value: '${missingKeys.length} 类',
                highlight: missingKeys.isNotEmpty ? AppColors.damaged : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Move-out dispute summary
        if (report.mode == InspectionMode.moveOut) ...[
          HairlineCard(
            borderColor: hasAnomalies
                ? AppColors.damaged.withAlpha(90)
                : AppColors.hairline,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      !hasAnomalies
                          ? Icons.verified_outlined
                          : Icons.report_problem_outlined,
                      size: 18,
                      color: !hasAnomalies
                          ? AppColors.good
                          : AppColors.damaged,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        !hasAnomalies
                            ? '退房对比无恶化项，可正常推进押金退还'
                            : '发现 ${worsened.length} 项设施变差、${missingKeys.length} 类钥匙/卡缺口${negativeMeters.isNotEmpty ? '、${negativeMeters.length} 项抄表读数异常' : ''}',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: !hasAnomalies
                              ? AppColors.good
                              : AppColors.damaged,
                        ),
                      ),
                    ),
                  ],
                ),
                if (worsened.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  if (negativeMeters.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ...negativeMeters.map(
                    (m) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '抄表异常：${m.name}退房读数低于入住（${m.moveInReading} → ${m.moveOutReading}，差值 ${m.formattedDelta}），请核对是否录错',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.damaged,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                  ...worsened.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${entry.roomName} · ${entry.item.name}',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.ink,
                                  ),
                                ),
                                if (entry.item.moveOutNote.isNotEmpty)
                                  Text(
                                    entry.item.moveOutNote,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Wrap(
                            spacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ConditionBadge(condition: entry.item.moveInCondition),
                              const Icon(
                                Icons.arrow_forward,
                                size: 13,
                                color: AppColors.muted,
                              ),
                              ConditionBadge(condition: entry.item.moveOutCondition),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (missingKeys.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ...missingKeys.map(
                    (k) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '钥匙/卡缺口：${k.name}（入住 ${k.moveInCount} → 退房 ${k.moveOutCount}）',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.damaged,
                        ),
                      ),
                    ),
                  ),
                ],
                if (negativeMeters.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ...negativeMeters.map(
                    (m) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '抄表异常：${m.name}退房读数低于入住（${m.moveInReading} → ${m.moveOutReading}，差值 ${m.formattedDelta}），请核对是否录错',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.damaged,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                const Text(
                  '自然损耗提示：正常居住产生的轻微磨损、老化通常不属于租客赔偿范围，建议结合入住照片与合同条款友好协商。',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        SectionHeader(
          title: '房源与租约信息',
          subtitle: isLocked ? '记录已锁定，解锁后可修改' : '数据实时自动保存在本地设备',
        ),
        HairlineCard(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = constraints.maxWidth >= 560;
              final width = twoCol ? (constraints.maxWidth - 14) / 2 : constraints.maxWidth;

              Widget field(
                String keyId,
                String label,
                String value,
                ValueChanged<String> onChanged, {
                String? hint,
                bool fullWidth = false,
                int maxLines = 1,
              }) {
                return SizedBox(
                  width: fullWidth ? constraints.maxWidth : width,
                  child: _SyncedTextField(
                    fieldKey: ValueKey('${report.id}_$keyId'),
                    label: label,
                    value: value,
                    hint: hint,
                    enabled: !isLocked,
                    maxLines: maxLines,
                    onChanged: onChanged,
                  ),
                );
              }

              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  field(
                    'address',
                    '房源地址 / 小区',
                    meta.address,
                    (v) => controller.updateMeta(meta.copyWith(address: v)),
                    hint: '例：上海市静安区愚园路 1088 弄',
                    fullWidth: true,
                  ),
                  field(
                    'unit',
                    '楼栋房号',
                    meta.unit,
                    (v) => controller.updateMeta(meta.copyWith(unit: v)),
                    hint: '例：3 号楼 1202 室',
                    fullWidth: true,
                  ),
                  field(
                    'rent',
                    '月租金（元）',
                    meta.monthlyRent,
                    (v) => controller.updateMeta(meta.copyWith(monthlyRent: v)),
                    hint: '例：6800',
                  ),
                  field(
                    'deposit',
                    '押金金额（元）',
                    meta.depositAmount,
                    (v) => controller.updateMeta(meta.copyWith(depositAmount: v)),
                    hint: '例：6800',
                  ),
                  field(
                    'leaseStart',
                    '起租日期',
                    meta.leaseStart,
                    (v) => controller.updateMeta(meta.copyWith(leaseStart: v)),
                    hint: 'YYYY-MM-DD',
                  ),
                  field(
                    'leaseEnd',
                    '到期日期',
                    meta.leaseEnd,
                    (v) => controller.updateMeta(meta.copyWith(leaseEnd: v)),
                    hint: 'YYYY-MM-DD',
                  ),
                  field(
                    'moveInDate',
                    '入住交接日期',
                    meta.moveInDate,
                    (v) => controller.updateMeta(meta.copyWith(moveInDate: v)),
                    hint: 'YYYY-MM-DD',
                  ),
                  field(
                    'moveOutDate',
                    '退房交接日期',
                    meta.moveOutDate,
                    (v) => controller.updateMeta(meta.copyWith(moveOutDate: v)),
                    hint: 'YYYY-MM-DD',
                  ),
                  field(
                    'landlordName',
                    '房东姓名',
                    meta.landlordName,
                    (v) => controller.updateMeta(meta.copyWith(landlordName: v)),
                  ),
                  field(
                    'landlordPhone',
                    '房东电话',
                    meta.landlordPhone,
                    (v) => controller.updateMeta(meta.copyWith(landlordPhone: v)),
                  ),
                  field(
                    'tenantName',
                    '租客姓名',
                    meta.tenantName,
                    (v) => controller.updateMeta(meta.copyWith(tenantName: v)),
                  ),
                  field(
                    'tenantPhone',
                    '租客电话',
                    meta.tenantPhone,
                    (v) => controller.updateMeta(meta.copyWith(tenantPhone: v)),
                  ),
                  field(
                    'remarks',
                    '补充约定 / 备注',
                    meta.remarks,
                    (v) => controller.updateMeta(meta.copyWith(remarks: v)),
                    hint: '例：押一付三，水电燃气按抄表实结',
                    fullWidth: true,
                    maxLines: 2,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    this.highlight,
  });

  final String label;
  final String value;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: highlight ?? AppColors.ink,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

class _SyncedTextField extends StatefulWidget {
  const _SyncedTextField({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.hint,
    this.maxLines = 1,
  }) : super(key: fieldKey);

  final Key fieldKey;
  final String label;
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final String? hint;
  final int maxLines;

  @override
  State<_SyncedTextField> createState() => _SyncedTextFieldState();
}

class _SyncedTextFieldState extends State<_SyncedTextField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _SyncedTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      enabled: widget.enabled,
      maxLines: widget.maxLines,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
      ),
      onChanged: widget.onChanged,
    );
  }
}
