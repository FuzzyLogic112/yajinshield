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

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(inspectionProvider);
    final controller = ref.read(inspectionProvider.notifier);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 840;

    final bodyContent = Center(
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
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: SegmentedButton<InspectionMode>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: const Color(0x99FFFFFF),
                  selectedBackgroundColor: AppColors.accentSoft,
                  selectedForegroundColor: AppColors.accent,
                  foregroundColor: AppColors.muted,
                  side: BorderSide(color: AppColors.hairline.withAlpha(190)),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                segments: const [
                  ButtonSegment(
                    value: InspectionMode.moveIn,
                    label: Text('入住交接'),
                  ),
                  ButtonSegment(
                    value: InspectionMode.moveOut,
                    label: Text('退房对比'),
                  ),
                ],
                selected: {report.mode},
                onSelectionChanged: (set) => controller.setMode(set.first),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: '更多操作',
              icon: const Icon(Icons.more_horiz, color: AppColors.ink),
              onSelected: (value) {
                if (value == 'demo') {
                  controller.loadDemoData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('已载入示例退房对比数据')),
                  );
                } else if (value == 'reset') {
                  _confirmReset();
                }
              },
              itemBuilder: (ctx) => const [
                PopupMenuItem(
                  value: 'demo',
                  child: Text('载入示例数据'),
                ),
                PopupMenuItem(
                  value: 'reset',
                  child: Text('新建空白交接单'),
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
