import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/inspection.dart';
import '../state/inspection_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hairline_card.dart';
import '../widgets/section_header.dart';

class MetersKeysTab extends ConsumerWidget {
  const MetersKeysTab({super.key});

  Future<void> _promptAddKey(BuildContext context, WidgetRef ref) async {
    final textCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增钥匙/门禁卡'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: '例：车库遥控器 / 阳台锁钥匙'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (result != null && result.isNotEmpty) {
      ref.read(inspectionProvider.notifier).addKey(result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(inspectionProvider);
    final controller = ref.read(inspectionProvider.notifier);
    final isLocked = report.isLocked;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
      children: [
        const SectionHeader(
          title: '水电燃气抄表',
          subtitle: '退房模式下自动计算「退房 - 入住」用量差值',
        ),
        ...report.meters.map(
          (meter) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _MeterCard(
              reportId: report.id,
              meter: meter,
              mode: report.mode,
              enabled: !isLocked,
              onChanged: controller.updateMeter,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: '钥匙与门禁卡清单',
          subtitle: '核对入住与退房交接数量',
          trailing: isLocked
              ? null
              : TextButton.icon(
                  onPressed: () => _promptAddKey(context, ref),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('新增物品'),
                ),
        ),
        HairlineCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (int i = 0; i < report.keys.length; i++) ...[
                _KeyRow(
                  keyItem: report.keys[i],
                  mode: report.mode,
                  enabled: !isLocked,
                  onChanged: controller.updateKey,
                  onDelete: () => controller.removeKey(report.keys[i].id),
                ),
                if (i < report.keys.length - 1) const Divider(),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MeterCard extends StatelessWidget {
  const _MeterCard({
    required this.reportId,
    required this.meter,
    required this.mode,
    required this.enabled,
    required this.onChanged,
  });

  final String reportId;
  final UtilityMeter meter;
  final InspectionMode mode;
  final bool enabled;
  final ValueChanged<UtilityMeter> onChanged;

  @override
  Widget build(BuildContext context) {
    final delta = meter.delta;
    final negative = delta != null && delta < 0;

    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  meter.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: negative ? AppColors.damagedSoft : AppColors.goodSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  negative
                      ? '读数异常：${meter.formattedDelta}'
                      : '用量：${meter.formattedDelta}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: negative ? AppColors.damaged : AppColors.good,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 520;
              final fieldWidth =
                  wide ? (constraints.maxWidth - 24) / 3 : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: fieldWidth,
                    child: _InlineField(
                      key: ValueKey('${reportId}_${meter.id}_no'),
                      label: '表号（选填）',
                      value: meter.meterNo,
                      enabled: enabled,
                      onChanged: (v) => onChanged(meter.copyWith(meterNo: v)),
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: _InlineField(
                      key: ValueKey('${reportId}_${meter.id}_in'),
                      label: '入住读数 (${meter.unit})',
                      value: meter.moveInReading,
                      enabled: enabled,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (v) => onChanged(meter.copyWith(moveInReading: v)),
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: _InlineField(
                      key: ValueKey('${reportId}_${meter.id}_out'),
                      label: '退房读数 (${meter.unit})',
                      value: meter.moveOutReading,
                      enabled: enabled,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (v) => onChanged(meter.copyWith(moveOutReading: v)),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          _InlineField(
            key: ValueKey('${reportId}_${meter.id}_note'),
            label: '备注（选填）',
            value: meter.note,
            enabled: enabled,
            onChanged: (v) => onChanged(meter.copyWith(note: v)),
          ),
        ],
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({
    required this.keyItem,
    required this.mode,
    required this.enabled,
    required this.onChanged,
    required this.onDelete,
  });

  final KeyItem keyItem;
  final InspectionMode mode;
  final bool enabled;
  final ValueChanged<KeyItem> onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final diff = keyItem.diff;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  keyItem.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
                if (diff != 0)
                  Text(
                    diff < 0 ? '退房少 ${diff.abs()} 个，需确认补办' : '退房多 $diff 个',
                    style: TextStyle(
                      fontSize: 12,
                      color: diff < 0 ? AppColors.damaged : AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          _Stepper(
            label: '入',
            value: keyItem.moveInCount,
            enabled: enabled,
            onChanged: (v) => onChanged(keyItem.copyWith(moveInCount: v)),
          ),
          const SizedBox(width: 12),
          _Stepper(
            label: '退',
            value: keyItem.moveOutCount,
            enabled: enabled,
            onChanged: (v) => onChanged(keyItem.copyWith(moveOutCount: v)),
          ),
          if (enabled) ...[
            const SizedBox(width: 4),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.close, size: 17, color: AppColors.muted),
              tooltip: '移除',
            ),
          ],
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        const SizedBox(width: 4),
        InkWell(
          onTap: enabled && value > 0 ? () => onChanged(value - 1) : null,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.hairline),
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Icon(Icons.remove, size: 14, color: AppColors.ink),
          ),
        ),
        SizedBox(
          width: 26,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ),
        InkWell(
          onTap: enabled ? () => onChanged(value + 1) : null,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.hairline),
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Icon(Icons.add, size: 14, color: AppColors.ink),
          ),
        ),
      ],
    );
  }
}

class _InlineField extends StatefulWidget {
  const _InlineField({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.keyboardType,
  });

  final String label;
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;

  @override
  State<_InlineField> createState() => _InlineFieldState();
}

class _InlineFieldState extends State<_InlineField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _InlineField oldWidget) {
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
      keyboardType: widget.keyboardType,
      decoration: InputDecoration(labelText: widget.label),
      onChanged: widget.onChanged,
    );
  }
}
