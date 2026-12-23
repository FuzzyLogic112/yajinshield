import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

import '../services/media_validator.dart';
import '../theme/app_theme.dart';
import 'hairline_card.dart';

class SignaturePadCard extends StatefulWidget {
  const SignaturePadCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.savedPngBase64,
    required this.signedAtIso,
    required this.isLocked,
    required this.onSave,
    required this.onClear,
  });

  final String title;
  final String subtitle;
  final String? savedPngBase64;
  final String? signedAtIso;
  final bool isLocked;
  final ValueChanged<String> onSave;
  final VoidCallback onClear;

  @override
  State<SignaturePadCard> createState() => _SignaturePadCardState();
}

class _SignaturePadCardState extends State<SignaturePadCard> {
  late final SignatureController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 2.2,
      penColor: AppColors.ink,
      exportBackgroundColor: Colors.white,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveSignature() async {
    if (_controller.isEmpty || _controller.points.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先在签名区域完整手写签名')),
      );
      return;
    }
    final bytes = await _controller.toPngBytes();
    if (bytes == null || bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('签名导出失败，请重试')),
      );
      return;
    }
    widget.onSave(base64Encode(bytes));
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final Uint8List? savedBytes =
        MediaValidator.safeBase64Decode(widget.savedPngBase64);
    final hasSaved = savedBytes != null && savedBytes.isNotEmpty;
    final hasCorruptSaved = !hasSaved &&
        widget.savedPngBase64 != null &&
        widget.savedPngBase64!.isNotEmpty;
    final formattedTime =
        (widget.signedAtIso == null || widget.signedAtIso!.isEmpty)
            ? null
            : widget.signedAtIso!.replaceFirst('T', ' ').split('.').first;

    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (hasSaved)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.goodSoft,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: AppColors.good.withAlpha(60),
                      width: 0.8,
                    ),
                  ),
                  child: const Text(
                    '已签署',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.good,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 148,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xF0FFFFFF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasSaved
                ? Center(
                    child: Image.memory(
                      savedBytes,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Text(
                        '签名图片无法显示，请点击重签',
                        style: TextStyle(fontSize: 12.5, color: AppColors.damaged),
                      ),
                    ),
                  )
                : hasCorruptSaved
                    ? const Center(
                        child: Text(
                          '导入的签名数据已损坏，请重签',
                          style: TextStyle(fontSize: 12.5, color: AppColors.damaged),
                        ),
                      )
                    : widget.isLocked
                        ? const Center(
                            child: Text(
                              '记录已锁定，未签署',
                              style: TextStyle(fontSize: 13, color: AppColors.muted),
                            ),
                          )
                        : Signature(
                            controller: _controller,
                            backgroundColor: const Color(0xF0FFFFFF),
                          ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  formattedTime != null ? '签署时间：$formattedTime' : '请在上方区域手写签名',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
              if (!widget.isLocked) ...[
                if (hasSaved || hasCorruptSaved)
                  TextButton(
                    onPressed: widget.onClear,
                    child: const Text('重签'),
                  )
                else ...[
                  TextButton(
                    onPressed: _controller.clear,
                    child: const Text('清空'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton(
                    onPressed: _saveSignature,
                    child: const Text('确认签名'),
                  ),
                ],
              ],
            ],
          ),
        ],
      ),
    );
  }
}
