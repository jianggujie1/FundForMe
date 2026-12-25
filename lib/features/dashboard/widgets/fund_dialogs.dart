import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import 'glass_helpers.dart';

/// Add a fund to the watchlist: remote search fills code/name and latest NAV;
/// only the group assignment is stored beyond the fund identity.
Future<void> showAddFundDialog(
  BuildContext context, {
  required List<WatchGroup> groups,
  required Future<List<FundQuote>> Function(String query) onSearchRemote,
  required Future<void> Function(FundHolding holding) onAddHolding,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.22),
    builder: (_) => _AddFundDialog(
      groups: groups,
      onSearchRemote: onSearchRemote,
      onAddHolding: onAddHolding,
    ),
  );
}

class _AddFundDialog extends StatefulWidget {
  const _AddFundDialog({
    required this.groups,
    required this.onSearchRemote,
    required this.onAddHolding,
  });

  final List<WatchGroup> groups;
  final Future<List<FundQuote>> Function(String query) onSearchRemote;
  final Future<void> Function(FundHolding holding) onAddHolding;

  @override
  State<_AddFundDialog> createState() => _AddFundDialogState();
}

class _AddFundDialogState extends State<_AddFundDialog> {
  final _searchCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  late String _selectedGroup;
  double _latestNav = 0.0;
  double _dayChange = 0.0;
  double _estChange = 0.0;

  List<FundQuote> _results = const [];
  bool _searching = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedGroup = widget.groups.isNotEmpty ? widget.groups.first.name : '';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _doSearch() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) return;
    setState(() => _searching = true);
    final res = await widget.onSearchRemote(query);
    if (!mounted) return;
    setState(() {
      _results = res;
      _searching = false;
    });
  }

  void _pickQuote(FundQuote quote) {
    setState(() {
      _codeCtrl.text = quote.code;
      _nameCtrl.text = quote.name;
      _latestNav = quote.nav > 0 ? quote.nav : quote.estimatedNav;
      _dayChange = quote.dayChangePercent;
      _estChange = quote.estimatedChangePercent;
      _error = null;
    });
  }

  Future<void> _submit() async {
    final code = _codeCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    if (code.isEmpty || name.isEmpty) {
      setState(() => _error = '请填写基金代码与名称（可先搜索远程基金）');
      return;
    }

    setState(() {
      _error = null;
      _submitting = true;
    });
    final holding = FundHolding(
      code: code,
      name: name,
      account: '自选',
      groupName: _selectedGroup,
      shares: 0,
      costNav: _latestNav > 0 ? _latestNav : 1.0,
      latestNav: _latestNav,
      dayChangePercent: _dayChange,
      estimatedChangePercent: _estChange,
      updatedAt: DateTime.now(),
    );

    await widget.onAddHolding(holding);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final groupChoices = widget.groups.map((g) => g.name).toList();
    if (groupChoices.isEmpty) groupChoices.add('未分组');

    return GlassDialog(
      maxWidth: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _DialogHeader(title: '添加自选基金'),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _doSearch(),
                    decoration: const InputDecoration(
                      hintText: '搜索基金代码或名称',
                      prefixIcon: Icon(Icons.search_rounded, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _searching ? null : _doSearch,
                  child: _searching
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('搜索'),
                ),
              ],
            ),
            if (_results.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                constraints: const BoxConstraints(maxHeight: 164),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.subtleFill,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  border: Border.all(color: AppColors.border),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: _results.length.clamp(0, 6),
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final q = _results[index];
                    return ListTile(
                      dense: true,
                      title: Text(
                        q.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${q.code}${q.category.isNotEmpty ? ' · ${q.category}' : ''}',
                        style: AppTextStyles.labelMuted(fontSize: 11.5),
                      ),
                      trailing: q.nav > 0
                          ? Text(
                              AppFormat.nav(q.nav),
                              style: AppTextStyles.tabular(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : const Icon(Icons.add_rounded, size: 16),
                      onTap: () => _pickQuote(q),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 16),
            _LabeledField(
              label: '基金代码',
              child: TextField(
                controller: _codeCtrl,
                decoration: const InputDecoration(hintText: '005827'),
              ),
            ),
            const SizedBox(height: 12),
            _LabeledField(
              label: '基金名称',
              child: TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(hintText: '易方达蓝筹精选混合'),
              ),
            ),
            const SizedBox(height: 12),
            _LabeledField(
              label: '自选分组',
              child: DropdownButtonFormField<String>(
                initialValue: _selectedGroup.isEmpty
                    ? null
                    : (_selectedGroup == '未分组' &&
                              !widget.groups.any((g) => g.name == '未分组')
                          ? null
                          : _selectedGroup),
                isExpanded: true,
                decoration: const InputDecoration(),
                items: groupChoices
                    .map(
                      (g) => DropdownMenuItem(
                        value: g,
                        child: Text(
                          g,
                          style: const TextStyle(fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedGroup = v);
                },
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: AppTextStyles.labelMuted(fontSize: 12)
                    .copyWith(color: AppColors.up),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('添加到自选'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Edit dialog for a watched fund: only name and group are editable since the
/// watchlist does not track shares or cost.
Future<void> showEditHoldingDialog(
  BuildContext context, {
  required FundHolding holding,
  required List<WatchGroup> groups,
  required Future<void> Function(FundHolding holding) onSave,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.22),
    builder: (_) =>
        _EditFundDialog(holding: holding, groups: groups, onSave: onSave),
  );
}

class _EditFundDialog extends StatefulWidget {
  const _EditFundDialog({
    required this.holding,
    required this.groups,
    required this.onSave,
  });

  final FundHolding holding;
  final List<WatchGroup> groups;
  final Future<void> Function(FundHolding holding) onSave;

  @override
  State<_EditFundDialog> createState() => _EditFundDialogState();
}

class _EditFundDialogState extends State<_EditFundDialog> {
  late final TextEditingController _nameCtrl;
  late String _groupName;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.holding.name);
    _groupName = widget.holding.groupName;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    await widget.onSave(
      widget.holding.copyWith(
        name: name,
        groupName: _groupName,
        updatedAt: DateTime.now(),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final groupChoices = widget.groups.map((g) => g.name).toList();
    if (_groupName.isNotEmpty && !groupChoices.contains(_groupName)) {
      groupChoices.add(_groupName);
    }

    return GlassDialog(
      maxWidth: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DialogHeader(title: '编辑自选基金 · ${widget.holding.code}'),
            const SizedBox(height: 16),
            _LabeledField(
              label: '基金名称',
              child: TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(),
              ),
            ),
            const SizedBox(height: 12),
            _LabeledField(
              label: '自选分组',
              child: DropdownButtonFormField<String>(
                initialValue: _groupName,
                isExpanded: true,
                decoration: const InputDecoration(),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('未分组', style: TextStyle(fontSize: 13)),
                  ),
                  ...groupChoices.map(
                    (g) => DropdownMenuItem(
                      value: g,
                      child: Text(
                        g,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _groupName = v);
                },
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('保存修改'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showGroupDialog(
  BuildContext context, {
  String title = '新建自选分组',
  String initialName = '',
  String hintText = '例如：医疗健康、海外指数',
  String confirmLabel = '创建',
  required Future<void> Function(String name) onSubmit,
}) {
  final controller = TextEditingController(text: initialName);
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.22),
    builder: (context) => GlassDialog(
      maxWidth: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DialogHeader(title: title),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: hintText),
            onSubmitted: (val) async {
              final trimmed = val.trim();
              if (trimmed.isEmpty) return;
              await onSubmit(trimmed);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () async {
                  final trimmed = controller.text.trim();
                  if (trimmed.isEmpty) return;
                  await onSubmit(trimmed);
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Text(confirmLabel),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> showAddGroupDialog(
  BuildContext context, {
  required Future<void> Function(String name) onAddGroup,
}) {
  return showGroupDialog(context, onSubmit: onAddGroup);
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确认',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.22),
    builder: (ctx) => GlassDialog(
      maxWidth: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DialogHeader(title: title),
          const SizedBox(height: 12),
          Text(message, style: AppTextStyles.labelMuted(fontSize: 13)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('取消'),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: destructive
                    ? FilledButton.styleFrom(backgroundColor: AppColors.up)
                    : null,
                child: Text(confirmLabel),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

class _DialogHeader extends StatelessWidget {
  const _DialogHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTextStyles.sectionTitle())),
        GlassIconButton(
          icon: Icons.close_rounded,
          tooltip: '关闭',
          size: 36,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.labelMuted(fontSize: 12)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
