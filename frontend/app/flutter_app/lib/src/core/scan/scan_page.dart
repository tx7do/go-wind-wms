import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:go_wind_wms/generated/l10n.dart';

/// 全屏扫码页（QR / Code128 / EAN13 等，mobile_scanner）。
///
/// 用法：`final code = await context.push<String>(AppRoutePath.scan);`
/// 识别成功即 pop 返回码文本；底部提供手动输入回退（Web/无相机场景）。
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  late final MobileScannerController _controller;
  final _manualController = TextEditingController();
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    // 只在 initState 建一次：controller 是 ValueNotifier，每次 build 新建会
    // 导致 MobileScanner 反复重挂载。
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      formats: const [
        BarcodeFormat.qrCode,
        BarcodeFormat.code128,
        BarcodeFormat.code39,
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _manualController.dispose();
    super.dispose();
  }

  void _popWith(String code) {
    if (_handled || !mounted) return;
    _handled = true;
    Navigator.of(context).pop(code);
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.isNotEmpty) {
        _popWith(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = S.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.scanTitle),
        actions: [
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final torchOn = _controller.value.torchState == TorchState.on;
              return IconButton(
                tooltip: loc.scanTorch,
                icon: Icon(torchOn ? Icons.flash_on : Icons.flash_off),
                onPressed: () async {
                  // 相机未就绪时 toggleTorch 会抛，静默忽略。
                  try {
                    await _controller.toggleTorch();
                  } on MobileScannerException {
                    // 忽略：相机尚未初始化或手电筒不可用。
                  }
                },
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildScanner(context, loc)),
          _buildManualInput(context, loc),
        ],
      ),
    );
  }

  /// 相机不可用（Web/权限拒绝）时 MobileScanner 自带错误占位，
  /// 手动输入回退始终可用。
  Widget _buildScanner(BuildContext context, S loc) {
    return Stack(
      alignment: Alignment.center,
      children: [
        MobileScanner(controller: _controller, onDetect: _onDetect),
        // 取景框（纯装饰，居中描边，不参与命中测试）。
        IgnorePointer(
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        Positioned(
          bottom: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              loc.scanHintCenter,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildManualInput(BuildContext context, S loc) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _manualController,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: loc.scanManualHint,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (v) {
                  final code = v.trim();
                  if (code.isNotEmpty) _popWith(code);
                },
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                final code = _manualController.text.trim();
                if (code.isNotEmpty) _popWith(code);
              },
              child: Text(loc.confirm),
            ),
          ],
        ),
      ),
    );
  }
}
