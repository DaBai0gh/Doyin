import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../widgets/avatar.dart';

/// 编辑资料：昵称 / 签名 / 头像地址
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.user});

  final User user;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _nick =
      TextEditingController(text: widget.user.nickname);
  late final TextEditingController _sign =
      TextEditingController(text: widget.user.signature);
  late final TextEditingController _avatar =
      TextEditingController(text: widget.user.avatar);
  bool _saving = false;

  @override
  void dispose() {
    _nick.dispose();
    _sign.dispose();
    _avatar.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await context.read<DouyinApi>().updateProfile(
            nickname: _nick.text.trim(),
            signature: _sign.text.trim(),
            avatar: _avatar.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('保存失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('编辑资料'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white38),
                  )
                : const Text('保存', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: Avatar(url: _avatar.text, size: 88)),
          const SizedBox(height: 20),
          _Field(label: '头像地址', controller: _avatar),
          const SizedBox(height: 14),
          _Field(label: '昵称', controller: _nick, maxLength: 24),
          const SizedBox(height: 14),
          _Field(label: '签名', controller: _sign, maxLines: 3, maxLength: 80),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.maxLines = 1,
    this.maxLength,
  });

  final String label;
  final TextEditingController controller;
  final int maxLines;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style:
                const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          maxLength: maxLength,
          style: const TextStyle(fontSize: 14),
          decoration: const InputDecoration(counterText: ''),
        ),
      ],
    );
  }
}
