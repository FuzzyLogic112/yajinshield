import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/inspection.dart';
import '../services/media_validator.dart';
import '../state/inspection_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/frost_widgets.dart';
import '../widgets/hairline_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_chip.dart';

class RoomsTab extends ConsumerWidget {
  const RoomsTab({super.key});

  Future<void> _promptAddRoom(BuildContext context, WidgetRef ref) async {
    final textCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增房间/区域'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: '例：书房 / 玄关 / 储藏间'),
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
      ref.read(inspectionProvider.notifier).addRoom(result);
    }
  }

  Future<void> _promptAddItem(
    BuildContext context,
    WidgetRef ref,
    RoomSection room,
  ) async {
    final textCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('在「${room.name}」新增检查项'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: '例：电视机 / 窗帘 / 插座'),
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
      ref.read(inspectionProvider.notifier).addItem(room.id, result);
    }
  }

  Future<void> _attachPhoto(
    BuildContext context,
    WidgetRef ref,
    InspectionReport report,
    String roomId,
    String itemId,
    int itemPhotoCount,
    InspectionMode stage,
    ImageSource source,
  ) async {
    try {
      final media = ref.read(mediaServiceProvider);
      final outcome = await media.pickPhotoValidated(
        source: source,
        stage: stage,
        currentItemPhotoCount: itemPhotoCount,
        currentTotalPhotoCount: report.totalPhotos,
        currentReportBytes: report.estimatedStorageBytes,
      );
      if (outcome.cancelled) return;
      if (!context.mounted) return;

      if (!outcome.isSuccess) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(outcome.errorMessage ?? '图片校验失败，无法添加'),
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }

      ref.read(inspectionProvider.notifier).addPhoto(roomId, itemId, outcome.photo!);
      if (outcome.warnings.isNotEmpty) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text('已添加，提示：${outcome.warnings.first}'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(content: Text('添加照片失败：$e')),
      );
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
        HairlineCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: StorageQuotaBar(
            usedBytes: report.estimatedStorageBytes,
            photoCount: report.totalPhotos,
          ),
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: '分房间检查清单',
          subtitle: report.mode == InspectionMode.moveIn
              ? '记录入住时的初始状态并拍照留证'
              : '对比入住状态，系统自动标红变差项',
          trailing: isLocked
              ? null
              : TextButton.icon(
                  onPressed: () => _promptAddRoom(context, ref),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('新增房间'),
                ),
        ),
        ...report.rooms.map((room) {
          final worsenedCount = room.worsenedCount;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HairlineCard(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                initiallyExpanded: report.rooms.first.id == room.id,
                tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Row(
                  children: [
                    Text(
                      room.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${room.items.length} 项',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    if (report.mode == InspectionMode.moveOut && worsenedCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.damagedSoft,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '$worsenedCount 项变差',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.damaged,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                trailing: isLocked
                    ? const Icon(Icons.expand_more, color: AppColors.muted)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.add, size: 19, color: AppColors.accent),
                            tooltip: '新增检查项',
                            onPressed: () => _promptAddItem(context, ref, room),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.muted),
                            tooltip: '删除房间',
                            onPressed: () => controller.removeRoom(room.id),
                          ),
                        ],
                      ),
                children: [
                  const Divider(),
                  for (int i = 0; i < room.items.length; i++) ...[
                    _InspectionItemTile(
                      reportId: report.id,
                      roomId: room.id,
                      item: room.items[i],
                      mode: report.mode,
                      enabled: !isLocked,
                      onUpdate: (updated) => controller.updateItem(room.id, updated),
                      onDelete: () => controller.removeItem(room.id, room.items[i].id),
                      onPickGallery: () => _attachPhoto(
                        context,
                        ref,
                        report,
                        room.id,
                        room.items[i].id,
                        room.items[i].photos.length,
                        report.mode,
                        ImageSource.gallery,
                      ),
                      onPickCamera: () => _attachPhoto(
                        context,
                        ref,
                        report,
                        room.id,
                        room.items[i].id,
                        room.items[i].photos.length,
                        report.mode,
                        ImageSource.camera,
                      ),
                      onRemovePhoto: (photoId) =>
                          controller.removePhoto(room.id, room.items[i].id, photoId),
                    ),
                    if (i < room.items.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _InspectionItemTile extends StatelessWidget {
  const _InspectionItemTile({
    required this.reportId,
    required this.roomId,
    required this.item,
    required this.mode,
    required this.enabled,
    required this.onUpdate,
    required this.onDelete,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onRemovePhoto,
  });

  final String reportId;
  final String roomId;
  final InspectionItem item;
  final InspectionMode mode;
  final bool enabled;
  final ValueChanged<InspectionItem> onUpdate;
  final VoidCallback onDelete;
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final ValueChanged<String> onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    final activeCondition = mode == InspectionMode.moveIn
        ? item.moveInCondition
        : item.moveOutCondition;
    final activeNote =
        mode == InspectionMode.moveIn ? item.moveInNote : item.moveOutNote;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    if (mode == InspectionMode.moveOut)
                      ConditionBadge(
                        condition: item.moveInCondition,
                        prefix: '入住',
                      ),
                    if (mode == InspectionMode.moveOut && item.isWorsened)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.damagedSoft,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          '变差',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.damaged,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (enabled)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.close, size: 16, color: AppColors.muted),
                  tooltip: '移除检查项',
                ),
            ],
          ),
          const SizedBox(height: 10),
          ConditionSelector(
            value: activeCondition,
            enabled: enabled,
            onChanged: (cond) {
              onUpdate(
                mode == InspectionMode.moveIn
                    ? item.copyWith(moveInCondition: cond)
                    : item.copyWith(moveOutCondition: cond),
              );
            },
          ),
          const SizedBox(height: 10),
          _NoteField(
            key: ValueKey('${reportId}_${item.id}_${mode.name}'),
            label: mode == InspectionMode.moveIn ? '入住备注' : '退房备注',
            value: activeNote,
            enabled: enabled,
            onChanged: (v) {
              onUpdate(
                mode == InspectionMode.moveIn
                    ? item.copyWith(moveInNote: v)
                    : item.copyWith(moveOutNote: v),
              );
            },
          ),
          if (mode == InspectionMode.moveOut && item.moveInNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '入住原备注：${item.moveInNote}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...item.photos.map(
                (photo) => _PhotoThumbnail(
                  photo: photo,
                  canDelete: enabled,
                  onDelete: () => onRemovePhoto(photo.id),
                ),
              ),
              if (enabled) ...[
                OutlinedButton.icon(
                  onPressed: onPickGallery,
                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                  label: const Text('相册'),
                ),
                OutlinedButton.icon(
                  onPressed: onPickCamera,
                  icon: const Icon(Icons.camera_alt_outlined, size: 16),
                  label: const Text('拍照'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoThumbnail extends StatelessWidget {
  const _PhotoThumbnail({
    required this.photo,
    required this.canDelete,
    required this.onDelete,
  });

  final PhotoAttachment photo;
  final bool canDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ts = photo.timestampIso.replaceFirst('T', ' ').split('.').first;
    return Container(
      width: 112,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Builder(
                builder: (_) {
                  final Uint8List? imgBytes =
                      MediaValidator.safeBase64Decode(photo.base64Data);
                  if (imgBytes == null) {
                    return const SizedBox(
                      height: 76,
                      width: 112,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined,
                            size: 20, color: AppColors.damaged),
                      ),
                    );
                  }
                  return Image.memory(
                    imgBytes,
                    height: 76,
                    width: 112,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(
                      height: 76,
                      width: 112,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined,
                            size: 20, color: AppColors.damaged),
                      ),
                    ),
                  );
                },
              ),
              if (canDelete)
                Positioned(
                  right: 3,
                  top: 3,
                  child: InkWell(
                    onTap: onDelete,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 12, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
            child: Text(
              '${photo.stage.label}\n$ts',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9.5, color: AppColors.muted, height: 1.25),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteField extends StatefulWidget {
  const _NoteField({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<_NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<_NoteField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _NoteField oldWidget) {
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
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: '补充划痕、清洁度、配件缺失等细节',
      ),
      onChanged: widget.onChanged,
    );
  }
}
