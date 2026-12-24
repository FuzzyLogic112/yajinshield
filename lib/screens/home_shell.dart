import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/inspection.dart';
import '../state/inspection_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/frost_widgets.dart';
import 'meters_keys_tab.dart';
import 'overview_tab.dart';
import 'rooms_tab.dart';
import 'sign_export_tab.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    OverviewTab(key: ValueKey('tab-overview')),
    MetersKeysTab(key: ValueKey('tab-meters')),
    RoomsTab(key: ValueKey('tab-rooms')),
    SignExportTab(key: ValueKey('tab-sign')),
  ];

  static const List<({String label, IconData icon, IconData selectedIcon})>
      _navItems = [
    (
      label: '概览',
      icon: Icons.home_work_outlined,
      selectedIcon: Icons.home_work,
    ),
    (
      label: '抄表钥匙',
      icon: Icons.speed_outlined,
      selectedIcon: Icons.speed,
    ),
    (
      label: '房间留证',
      icon: Icons.checklist_outlined,
      selectedIcon: Icons.checklist,
    ),
    (
      label: '签字导出',
      icon: Icons.draw_outlined,
      selectedIcon: Icons.draw,
    ),
  ];

  Future<void> _confirmReset() async {
    if (ref.read(inspectionProvider).isLocked) {
      _showNotice('记录已锁定，请先在「签字导出」页解锁后再重置');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建空白交接单'),
        content: const Text('此操作将清空当前表单内容并重置为默认房间模板，建议先导出 JSON 备份。是否继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认重置'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(inspectionProvider.notifier).resetEmpty();
    }
  }

  Future<void> _confirmLoadDemo() async {
    if (ref.read(inspectionProvider).isLocked) {
      _showNotice('记录已锁定，请先解锁后再载入示例数据');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('载入示例数据'),
        content: const Text('载入示例退房对比数据将覆盖当前交接单内容，建议先导出 JSON 备份。是否继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认载入'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final ok = ref.read(inspectionProvider.notifier).loadDemoData();
      if (ok) {
        _showNotice('已载入示例退房对比数据');
      }
    }
  }

  void _showNotice(String msg) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(inspectionProvider);
    final saveResult = ref.watch(storageSaveResultProvider);
    final controller = ref.read(inspectionProvider.notifier);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 840;

    final storageAlertText = (saveResult != null && !saveResult.success)
        ? (saveResult.errorMessage ?? '本地存储写入失败，刷新页面后更改可能丢失！')
        : saveResult?.warningMessage;
    final storageAlertIsError = saveResult != null && !saveResult.success;

    final bodyContent = Column(
      children: [
        if (storageAlertText != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: storageAlertIsError
                ? AppColors.damagedSoft
                : AppColors.wornSoft,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Row(
                  children: [
                    Icon(
                      storageAlertIsError
                          ? Icons.error_outline
                          : Icons.warning_amber_rounded,
                      size: 18,
                      color: storageAlertIsError
                          ? AppColors.damaged
                          : AppColors.worn,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        storageAlertText,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: storageAlertIsError
                              ? AppColors.damaged
                              : AppColors.worn,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: child,
                ),
                child: _pages[_selectedIndex],
              ),
            ),
          ),
        ),
      ],
    );

    return GlacialBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: !isDesktop,
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  gradient: AppColors.graphiteGradient,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ink.withAlpha(32),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.shield_outlined,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              const Text('押金盾'),
              if (isDesktop) ...[
                const SizedBox(width: 8),
                const Text(
                  '租房交接留证',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Tooltip(
                message: report.isLocked ? '记录已锁定，请先解锁再切换模式' : '切换入住/退房模式',
                child: SegmentedButton<InspectionMode>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: const Color(0x99FFFFFF),
                    selectedBackgroundColor: AppColors.accentSoft,
                    selectedForegroundColor: AppColors.accent,
                    foregroundColor: AppColors.muted,
                    side: BorderSide(color: AppColors.hairline.withAlpha(190)),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: const TextStyle(
                      fontFamily: 'NotoSansSC',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: InspectionMode.moveIn,
                      label: Text('入住交接', maxLines: 1, softWrap: false),
                    ),
                    ButtonSegment(
                      value: InspectionMode.moveOut,
                      label: Text('退房对比', maxLines: 1, softWrap: false),
                    ),
                  ],
                  selected: {report.mode},
                  onSelectionChanged: report.isLocked
                      ? null
                      : (set) => controller.setMode(set.first),
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: '更多操作',
              icon: const Icon(Icons.more_horiz, color: AppColors.ink),
              onSelected: (value) {
                if (value == 'demo') {
                  _confirmLoadDemo();
                } else if (value == 'reset') {
                  _confirmReset();
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'demo',
                  enabled: !report.isLocked,
                  child: Text(report.isLocked ? '载入示例数据（需先解锁）' : '载入示例数据'),
                ),
                PopupMenuItem(
                  value: 'reset',
                  enabled: !report.isLocked,
                  child: Text(report.isLocked ? '新建空白交接单（需先解锁）' : '新建空白交接单'),
                ),
              ],
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: isDesktop
            ? Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 16, 4, 16),
                    child: FrostSurface(
                      radius: 22,
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 4,
                      ),
                      child: NavigationRail(
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: (idx) =>
                            setState(() => _selectedIndex = idx),
                        backgroundColor: Colors.transparent,
                        indicatorColor: AppColors.accentSoft,
                        labelType: NavigationRailLabelType.all,
                        destinations: _navItems
                            .map(
                              (item) => NavigationRailDestination(
                                icon: Icon(item.icon, color: AppColors.muted),
                                selectedIcon: Icon(
                                  item.selectedIcon,
                                  color: AppColors.accent,
                                ),
                                label: Text(item.label),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  Expanded(child: bodyContent),
                ],
              )
            : bodyContent,
        bottomNavigationBar: isDesktop
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: FrostSurface(
                  radius: 28,
                  blurSigma: 20,
                  shadowOpacity: 0.08,
                  fillColor: AppColors.glassFillStrong,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: NavigationBar(
                    height: 62,
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (idx) =>
                        setState(() => _selectedIndex = idx),
                    destinations: _navItems
                        .map(
                          (item) => NavigationDestination(
                            icon: Icon(item.icon, color: AppColors.muted),
                            selectedIcon: Icon(
                              item.selectedIcon,
                              color: AppColors.accent,
                            ),
                            label: item.label,
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
      ),
    );
  }
}
