import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show AsnServiceV1AsnQcStatus, AsnServiceV1AsnStatus;
import 'package:go_wind_wms/generated/l10n.dart';
import 'package:go_wind_wms/src/core/constants/router_paths.dart';
import 'package:go_wind_wms/src/features/asn/domain/asn_models.dart';
import 'package:go_wind_wms/src/features/asn/presentation/asn_cubit.dart';
import 'package:go_wind_wms/src/features/asn/presentation/asn_state.dart';

/// ASN 详情页：单据头 + 明细三口径 + 收货/上架作业。
///
/// 收货（ANNOUNCED/RECEIVING 可用）：按行录入本次数量、质检结果、批次，
/// 防超收由前端预检 + 后端行级条件更新双保险。
/// 上架（RECEIVING 且质检通过可用）：按行录入数量并选目标库位，
/// 库位列表取自 `/app/v1/stock-locations`（仅 INTERNAL 可选）。
class AsnDetailPage extends StatefulWidget {
  final int asnId;

  const AsnDetailPage({super.key, required this.asnId});

  @override
  State<AsnDetailPage> createState() => _AsnDetailPageState();
}

class _AsnDetailPageState extends State<AsnDetailPage> {
  @override
  void initState() {
    super.initState();
    // 进入即按 id 拉详情（复用 cubit 但绕过 lookup——直接发详情态）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AsnCubit>().refreshDetail(widget.asnId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(loc.navInbound)),
      body: BlocConsumer<AsnCubit, AsnState>(
        listener: (context, state) {
          if (state is AsnFailureState) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    switch (state.message) {
                      'asnInvalidInput' => loc.asnInvalidInput,
                      'asnUnauthorized' => loc.asnUnauthorized,
                      'asnNetwork' => loc.asnNetwork,
                      'offlineQueued' => loc.offlineQueued,
                      _ => loc.asnUnknown,
                    },
                  ),
                ),
              );
          }
        },
        builder: (context, state) {
          if (state is AsnDetailReady) {
            return _buildDetail(context, loc, state.asn);
          }
          if (state is AsnLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(child: Text(loc.asnUnknown));
        },
      ),
    );
  }

  Widget _buildDetail(BuildContext context, S loc, AsnInfo asn) {
    final canReceive = asn.status == AsnServiceV1AsnStatus.asnAnnounced ||
        asn.status == AsnServiceV1AsnStatus.asnReceiving;
    final canPutaway = asn.status == AsnServiceV1AsnStatus.asnReceiving;

    return Column(
      children: [
        _buildHeader(context, loc, asn),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 8),
            itemCount: asn.lines.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final line = asn.lines[index];
              return _buildLineTile(context, loc, line);
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: canReceive
                        ? () => _showReceiveSheet(context, loc, asn)
                        : null,
                    child: Text(loc.asnActionReceive),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed:
                        canPutaway ? () => _showPutawaySheet(context, loc, asn) : null,
                    child: Text(loc.asnActionPutaway),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, S loc, AsnInfo asn) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    asn.asnNumber,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _statusChip(loc, asn.status),
                _buildActions(context, loc, asn),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${loc.asnWarehouse}: ${asn.warehouseCode}　'
              '${loc.asnPartner}: ${asn.partnerCode}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  /// header 右侧的更多动作：宣告到货 / 取消 / 完结。
  Widget _buildActions(BuildContext context, S loc, AsnInfo asn) {
    final isDraft = asn.status == AsnServiceV1AsnStatus.asnDraft;
    final canCancel =
        asn.status == AsnServiceV1AsnStatus.asnAnnounced ||
            asn.status == AsnServiceV1AsnStatus.asnReceiving;
    final canClose = canCancel;
    if (!isDraft && !canCancel) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      tooltip: loc.asnMoreActions,
      onSelected: (value) => _onAction(context, loc, asn, value),
      itemBuilder: (context) => [
        if (isDraft)
          PopupMenuItem(
            value: 'announce',
            child: Text(loc.asnActionAnnounce),
          ),
        if (canClose)
          PopupMenuItem(value: 'close', child: Text(loc.asnActionClose)),
        if (canCancel)
          PopupMenuItem(value: 'cancel', child: Text(loc.asnActionCancel)),
      ],
    );
  }

  Future<void> _onAction(
    BuildContext context,
    S loc,
    AsnInfo asn,
    String action,
  ) async {
    final cubit = context.read<AsnCubit>();
    final label = switch (action) {
      'announce' => loc.asnActionAnnounce,
      'close' => loc.asnActionClose,
      _ => loc.asnActionCancel,
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(label),
        content: Text(loc.asnActionConfirm(label, asn.asnNumber)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    switch (action) {
      case 'announce':
        await cubit.announce(asn.id);
      case 'close':
        await cubit.closeAsn(asn.id);
      default:
        await cubit.cancel(asn.id);
    }
  }

  Widget _buildLineTile(BuildContext context, S loc, AsnLineInfo line) {
    final loc2 = S.of(context);
    return ListTile(
      dense: true,
      title: Text(line.skuCode),
      subtitle: Text(
        '${loc2.asnQtyExpected} ${line.expectedQty} · '
        '${loc2.asnQtyReceived} ${line.receivedQty} · '
        '${loc2.asnQtyPutaway} ${line.putawayQty}',
      ),
      trailing: line.isQcPass
          ? null
          : Chip(
              label: Text(loc2.asnQcFail),
              visualDensity: VisualDensity.compact,
              backgroundColor: Colors.red.withValues(alpha: 0.1),
              labelStyle: const TextStyle(color: Colors.red, fontSize: 11),
            ),
    );
  }

  Widget _statusChip(S loc, AsnServiceV1AsnStatus? status) {
    final (label, color) = switch (status?.name) {
      'ASN_DRAFT' => (loc.asnStatusDraft, Colors.grey),
      'ASN_ANNOUNCED' => (loc.asnStatusAnnounced, Colors.blue),
      'ASN_RECEIVING' => (loc.asnStatusReceiving, Colors.orange),
      'ASN_COMPLETED' => (loc.asnStatusCompleted, Colors.green),
      'ASN_CANCELLED' => (loc.asnStatusCancelled, Colors.red),
      _ => ('—', Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12)),
    );
  }

  /// 扫库位码 → 按名称（忽略大小写与空白）匹配后回调选中；未命中提示。
  Future<void> _scanLocationFor(
    BuildContext context,
    S loc,
    List<LocationInfo> locations,
    void Function(int id) onPicked,
  ) async {
    final code = await _scan(context);
    if (code == null || !context.mounted) return;
    final wanted = code.trim().toLowerCase();
    for (final l in locations) {
      if (l.name.trim().toLowerCase() == wanted) {
        onPicked(l.id);
        return;
      }
    }
    _snack(context, loc.asnLocationNotFound);
  }

  /// 打开全屏扫码页，返回扫到的码文本（取消/空串返回 null）。
  Future<String?> _scan(BuildContext context) async {
    final code = await context.push<String>(AppRoutePath.scan);
    if (code == null || code.isEmpty) return null;
    return code;
  }

  /// 扫码累加数量：扫到的码匹配某行 SKU → 该行数量 +1（封顶 [cap]），
  /// 未命中 → 提示。用于「扫一下 +1」的计数作业。
  /// 命中行由 [onHit] 回调（可用来把提示或滚动定位到那行）。
  Future<void> _scanQtyFor(
    BuildContext context,
    S loc,
    List<AsnLineInfo> lines,
    int Function(AsnLineInfo line) cap,
    Map<int, TextEditingController> controllers,
    void Function(AsnLineInfo line) onHit,
  ) async {
    final code = await _scan(context);
    if (code == null || !context.mounted) return;
    final wanted = code.trim().toLowerCase();
    for (final line in lines) {
      if (line.skuCode.trim().toLowerCase() != wanted) continue;
      final limit = cap(line);
      if (limit <= 0) {
        _snack(context, loc.asnNothingToReceive);
        return;
      }
      final c = controllers[line.id] ??= TextEditingController();
      final current = int.tryParse(c.text.trim()) ?? 0;
      if (current >= limit) {
        _snack(context, loc.asnQtyAtLimit);
        return;
      }
      c.text = '${current + 1}';
      onHit(line);
      return;
    }
    _snack(context, loc.asnSkuNotInOrder);
  }

  /// 弹日期选择器，选定后回写 YYYY-MM-DD。
  Future<void> _pickExpiry(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(controller.text.trim()) ??
        now.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 20),
      helpText: S.of(context).asnExpiryDate,
    );
    if (picked == null) return;
    controller.text = _fmtDate(picked);
  }

  /// 解析扫码得到的效期文本。
  ///
  /// 兼容 YYYY-MM-DD / YYYYMMDD / YYYY/MM/DD / YYMMDD，以及 GS1 AI(17) 写法
  /// （`17270630`、`(17)270630`、`]17270630`，含后续 AI 时只取前 6 位）。
  /// 无法识别或日期溢出（如 2026-02-31）返回 null。
  DateTime? _parseExpiry(String raw) {
    var s = raw.trim().replaceAll(RegExp(r'^\]'), '');
    final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
    final hasGs1Ai = RegExp(r'^(?:17[()=:]|\(17\))').hasMatch(s);
    if (!hasGs1Ai &&
        digits.length == 8 &&
        s.length == 8 &&
        !digits.startsWith('17')) {
      s = digits; // 纯 8 位 YYYYMMDD
    } else if (hasGs1Ai) {
      final m = RegExp(r'^(?:17[()=:]?|\(17\))(\d{6})').firstMatch(s);
      if (m == null) return null;
      s = m.group(1)!;
    } else {
      final gs1 = RegExp(r'^(?:17[()=:]?)?(\d{6})(?:\d*|\(10\).*)$')
          .firstMatch(s);
      if (gs1 != null) s = gs1.group(1)!;
    }
    s = s.replaceAll(RegExp(r'[^0-9]'), '');
    if (s.length == 6) s = '20$s'; // YYMMDD
    if (s.length != 8) return null;
    final y = int.tryParse(s.substring(0, 4));
    final m = int.tryParse(s.substring(4, 6));
    final d = int.tryParse(s.substring(6, 8));
    if (y == null || m == null || d == null) return null;
    final dt = DateTime(y, m, d);
    // 回推校验，排掉 2026-02-31 这类溢出日期。
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  void _snack(BuildContext context, String text) {
    // 弹层/扫码回调可能在 async gap 后到达，用 maybeOf + mounted 守卫。
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ═══════════════════════ 收货 ═══════════════════════

  void _showReceiveSheet(BuildContext context, S loc, AsnInfo asn) {
    final cubit = context.read<AsnCubit>();
    final controllers = <int, TextEditingController>{};
    final lotControllers = <int, TextEditingController>{};
    final expiryControllers = <int, TextEditingController>{};
    final qc = <int, AsnServiceV1AsnQcStatus>{};

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (sheetContext, setSheetState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.asnReceiveTitle(asn.asnNumber),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final line in asn.lines)
                          if (line.remainingToReceive > 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${line.skuCode}（${loc.asnReceiveRemaining} '
                                    '${line.remainingToReceive}）',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: controllers[line.id] ??=
                                              TextEditingController(),
                                          keyboardType: TextInputType.number,
                                          decoration: InputDecoration(
                                            labelText: loc.asnReceiveQty,
                                            isDense: true,
                                            border: const OutlineInputBorder(),
                                            suffixIcon: IconButton(
                                              icon: const Icon(
                                                  Icons.qr_code_scanner),
                                              tooltip: loc.scanQtyAddOne,
                                              onPressed: () => _scanQtyFor(
                                                sheetContext,
                                                loc,
                                                asn.lines
                                                    .where((l) =>
                                                        l.remainingToReceive >
                                                        0)
                                                    .toList(),
                                                (l) => l.remainingToReceive,
                                                controllers,
                                                (_) => setSheetState(() {}),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SegmentedButton<String>(
                                        segments: [
                                          ButtonSegment(
                                            value: 'PASS',
                                            label: Text(loc.asnQcPass),
                                          ),
                                          ButtonSegment(
                                            value: 'PENDING',
                                            label: Text(loc.asnQcPending),
                                          ),
                                          ButtonSegment(
                                            value: 'FAIL',
                                            label: Text(loc.asnQcFail),
                                          ),
                                        ],
                                        showSelectedIcon: false,
                                        selected: {
                                          switch (qc[line.id]) {
                                            AsnServiceV1AsnQcStatus.qcPending =>
                                              'PENDING',
                                            AsnServiceV1AsnQcStatus.qcFail =>
                                              'FAIL',
                                            _ => 'PASS',
                                          }
                                        },
                                        onSelectionChanged: (selection) {
                                          setSheetState(() {
                                            qc[line.id] = switch (
                                                selection.first) {
                                              'PENDING' => AsnServiceV1AsnQcStatus
                                                  .qcPending,
                                              'FAIL' => AsnServiceV1AsnQcStatus
                                                  .qcFail,
                                              _ => AsnServiceV1AsnQcStatus.qcPass,
                                            };
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: lotControllers[line.id] ??=
                                        TextEditingController(),
                                    decoration: InputDecoration(
                                      labelText: loc.asnLotName,
                                      isDense: true,
                                      border: const OutlineInputBorder(),
                                      suffixIcon: IconButton(
                                        icon: const Icon(
                                            Icons.qr_code_scanner),
                                        tooltip: loc.scanTitle,
                                        onPressed: () async {
                                          final code = await _scan(
                                              sheetContext);
                                          if (code == null) return;
                                          (lotControllers[line.id] ??=
                                                  TextEditingController())
                                              .text = code;
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: expiryControllers[line.id] ??=
                                        TextEditingController(),
                                    keyboardType: TextInputType.datetime,
                                    readOnly: true,
                                    onTap: () => _pickExpiry(
                                      sheetContext,
                                      expiryControllers[line.id]!,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: loc.asnExpiryDate,
                                      hintText: 'YYYY-MM-DD',
                                      isDense: true,
                                      border: const OutlineInputBorder(),
                                      // 点击即开日期选择器；无日历可选的场景（扫批次码带效期）
                                      // 走右侧扫码，扫到的值直接填入。
                                      suffixIcon: IconButton(
                                        icon: const Icon(
                                            Icons.qr_code_scanner),
                                        tooltip: loc.scanTitle,
                                        onPressed: () async {
                                          final code =
                                              await _scan(sheetContext);
                                          if (code == null ||
                                              !sheetContext.mounted) {
                                            return;
                                          }
                                          final d = _parseExpiry(code);
                                          if (d == null) {
                                            _snack(sheetContext,
                                                loc.asnExpiryInvalid);
                                            return;
                                          }
                                          (expiryControllers[line.id] ??=
                                                  TextEditingController())
                                              .text = _fmtDate(d);
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: Text(loc.asnCancel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          final drafts = <ReceiveLineDraft>[];
                          for (final line in asn.lines) {
                            final c = controllers[line.id];
                            if (c == null) continue;
                            final qty = int.tryParse(c.text.trim()) ?? 0;
                            if (qty <= 0) continue;
                            if (qty > line.remainingToReceive) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(content: Text(loc.asnOverReceive)),
                                );
                              return;
                            }
                            DateTime? expiry;
                            final expiryRaw =
                                expiryControllers[line.id]?.text.trim();
                            if (expiryRaw != null && expiryRaw.isNotEmpty) {
                              expiry = _parseExpiry(expiryRaw);
                              if (expiry == null) {
                                _snack(context, loc.asnExpiryInvalid);
                                return;
                              }
                            }
                            drafts.add(
                              ReceiveLineDraft(
                                asnLineId: line.id,
                                quantity: qty,
                                qcStatus: qc[line.id] ??
                                    AsnServiceV1AsnQcStatus.qcPass,
                                lotName: lotControllers[line.id]?.text.trim(),
                                expiry: expiry,
                              ),
                            );
                          }
                          if (drafts.isEmpty) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text(loc.asnNothingToReceive)),
                              );
                            return;
                          }
                          final ok = await cubit.receive(asn.id, drafts);
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text(loc.asnReceiveSuccess)),
                              );
                          }
                        },
                        child: Text(loc.asnActionReceive),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  // ═══════════════════════ 上架 ═══════════════════════

  void _showPutawaySheet(BuildContext context, S loc, AsnInfo asn) {
    final cubit = context.read<AsnCubit>();
    final controllers = <int, TextEditingController>{};
    final selectedLocation = <int, int?>{};

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return FutureBuilder<List<LocationInfo>>(
          future: cubit.listLocations(),
          builder: (sheetContext, snapshot) {
            final locations = (snapshot.data ?? const <LocationInfo>[])
                .where((l) => l.id > 0)
                .toList();
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: StatefulBuilder(
                builder: (sheetContext, setSheetState) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.asnPutawayTitle(asn.asnNumber),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (asn.lines.any(
                          (l) => !l.isQcPass && l.receivedQty > l.putawayQty)) ...[
                        const SizedBox(height: 4),
                        Text(
                          loc.asnPutawayQcPendingHint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (final line in asn.lines)
                              if (line.isQcPass &&
                                  line.remainingToPutaway > 0)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${line.skuCode}（${loc.asnPutawayRemaining} '
                                        '${line.remainingToPutaway}）',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextFormField(
                                              controller:
                                                  controllers[line.id] ??=
                                                      TextEditingController(),
                                              keyboardType:
                                                  TextInputType.number,
                                              decoration: InputDecoration(
                                                labelText: loc.asnPutawayQty,
                                                isDense: true,
                                                border:
                                                    const OutlineInputBorder(),
                                                suffixIcon: IconButton(
                                                  icon: const Icon(
                                                      Icons.qr_code_scanner),
                                                  tooltip: loc.scanQtyAddOne,
                                                  onPressed: () =>
                                                      _scanQtyFor(
                                                    sheetContext,
                                                    loc,
                                                    asn.lines
                                                        .where((l) =>
                                                            l.isQcPass &&
                                                            l.remainingToPutaway >
                                                                0)
                                                        .toList(),
                                                    (l) =>
                                                        l.remainingToPutaway,
                                                    controllers,
                                                    (_) => setSheetState(
                                                        () {}),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child:
                                                DropdownButtonFormField<int>(
                                              initialValue: selectedLocation[line.id],
                                              isExpanded: true,
                                              decoration: InputDecoration(
                                                labelText: loc
                                                    .asnPutawayTargetLocation,
                                                isDense: true,
                                                border:
                                                    const OutlineInputBorder(),
                                                suffixIcon: IconButton(
                                                  icon: const Icon(
                                                      Icons.qr_code_scanner),
                                                  tooltip: loc.scanTitle,
                                                  onPressed: () =>
                                                      _scanLocationFor(
                                                    sheetContext,
                                                    loc,
                                                    locations,
                                                    (id) => setSheetState(
                                                        () => selectedLocation[
                                                                line.id] =
                                                            id),
                                                  ),
                                                ),
                                              ),
                                              items: locations
                                                  .map(
                                                    (l) =>
                                                        DropdownMenuItem<int>(
                                                      value: l.id,
                                                      child: Text(
                                                        l.name,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                              onChanged: (v) =>
                                                  setSheetState(() {
                                                selectedLocation[line.id] = v;
                                              }),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: Text(loc.asnCancel),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () async {
                              final drafts = <PutawayLineDraft>[];
                              for (final line in asn.lines) {
                                final c = controllers[line.id];
                                if (c == null) continue;
                                final qty = int.tryParse(c.text.trim()) ?? 0;
                                if (qty <= 0) continue;
                                if (qty > line.remainingToPutaway) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(loc.asnOverPutaway),
                                      ),
                                    );
                                  return;
                                }
                                final target = selectedLocation[line.id];
                                if (target == null) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content:
                                            Text(loc.asnLocationRequired),
                                      ),
                                    );
                                  return;
                                }
                                drafts.add(
                                  PutawayLineDraft(
                                    asnLineId: line.id,
                                    quantity: qty,
                                    targetLocationId: target,
                                  ),
                                );
                              }
                              if (drafts.isEmpty) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content:
                                          Text(loc.asnNothingToPutaway),
                                    ),
                                  );
                                return;
                              }
                              final ok = await cubit.putaway(asn.id, drafts);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                              if (ok && context.mounted) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(loc.asnPutawaySuccess),
                                    ),
                                  );
                              }
                            },
                            child: Text(loc.asnActionPutaway),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
