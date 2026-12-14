import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../services/demo_data.dart';

class MemberAvatar extends StatelessWidget {
  final int? memberNo;
  final String name;
  final String? photoPath;
  final Uint8List? previewBytes;
  final double size;
  final double borderRadius;
  final Widget? fallback;

  const MemberAvatar({
    super.key,
    this.memberNo,
    required this.name,
    this.photoPath,
    this.previewBytes,
    this.size = 52,
    this.borderRadius = 12,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim().substring(0, 1) : '?';
    final image = _resolveImageWidget(initial);

    if (image == null && fallback != null) {
      return fallback!;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.badgeBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.badgeBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: image ?? _fallback(initial),
      ),
    );
  }

  Widget? _resolveImageWidget(String initial) {
    // 1. 선택 직후 미리보기 바이트가 있는 경우 최우선 표시
    if (previewBytes != null && previewBytes!.isNotEmpty) {
      return Image.memory(
        previewBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(initial),
      );
    }

    final raw = (photoPath ?? '').trim();

    // 2. 데모/로컬 캐시에 저장된 회원 사진 바이트 확인
    if (memberNo != null && (raw.isEmpty || raw.startsWith('local://'))) {
      final cached = DemoDataStore.instance.getMemberPhotoBytes(memberNo!);
      if (cached != null && cached.isNotEmpty) {
        return Image.memory(
          cached,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(initial),
        );
      }
    }

    if (raw.isEmpty) {
      return null;
    }

    // 3. Base64 Data URI 지원
    if (raw.startsWith('data:image/')) {
      final commaIdx = raw.indexOf(',');
      if (commaIdx != -1) {
        try {
          final bytes = base64Decode(raw.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallback(initial),
          );
        } catch (_) {}
      }
    }

    // 4. 로컬 파일 경로(서버 상대 경로가 아닌 실제 로컬 파일일 때만)
    final isServerRel = raw.startsWith('/static/') || raw.startsWith('static/');
    if (!kIsWeb && !isServerRel && !raw.startsWith('http://') && !raw.startsWith('https://')) {
      if (!raw.startsWith('local://')) {
        final filePath = raw.startsWith('file://') ? raw.replaceFirst('file://', '') : raw;
        final file = File(filePath);
        if (file.existsSync()) {
          return Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallback(initial),
          );
        }
      }
      // 임시 캐시 파일이 정리되었더라도 저장된 바이트가 있으면 표시
      if (memberNo != null) {
        final cached = DemoDataStore.instance.getMemberPhotoBytes(memberNo!);
        if (cached != null && cached.isNotEmpty) {
          return Image.memory(
            cached,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallback(initial),
          );
        }
      }
    }

    // 5. 서버 URL 또는 서버 상대 경로(/static/uploads/members/... 등)
    if (raw.startsWith('local://')) {
      return null;
    }
    final url = ApiConf.resolveMediaUrl(raw);
    if (url.isEmpty) return null;
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _fallback(initial),
    );
  }

  Widget _fallback(String initial) {
    if (fallback != null) {
      return fallback!;
    }
    return Center(
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryInk,
        ),
      ),
    );
  }
}
