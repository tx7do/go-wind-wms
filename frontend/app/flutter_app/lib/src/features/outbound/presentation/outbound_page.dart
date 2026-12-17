import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:go_wind_wms/generated/l10n.dart';
import 'package:go_wind_wms/src/core/constants/router_paths.dart';
import 'package:go_wind_wms/src/features/outbound/domain/outbound_models.dart';
import 'package:go_wind_wms/src/features/outbound/presentation/outbound_cubit.dart';
import 'package:go_wind_wms/src/features/outbound/presentation/outbound_state.dart';

/// PDA 出库扫码页：扫/输拣货单号 → 查单 → 逐行扫码核对 → 批次登记 → 确认/校验。
///
/// 状态机派生态由服务端聚合：DRAFT 可确认；CONFIRMED 可校验（FEFO 扣减，
/// 携带已登记批次 lotAssignments）；DONE 为终态。与 ASN 收货页（features/asn）对称。
class OutboundPage extends StatefulWidget {
  const OutboundPage({super.key});

  @override
  State<OutboundPage> createState() => _OutboundPageState();
}

class _OutboundPageState extends State<OutboundPage> {
  final _numberController = TextEditingController();

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  void _lookup() {
    final number = _numberController.text.trim();
    if (number.isEmpty) return;
    FocusScope.of(context).unfocus();
    context.read<OutboundCubit>().lookup(number);
  }

  /// 扫码查单：扫码结果回填输入框并触发查询。
  Future<void> _scanNumber() async {
    final code = await context.push<String>(AppRoutePath.scan);
    if (code == null || code.isEmpty || !mounted) return;
    _numberController.text = code;
    context.read<OutboundCubit>().lookup(code);
  }

  /// 近期出库单列表（点选即查单）。
  Future<void> _showList(BuildContext context, S loc) async {
    final cubit = context.read<OutboundCubit>();
    final orders = await cubit.listOutbound();
    if (!mounted) return;
    if (orders.isEmpty) {
      _snack(loc.outboundEmpty);
      return;
    }
    final picked = await showModalBottomSheet<PickingOrder>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => ListView.separated(
        itemCount: orders.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final o = orders[i];
          return ListTile(
            title: Text(o.pickingNumber),
            subtitle: Text(
              '${o.partnerCode ?? '—'} · ${o.moves.length} ${loc.outboundLineCount}',
            ),
            trailing: Text(
              _stateLabel(loc, o.derivedState),
              style: Theme.of(sheetContext).textTheme.labelSmall,
            ),
            onTap: () => Navigator.of(sheetContext).pop(o),
          );
        },
      ),
    );
    if (picked == null || !mounted) return;
    _numberController.text = picked.pickingNumber;
    cubit.lookup(picked.pickingNumber);
  }

  /// 新建出库单：仓库 + 客户 + 至少一行商品。
  Future<void> _showCreate(BuildContext context, S loc) async {
    final warehouses = await context.read<OutboundCubit>().listWarehouses();
    if (!mounted) return;
    if (warehouses.isEmpty) {
      _snack(loc.noWarehouse);
      return;
    }
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _CreateOutgoingSheet(
        warehouses: warehouses,
        loc: loc,
        onSubmit: (wh, partner, moves) => context
            .read<OutboundCubit>()
            .createOutgoing(
              warehouseCode: wh,
              partnerCode: partner,
              moves: moves,
            ),
      ),
    );
    if (created == true && mounted) {
      _snack(loc.outboundCreated);
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  String _stateLabel(S loc, String state) => switch (state) {
    'DRAFT' => loc.outboundStateDraft,
    'CONFIRMED' => loc.outboundStateConfirmed,
    'DONE' => loc.outboundStateDone,
    'CANCELLED' => loc.outboundStateCancelled,
    _ => state,
  };

  @override
  Widget build(BuildContext context) {
    final loc = S.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.navOutbound),
        actions: [
          IconButton(
            tooltip: loc.outboundList,
            icon: const Icon(Icons.list_alt),
            onPressed: () => _showList(context, loc),
          ),
          IconButton(
            tooltip: loc.outboundCreate,
            icon: const Icon(Icons.add),
            onPressed: () => _showCreate(context, loc),
          ),
        ],
      ),
      body: BlocConsumer<OutboundCubit, OutboundState>(
        listener: (context, state) {
          if (state is OutboundReady && state.message != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(_messageText(loc, state.message!))),
              );
            context.read<OutboundCubit>().clearMessage();
          } else if (state is OutboundFailureState) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(_messageText(loc, state.message))),
              );
          }
        },
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _numberController,
                  decoration: InputDecoration(
                    labelText: loc.outboundScanHint,
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: _scanNumber,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: _lookup,
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _lookup(),
                ),
              ),
              Expanded(
                child: switch (state) {
                  OutboundLoading() =>
                    const Center(child: CircularProgressIndicator()),
                  OutboundFailureState(:final message) =>
                    Center(child: Text(_messageText(loc, message))),
                  OutboundReady(:final order) => _OrderView(order: order),
                },
              ),
            ],
          );
        },
      ),
    );
  }

  String _messageText(S loc, String key) {
    return switch (key) {
      'outboundCreated' => loc.outboundCreated,
      'outboundNotFound' => loc.outboundNotFound,
      'outboundRejected' => loc.outboundRejected,
      'outboundUnauthorized' => loc.outboundUnauthorized,
      'outboundNetwork' => loc.outboundNetwork,
      'outboundConfirmed' => loc.outboundConfirmed,
      'outboundValidated' => loc.outboundValidated,
      'outboundSkuNotInOrder' => loc.outboundSkuNotInOrder,
      'outboundSelectLineFirst' => loc.outboundSelectLineFirst,
      'outboundLotAdded' => loc.outboundLotAdded,
      'outboundLotDuplicated' => loc.outboundLotDuplicated,
      'outboundUnverifiedLines' => loc.outboundUnverifiedLines,
      'offlineQueued' => loc.offlineQueued,
      _ => loc.outboundUnknown,
    };
  }
}

/// 单据视图：头部信息 + 逐行核对列表 + 批次登记 + 底部操作。
class _OrderView extends StatefulWidget {
  final PickingOrder order;

  const _OrderView({required this.order});

  @override
  State<_OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<_OrderView> {
  final _lotController = TextEditingController();

  @override
  void dispose() {
    _lotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = S.of(context);
    return BlocBuilder<OutboundCubit, OutboundState>(
      buildWhen: (prev, cur) => cur is OutboundReady,
      builder: (context, state) {
        final ready = state as OutboundReady;
        final cubit = context.read<OutboundCubit>();
        return Column(
          children: [
            _buildHeader(context, loc, ready),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final m in ready.order.moves)
                    _buildMoveTile(context, loc, cubit, ready, m),
                  _buildLotInput(context, loc, cubit, ready),
                  if (ready.lotAssignments.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    _buildLotChips(context, loc, cubit, ready),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
            _buildActions(context, loc, cubit, ready),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, S loc, OutboundReady ready) {
    final state = ready.order.derivedState;
    final color = switch (state) {
      'DONE' => Colors.green,
      'CONFIRMED' => Colors.blue,
      'CANCELLED' => Colors.red,
      _ => Colors.orange,
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ready.order.pickingNumber,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  state,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${loc.outboundConsignee}: ${ready.order.partnerCode ?? '—'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Text(
                  '${loc.outboundVerifiedPrefix}'
                  '${ready.order.moves.length - ready.unverifiedCount}'
                  '/${ready.order.moves.length}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoveTile(
    BuildContext context,
    S loc,
    OutboundCubit cubit,
    OutboundReady ready,
    MoveLine m,
  ) {
    final verified = ready.verifiedSkus.contains(m.productCode);
    final active = ready.activeSku == m.productCode;
    final lots = ready.lotAssignments
        .where((a) => a.productCode == m.productCode)
        .toList(growable: false);
    return ListTile(
      dense: true,
      selected: active,
      leading: Icon(
        verified ? Icons.check_circle : Icons.radio_button_unchecked,
        color: verified ? Colors.green : Colors.grey,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.qr_code_scanner),
        tooltip: loc.outboundScanHint,
        onPressed: ready.order.isDraft || ready.order.isConfirmed
            ? () => _scanSku(cubit)
            : null,
      ),
      title: Text(
        m.productCode,
        style: TextStyle(
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('× ${m.plannedQuantity}'),
          if (m.lotName != null)
            Text(
              '${loc.outboundLotPrefix}${m.lotName}',
              style: const TextStyle(color: Colors.blueGrey),
            ),
          for (final a in lots)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                a.lotName,
                style: const TextStyle(color: Colors.blue, fontSize: 11),
              ),
            ),
        ],
      ),
      onTap: () => cubit.selectLine(m.productCode),
    );
  }

  /// 扫码核对当前行 SKU（扫码结果与行 SKU 不符时由 cubit 提示）。
  Future<void> _scanSku(OutboundCubit cubit) async {
    final code = await context.push<String>(AppRoutePath.scan);
    if (code == null || code.isEmpty || !mounted) return;
    cubit.scanSku(code);
  }

  /// 活动行的批次手输登记（扫码登记经 cubit.scanLot，同一入口）。
  Widget _buildLotInput(
    BuildContext context,
    S loc,
    OutboundCubit cubit,
    OutboundReady ready,
  ) {
    final sku = ready.activeSku;
    if (sku == null || !ready.order.isConfirmed) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _lotController,
              decoration: InputDecoration(
                isDense: true,
                labelText: '${loc.outboundLotHint} ($sku)',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _registerLot(cubit),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: loc.outboundLotHint,
            onPressed: () => _scanLot(cubit),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: () => _registerLot(cubit),
            child: Text(loc.outboundRegister),
          ),
        ],
      ),
    );
  }

  /// 扫码登记批次（活动行）。
  Future<void> _scanLot(OutboundCubit cubit) async {
    final code = await context.push<String>(AppRoutePath.scan);
    if (code == null || code.isEmpty || !mounted) return;
    cubit.scanLot(code);
  }

  void _registerLot(OutboundCubit cubit) {
    final ok = cubit.scanLot(_lotController.text);
    if (ok) _lotController.clear();
  }

  Widget _buildLotChips(
    BuildContext context,
    S loc,
    OutboundCubit cubit,
    OutboundReady ready,
  ) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final a in ready.lotAssignments)
          InputChip(
            label: Text('${a.productCode} · ${a.lotName}'),
            deleteIcon: const Icon(Icons.close, size: 16),
            onDeleted: () => cubit.removeLot(a),
          ),
      ],
    );
  }

  Widget _buildActions(
    BuildContext context,
    S loc,
    OutboundCubit cubit,
    OutboundReady ready,
  ) {
    final canConfirm = ready.order.isDraft && !ready.busy;
    final canValidate = ready.order.isConfirmed && !ready.busy;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            if (ready.order.isDraft) ...[
              Expanded(
                child: FilledButton.tonal(
                  onPressed: canConfirm ? cubit.confirm : null,
                  child: Text(loc.outboundConfirm),
                ),
              ),
            ],
            if (ready.order.isConfirmed) ...[
              Expanded(
                child: FilledButton(
                  onPressed:
                      canValidate ? () => _onValidate(context, cubit, ready) : null,
                  child: Text(loc.outboundValidate),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _onValidate(
    BuildContext context,
    OutboundCubit cubit,
    OutboundReady ready,
  ) async {
    if (ready.allVerified) {
      await cubit.validate();
      return;
    }
    final loc = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.outboundUnverifiedLines),
        content: Text(loc.outboundUnverifiedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(loc.confirm),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.validate(allowUnverified: true);
    }
  }
}

/// 新建出库单弹层：选仓库 + 填客户 + 至少一行商品。
///
/// 提交成功时 pop(true)，由调用方提示并刷新；失败时留在弹层内可改。
class _CreateOutgoingSheet extends StatefulWidget {
  final List<OutboundWarehouse> warehouses;
  final S loc;
  final Future<bool> Function(String warehouse, String partner, List<OutboundMoveDraft> moves) onSubmit;

  const _CreateOutgoingSheet({
    required this.warehouses,
    required this.loc,
    required this.onSubmit,
  });

  @override
  State<_CreateOutgoingSheet> createState() => _CreateOutgoingSheetState();
}

class _CreateOutgoingSheetState extends State<_CreateOutgoingSheet> {
  String? _warehouse;
  final _partner = TextEditingController();
  final _lines = <({TextEditingController product, TextEditingController qty})>[
    (product: TextEditingController(), qty: TextEditingController()),
  ];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _warehouse = widget.warehouses.first.code;
  }

  @override
  void dispose() {
    _partner.dispose();
    for (final l in _lines) {
      l.product.dispose();
      l.qty.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final moves = <OutboundMoveDraft>[];
    for (final l in _lines) {
      final code = l.product.text.trim();
      final qty = int.tryParse(l.qty.text.trim()) ?? 0;
      if (code.isEmpty || qty <= 0) continue;
      moves.add(OutboundMoveDraft(productCode: code, plannedQuantity: qty));
    }
    setState(() => _busy = true);
    final ok = await widget.onSubmit(
      _warehouse ?? '',
      _partner.text.trim(),
      moves,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final loc = widget.loc;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.outboundCreate,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _warehouse,
              decoration: InputDecoration(
                labelText: loc.outboundPickWarehouse,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final w in widget.warehouses)
                  DropdownMenuItem(value: w.code, child: Text('${w.code} — ${w.name}')),
              ],
              onChanged: (v) => setState(() => _warehouse = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _partner,
              decoration: InputDecoration(
                labelText: loc.outboundPartner,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < _lines.length; i++) ...[
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _lines[i].product,
                      decoration: InputDecoration(
                        labelText: loc.outboundProduct,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _lines[i].qty,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: loc.outboundQuantity,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: loc.outboundRemoveLine,
                    icon: const Icon(Icons.close),
                    onPressed: _lines.length == 1
                        ? null
                        : () => setState(() {
                            final removed = _lines.removeAt(i);
                            removed.product.dispose();
                            removed.qty.dispose();
                          }),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            TextButton.icon(
              onPressed: () => setState(
                () => _lines.add(
                  (product: TextEditingController(), qty: TextEditingController()),
                ),
              ),
              icon: const Icon(Icons.add),
              label: Text(loc.outboundAddLine),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(loc.outboundSubmitCreate),
            ),
          ],
        ),
      ),
    );
  }
}
