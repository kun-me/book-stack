import 'package:book_stack/features/scan/application/scan_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScanPage extends ConsumerStatefulWidget {
  const ScanPage({super.key});

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage> {
  final MobileScannerController _cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8],
  );

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scanControllerProvider);

    ref.listen(scanControllerProvider, (previous, next) {
      if (next.message != null && next.message != previous?.message) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(next.message!)));
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('bookStack · 扫描入库')),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: MobileScanner(
              controller: _cameraController,
              onDetect: (capture) {
                if (capture.barcodes.isEmpty) {
                  return;
                }
                final code = capture.barcodes.first.rawValue;
                if (code == null || code.isEmpty) {
                  return;
                }
                ref
                    .read(scanControllerProvider.notifier)
                    .onBarcodeDetected(code);
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _statusText(state.status),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (state.detectedIsbn != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '识别结果：${state.detectedIsbn}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: state.status == ScanStatus.loading
                          ? null
                          : () {
                              ref
                                  .read(scanControllerProvider.notifier)
                                  .confirmDetectedIsbnAndImport();
                            },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('确认添加并获取图书信息'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      ref.read(scanControllerProvider.notifier).resetToIdle();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('重置状态并继续扫描'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _cameraController.toggleTorch(),
                    icon: const Icon(Icons.flashlight_on),
                    label: const Text('切换闪光灯'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _showManualIsbnInput,
                    icon: const Icon(Icons.keyboard),
                    label: const Text('手动输入 ISBN'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusText(ScanStatus status) {
    switch (status) {
      case ScanStatus.idle:
        return '请将 ISBN 条码放入取景框内，识别后需确认再添加';
      case ScanStatus.loading:
        return '正在获取图书信息并写入书架...';
      case ScanStatus.success:
        return '入库成功，可继续扫描下一本';
      case ScanStatus.error:
        return '处理失败，请调整后重试';
    }
  }

  Future<void> _showManualIsbnInput() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('手动输入 ISBN'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: '例如 978-7-5327-9015-9',
              labelText: 'ISBN',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('确认'),
            ),
          ],
        );
      },
    );

    if (result == null || result.isEmpty) {
      return;
    }

    await ref.read(scanControllerProvider.notifier).onManualIsbnSubmitted(result);
  }
}
