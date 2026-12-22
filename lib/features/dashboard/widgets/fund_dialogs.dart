import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import 'bento_helpers.dart';

Future<void> showAddFundDialog(
  BuildContext context, {
  required List<WatchGroup> groups,
  required List<String> accounts,
  required Future<List<FundQuote>> Function(String query) onSearchRemote,
  required Future<void> Function(FundHolding holding) onAddHolding,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AddFundDialog(
      groups: groups,
      accounts: accounts,
      onSearchRemote: onSearchRemote,
      onAddHolding: onAddHolding,
    ),
  );
}

class _AddFundDialog extends StatefulWidget {
  const _AddFundDialog({
    required this.groups,
    required this.accounts,
    required this.onSearchRemote,
    required this.onAddHolding,
  });

  final List<WatchGroup> groups;
  final List<String> accounts;
  final Future<List<FundQuote>> Function(String query) onSearchRemote;
  final Future<void> Function(FundHolding holding) onAddHolding;

  @override
  State<_AddFundDialog> createState() => _AddFundDialogState();
}

class _AddFundDialogState extends State<_AddFundDialog> {
  final _searchCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _sharesCtrl = TextEditingController(text: '1000');
  final _costNavCtrl = TextEditingController(text: '1.0000');

  late String _selectedAccount;
  late String _selectedGroup;
  double _latestNav = 1.0;
  double _dayChange = 0.0;
  double _estChange = 0.0;

  List<FundQuote> _results = const [];
  bool _searching = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final filteredAccounts =
        widget.accounts.where((a) => a != '全部账户').toList();
    _selectedAccount =
        filteredAccounts.isNotEmpty ? filteredAccounts.first : '支付宝';
    _selectedGroup =
        widget.groups.isNotEmpty ? widget.groups.first.name : '核心宽基';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _sharesCtrl.dispose();
    _costNavCtrl.dispose();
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
      if (quote.nav > 0) {
        _latestNav = quote.nav;
        _costNavCtrl.text = quote.nav.toStringAsFixed(4);
      }
      _dayChange = quote.dayChangePercent;
      _estChange = quote.estimatedChangePercent;
    });
  }

  Future<void> _submit() async {
    final code = _codeCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final shares = double.tryParse(_sharesCtrl.text.trim()) ?? 0;
    final costNav = double.tryParse(_costNavCtrl.text.trim()) ?? 0;

    if (code.isEmpty || name.isEmpty || shares <= 0 || costNav <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写完整的基金代码、名称、份额和成本净值')),
      );
      return;
    }

    setState(() => _submitting = true);
    final holding = FundHolding(
      code: code,
      name: name,
      account: _selectedAccount,
      groupName: _selectedGroup,
      shares: shares,
      costNav: costNav,
      latestNav: _latestNav > 0 && _results.any((r) => r.code == code)
          ? _latestNav
          : costNav,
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
    final accountChoices =
        widget.accounts.where((a) => a != '全部账户').toList();
    if (accountChoices.isEmpty) accountChoices.addAll(['支付宝', '天天基金']);

    final groupChoices = widget.groups.map((g) => g.name).toList();
    if (groupChoices.isEmpty) groupChoices.add('核心宽基');

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('添加持仓基金', style: AppTextStyles.sectionTitle()),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Remote search row
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _doSearch(),
                        decoration: const InputDecoration(
                          hintText: '搜索远程基金代码或名称 (如 005827 / 沪深300)',
                          prefixIcon: Icon(Icons.search_rounded, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _searching ? null : _doSearch,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.subtleFill,
                        foregroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      child: _searching
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('搜索'),
                    ),
                  ],
                ),
                if (_results.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 140),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: AppRadii.controlRadius,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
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
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${q.code}${q.category.isNotEmpty ? ' · ${q.category}' : ''}',
                            style: AppTextStyles.labelMuted(fontSize: 11),
                          ),
                          trailing: q.nav > 0
                              ? Text(
                                  BentoFormat.nav(q.nav),
                                  style: AppTextStyles.tabular(fontSize: 12),
                                )
                              : const Icon(Icons.add_rounded, size: 16),
                          onTap: () => _pickQuote(q),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _LabeledField(
                        label: '基金代码',
                        child: TextField(
                          controller: _codeCtrl,
                          decoration: const InputDecoration(hintText: '005827'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: _LabeledField(
                        label: '基金名称',
                        child: TextField(
                          controller: _nameCtrl,
                          decoration:
                              const InputDecoration(hintText: '易方达蓝筹精选混合'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _LabeledField(
                        label: '持有份额',
                        child: TextField(
                          controller: _sharesCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(hintText: '1000'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _LabeledField(
                        label: '成本净值',
                        child: TextField(
                          controller: _costNavCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(hintText: '1.0000'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _LabeledField(
                        label: '所属账户',
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedAccount,
                          isExpanded: true,
                          decoration: const InputDecoration(),
                          items: accountChoices
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a,
                                  child: Text(a,
                                      style: const TextStyle(fontSize: 13)),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedAccount = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _LabeledField(
                        label: '自选分组',
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedGroup,
                          isExpanded: true,
                          decoration: const InputDecoration(),
                          items: groupChoices
                              .map(
                                (g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g,
                                      style: const TextStyle(fontSize: 13)),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedGroup = v);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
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
                          : const Text('确认添加'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAddGroupDialog(
  BuildContext context, {
  required Future<void> Function(String name) onAddGroup,
}) {
  final controller = TextEditingController();
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('新建自选分组', style: AppTextStyles.sectionTitle()),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '例如：医疗健康、海外指数',
                ),
                onSubmitted: (val) async {
                  final trimmed = val.trim();
                  if (trimmed.isEmpty) return;
                  await onAddGroup(trimmed);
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
                      await onAddGroup(trimmed);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: const Text('创建'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showAddTradeDialog(
  BuildContext context, {
  required List<FundHolding> holdings,
  required List<String> accounts,
  required Future<void> Function(TradeRecord trade) onAddTrade,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AddTradeDialog(
      holdings: holdings,
      accounts: accounts,
      onAddTrade: onAddTrade,
    ),
  );
}

class _AddTradeDialog extends StatefulWidget {
  const _AddTradeDialog({
    required this.holdings,
    required this.accounts,
    required this.onAddTrade,
  });

  final List<FundHolding> holdings;
  final List<String> accounts;
  final Future<void> Function(TradeRecord trade) onAddTrade;

  @override
  State<_AddTradeDialog> createState() => _AddTradeDialogState();
}

class _AddTradeDialogState extends State<_AddTradeDialog> {
  String _type = 'buy';
  late String _selectedCode;
  final _amountCtrl = TextEditingController(text: '1000');
  final _navCtrl = TextEditingController(text: '1.0000');
  late String _account;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    final filteredAccounts =
        widget.accounts.where((a) => a != '全部账户').toList();
    _account = filteredAccounts.isNotEmpty ? filteredAccounts.first : '支付宝';
    if (widget.holdings.isNotEmpty) {
      final first = widget.holdings.first;
      _selectedCode = first.code;
      _navCtrl.text = first.latestNav.toStringAsFixed(4);
      _account = first.account;
    } else {
      _selectedCode = '';
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _navCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accountChoices =
        widget.accounts.where((a) => a != '全部账户').toList();
    if (accountChoices.isEmpty) accountChoices.addAll(['支付宝', '天天基金']);

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('记一笔交易', style: AppTextStyles.sectionTitle()),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Type pill toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.subtleFill,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Row(
                  children: [
                    for (final entry in const [
                      ('buy', '买入'),
                      ('sell', '卖出'),
                      ('sip', '定投'),
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _type = entry.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _type == entry.$1
                                  ? AppColors.ink
                                  : Colors.transparent,
                              borderRadius: AppRadii.pillRadius,
                            ),
                            child: Center(
                              child: Text(
                                entry.$2,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _type == entry.$1
                                      ? Colors.white
                                      : AppColors.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (widget.holdings.isNotEmpty)
                _LabeledField(
                  label: '选择基金',
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCode,
                    isExpanded: true,
                    decoration: const InputDecoration(),
                    items: widget.holdings
                        .map(
                          (h) => DropdownMenuItem(
                            value: h.code,
                            child: Text(
                              '${h.name} (${h.code})',
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final match =
                          widget.holdings.where((h) => h.code == v).firstOrNull;
                      setState(() {
                        _selectedCode = v;
                        if (match != null) {
                          _navCtrl.text = match.latestNav.toStringAsFixed(4);
                          _account = match.account;
                        }
                      });
                    },
                  ),
                ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _LabeledField(
                      label: '交易金额 (¥)',
                      child: TextField(
                        controller: _amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(hintText: '1000'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LabeledField(
                      label: '成交净值',
                      child: TextField(
                        controller: _navCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(hintText: '1.0000'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _LabeledField(
                      label: '账户',
                      child: DropdownButtonFormField<String>(
                        initialValue: accountChoices.contains(_account)
                            ? _account
                            : accountChoices.first,
                        decoration: const InputDecoration(),
                        items: accountChoices
                            .map(
                              (a) => DropdownMenuItem(
                                value: a,
                                child: Text(a,
                                    style: const TextStyle(fontSize: 13)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _account = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LabeledField(
                      label: '日期',
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 30),
                            ),
                          );
                          if (picked != null && mounted) {
                            setState(() => _date = picked);
                          }
                        },
                        borderRadius: AppRadii.controlRadius,
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.subtleFill,
                            borderRadius: AppRadii.controlRadius,
                          ),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            BentoFormat.fullDate(_date),
                            style: AppTextStyles.tabular(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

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
                      final amount =
                          double.tryParse(_amountCtrl.text.trim()) ?? 0;
                      final nav = double.tryParse(_navCtrl.text.trim()) ?? 0;
                      if (amount <= 0 || nav <= 0) return;
                      final holding = widget.holdings
                          .where((h) => h.code == _selectedCode)
                          .firstOrNull;
                      final trade = TradeRecord(
                        id: 't_${DateTime.now().microsecondsSinceEpoch}',
                        code: holding?.code ?? '000000',
                        fundName: holding?.name ?? '自选基金',
                        type: _type,
                        amount: amount,
                        shares: amount / nav,
                        nav: nav,
                        date: _date,
                        account: _account,
                      );
                      await widget.onAddTrade(trade);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: const Text('保存记录'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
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
