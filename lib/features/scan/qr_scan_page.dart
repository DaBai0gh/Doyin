import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/api/device_bridge.dart';
import '../../widgets/app_icon.dart';

/// 真实摄像头扫码。
///
/// 用 `mobile_scanner`（原生 MLKit / AVFoundation），不是识别截图。
/// 扫到内容后按类型分流：
/// - 抖音链接 / 口令：直接打开作品或作者页；
/// - 其他 http 链接：问一下再打开；
/// - 纯文本：复制到剪贴板并提示。
class QrScanPage extends StatefulWidget {
  const QrScanPage({super.key});

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  bool _handled = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.isInitialized) return;
    switch (state) {
      case AppLifecycleState.resumed:
        _controller.start();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        _controller.stop();
      default:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handled) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstWhere((v) => v.trim().isNotEmpty, orElse: () => '');
    if (raw.isEmpty) return;
    _handled = true;
    await _controller.stop();
    if (!mounted) return;

    final target = _douyinTarget(raw);
    if (target != null) {
      await DeviceBridge.openUrl(target);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (raw.startsWith('http')) {
      final open = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('打开这个链接？'),
          content: Text(raw, maxLines: 3, overflow: TextOverflow.ellipsis),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('取消')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('打开')),
          ],
        ),
      );
      if (open == true) await launchUrl(Uri.parse(raw));
    } else {
      await Clipboard.setData(ClipboardData(text: raw));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('内容已复制')));
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// 抖音分享文案里常带 v.douyin.com 短链，或纯 8 位口令
  String? _douyinTarget(String raw) {
    final match = RegExp(r'https?://[^\s，,。]+').firstMatch(raw);
    if (match == null) return null;
    final url = match.group(0)!;
    if (url.contains('douyin.com') || url.contains('iesdouyin.com')) return url;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const AppIcon(AppIcons.close, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('扫一扫'),
        actions: [
          IconButton(
            tooltip: '切换闪光灯',
            icon: const AppIcon(AppIcons.campagne, size: 22),
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            tooltip: '切换摄像头',
            icon: const AppIcon(AppIcons.refresh, size: 22),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) {
              _error ??= _describe(error);
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, height: 1.5),
                  ),
                ),
              );
            },
          ),
          // 取景框
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                      color: Colors.white.withOpacity(.85), width: 2),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 56,
            child: IgnorePointer(
              child: Text(
                '对准二维码 / 抖音作品码',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _describe(MobileScannerException e) {
    if (e.errorCode == MobileScannerErrorCode.permissionDenied) {
      return '没有相机权限。到系统设置里给 Traces 打开相机后再回来。';
    }
    if (e.errorCode == MobileScannerErrorCode.unsupported) {
      return '这台设备的相机不支持实时扫码。';
    }
    return '相机启动失败：${e.errorDetails?.message ?? e.errorCode.name}';
  }
}
