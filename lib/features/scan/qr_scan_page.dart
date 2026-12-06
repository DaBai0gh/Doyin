import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/api/device_bridge.dart';
import '../../widgets/app_icon.dart';

/// 真实摄像头扫码。
///
/// 几个稳定性要点（都踩过）：
/// 1. `autoStart: false`，等第一帧之后再自己 `start()`，避免 widget 还没挂好就开相机；
/// 2. `start()` 前不吃「权限检查」API（5.x 的 state 没有 hasCameraPermission），
///    而是捕获 `MobileScannerException.permissionDenied` 再给可操作文案；
/// 3. 全流程一个 `_disposed` 闸门：页面销毁后不再 start/stop，避免
///    原生侧拿到已经被回收的对象（真机上就是那句 getClass() on null）；
/// 4. start/stop 用 `_busy` 串行化，避免生命周期切来切去时的竞态。
class QrScanPage extends StatefulWidget {
  const QrScanPage({super.key});

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> with WidgetsBindingObserver {
  late final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _disposed = false;

  /// 串行化原生相机的 start/stop：生命周期切换很快时，丢弃会导致相机卡在
  /// 「开着但没人管」的状态，所以排队执行，而不是 busy 直接 return。
  Future<void> _serial = Future<void>.value();
  bool _handled = false;
  String? _error;
  StreamSubscription<BarcodeCapture>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = _controller.barcodes.listen(_onBarcode);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    switch (state) {
      case AppLifecycleState.resumed:
        _start();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        _stop();
      default:
        break;
    }
  }

  Future<void> _enqueue(Future<void> Function() op) {
    final next = _serial.then((_) => op());
    _serial = next.catchError((Object _) {});
    return next;
  }

  Future<void> _start() => _enqueue(() async {
        if (_disposed || _handled) return;
        try {
          await _controller.start();
        } on MobileScannerException catch (e) {
          _fail(e);
          return;
        } catch (_) {
          _fail(null);
          return;
        }
        // 有的机型 start() 不抛异常，而是把错误塞进 value.error
        final err = _controller.value.error;
        if (!_disposed && err != null) _fail(err);
      });

  Future<void> _stop() => _enqueue(() async {
        if (_disposed) return;
        try {
          await _controller.stop();
        } catch (_) {
          // 相机没起来时 stop 会抛，忽略
        }
      });

  void _fail(MobileScannerException? e) {
    if (_disposed) return;
    setState(() => _error = _describe(e));
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onBarcode(BarcodeCapture capture) {
    if (_handled) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstWhere((v) => v.trim().isNotEmpty, orElse: () => '');
    if (raw.isEmpty) return;
    _handleRaw(raw);
  }

  /// 相册识别：不依赖相机，权限被拒时也能用
  Future<void> _pickAndScan() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null || _disposed) return;
      final capture = await _controller.analyzeImage(file.path);
      final raw = capture?.barcodes
          .map((b) => b.rawValue)
          .whereType<String>()
          .firstWhere((v) => v.trim().isNotEmpty, orElse: () => '');
      if (_disposed) return;
      if (raw == null || raw.isEmpty) {
        _snack('这张图里没找到二维码');
        return;
      }
      await _handleRaw(raw);
    } catch (_) {
      if (!_disposed) _snack('这张图读不出来，换一张试试');
    }
  }

  Future<void> _handleRaw(String raw) async {
    if (_handled) return;
    _handled = true;
    await _stop();
    if (_disposed || !mounted) return;

    final target = _douyinTarget(raw);
    if (target != null) {
      await DeviceBridge.openUrl(target);
      if (mounted && !_disposed) Navigator.of(context).pop();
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
      if (open == true) {
        try {
          await launchUrl(Uri.parse(raw));
        } catch (_) {
          if (!_disposed) _snack('这个链接打不开');
        }
      }
    } else {
      await Clipboard.setData(ClipboardData(text: raw));
      if (!_disposed) _snack('内容已复制');
    }
    if (mounted && !_disposed) Navigator.of(context).pop();
  }

  void _snack(String text) {
    if (!mounted || _disposed) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// 抖音分享文案里常带 v.douyin.com 短链，也可能夹在一段话里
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
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('扫一扫'),
        actions: [
          IconButton(
            tooltip: '相册识别',
            icon: const AppIcon(AppIcons.photo_library_outlined, size: 22),
            onPressed: _pickAndScan,
          ),
          IconButton(
            tooltip: '切换闪光灯',
            icon: const AppIcon(AppIcons.campagne, size: 22),
            onPressed: () async {
              if (_disposed) return;
              try {
                await _controller.toggleTorch();
              } catch (_) {
                _snack('这台设备没有可用的闪光灯');
              }
            },
          ),
          IconButton(
            tooltip: '切换摄像头',
            icon: const AppIcon(AppIcons.refresh, size: 22),
            onPressed: () async {
              if (_disposed) return;
              try {
                await _controller.switchCamera();
              } catch (_) {
                _snack('只有一个可用摄像头');
              }
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            errorBuilder: (context, error, child) {
              _error ??= _describe(error);
              return _ErrorPane(message: _error!);
            },
          ),
          // 取景框
          if (_error == null)
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 208,
                  height: 208,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                        color: Colors.white.withOpacity(.85), width: 2),
                  ),
                ),
              ),
            ),
          if (_error != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: 40,
              child: FilledButton.tonalIcon(
                onPressed: _pickAndScan,
                icon: const AppIcon(AppIcons.photo_library_outlined, size: 18),
                label: const Text('从相册选图识别'),
              ),
            ),
        ],
      ),
    );
  }

  /// 错误分型：只给人能执行的下一步，不回显原生异常
  String _describe(MobileScannerException? e) {
    switch (e?.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return '没有相机权限。\n\n去手机的「设置 → 应用 → Traces → 权限」里把「相机」打开，'
            '再回到这里。现在也可以先用右上角的相册识别。';
      case MobileScannerErrorCode.unsupported:
        return '这台设备的相机不支持实时扫码。\n\n可以点下面的按钮，从相册选图识别。';
      default:
        return '相机没能启动。\n\n可能是被其他应用占着（后台的视频通话、相机 App），'
            '关掉它们再进；也可以直接用相册识别。';
    }
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(AppIcons.videocam_outlined, size: 44),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                height: 1.6,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
