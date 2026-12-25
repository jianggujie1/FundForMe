import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'glass_helpers.dart';

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.state,
    required this.onSectionSelected,
    required this.onGroupSelected,
    required this.onSearchChanged,
    required this.onAddGroupPressed,
    this.onRenameGroup,
    this.onDeleteGroup,
    this.showNavigation = true,
    this.showBrand = true,
  });

  final DashboardState state;
  final ValueChanged<NavSection> onSectionSelected;
  final ValueChanged<String?> onGroupSelected;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onAddGroupPressed;
  final ValueChanged<WatchGroup>? onRenameGroup;
  final ValueChanged<WatchGroup>? onDeleteGroup;

  /// Desktop sidebar shows section navigation; the mobile drawer only shows
  /// search and group filters (sections live in the bottom nav).
  final bool showNavigation;
  final bool showBrand;

  static const List<({NavSection section, String label, IconData icon})>
  _navItems = [
    (section: NavSection.funds, label: '自选基金', icon: Icons.show_chart_rounded),
    (section: NavSection.settings, label: '设置', icon: Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBrand)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.show_chart_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'FundForMe',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 2, 4, 0),
            child: Text(
              '搜索与分组',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.4,
              ),
            ),
          ),
        const SizedBox(height: 16),

        _SidebarSearchField(
          value: state.searchQuery,
          onChanged: onSearchChanged,
        ),
        const SizedBox(height: 16),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showNavigation) ...[
                  for (final item in _navItems)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _SidebarNavItem(
                        label: item.label,
                        icon: item.icon,
                        selected: state.section == item.section,
                        onTap: () => onSectionSelected(item.section),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 14),
                ],

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Text(
                        '自选分组',
                        style: AppTextStyles.labelMuted(fontSize: 12),
                      ),
                      const Spacer(),
                      GlassIconButton(
                        icon: Icons.add_rounded,
                        tooltip: '新建分组',
                        size: 32,
                        onPressed: onAddGroupPressed,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                _GroupItem(
                  label: '全部基金',
                  count: state.holdings.length,
                  selected: state.selectedGroupId == null,
                  onTap: () => onGroupSelected(null),
                ),
                for (final group in state.groups)
                  _GroupItem(
                    label: group.name,
                    count: _groupCount(group),
                    selected: state.selectedGroupId == group.id,
                    onTap: () => onGroupSelected(
                      state.selectedGroupId == group.id ? null : group.id,
                    ),
                    onRename: onRenameGroup == null
                        ? null
                        : () => onRenameGroup!(group),
                    onDelete: onDeleteGroup == null
                        ? null
                        : () => onDeleteGroup!(group),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  int _groupCount(WatchGroup group) {
    return state.holdings
        .where(
          (h) => h.groupName == group.name || group.fundCodes.contains(h.code),
        )
        .length;
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : AppColors.inkSecondary,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarSearchField extends StatefulWidget {
  const _SidebarSearchField({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_SidebarSearchField> createState() => _SidebarSearchFieldState();
}

class _SidebarSearchFieldState extends State<_SidebarSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _SidebarSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.text = widget.value;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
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
      onChanged: widget.onChanged,
      style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
      decoration: const InputDecoration(
        hintText: '搜索基金代码 / 名称',
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 18,
          color: AppColors.muted,
        ),
        prefixIconConstraints: BoxConstraints(minWidth: 40, minHeight: 40),
      ),
    );
  }
}

class _GroupItem extends StatelessWidget {
  const _GroupItem({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.onRename,
    this.onDelete,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? Colors.white.withValues(alpha: 0.65)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? AppColors.glassBorder : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.folder_rounded : Icons.folder_outlined,
                    size: 16,
                    color: selected ? AppColors.ink : AppColors.muted,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? AppColors.ink
                            : AppColors.inkSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '$count',
                    style: AppTextStyles.tabular(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  if (onRename != null || onDelete != null)
                    PopupMenuButton<String>(
                      tooltip: '分组操作',
                      padding: EdgeInsets.zero,
                      iconSize: 16,
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: AppColors.muted,
                      ),
                      color: AppColors.surface,
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      onSelected: (value) {
                        if (value == 'rename') {
                          onRename?.call();
                        } else if (value == 'delete') {
                          onDelete?.call();
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem<String>(
                          value: 'rename',
                          child: Text('重命名', style: TextStyle(fontSize: 13)),
                        ),
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: Text(
                            '删除分组',
                            style: TextStyle(fontSize: 13, color: AppColors.up),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
