import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../services/local_photo_service.dart';

class PersonAvatar extends StatefulWidget {
  const PersonAvatar({
    super.key,
    required this.gymUid,
    required this.entity,
    required this.id,
    required this.name,
    this.hasLocalPhoto = false,
    this.radius = 22,
    this.onTap,
    this.showUploadBadge = false,
  });

  final String gymUid;
  final PhotoEntity entity;
  final String id;
  final String name;
  final bool hasLocalPhoto;
  final double radius;
  final VoidCallback? onTap;
  final bool showUploadBadge;

  @override
  State<PersonAvatar> createState() => _PersonAvatarState();
}

class _PersonAvatarState extends State<PersonAvatar> {
  File? _file;
  int _loadGen = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PersonAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        oldWidget.hasLocalPhoto != widget.hasLocalPhoto ||
        oldWidget.gymUid != widget.gymUid) {
      _load();
    }
  }

  Future<void> _load() async {
    final gen = ++_loadGen;
    if (kIsWeb || !widget.hasLocalPhoto) {
      if (mounted) setState(() => _file = null);
      return;
    }
    final file = await LocalPhotoService().getPhotoFile(widget.gymUid, widget.entity, widget.id);
    if (gen != _loadGen || !mounted) return;
    setState(() => _file = file);
  }

  void reload() => _load();

  @override
  Widget build(BuildContext context) {
    final initial = widget.name.trim().isNotEmpty ? widget.name.trim()[0].toUpperCase() : '?';
    final badgeSize = widget.radius < 26 ? 14.0 : 22.0;
    final iconSize = widget.radius < 26 ? 8.0 : 12.0;

    Widget avatar = CircleAvatar(
      radius: widget.radius,
      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
      backgroundImage: !kIsWeb && _file != null ? FileImage(_file!) : null,
      child: _file == null
          ? Text(
              initial,
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: widget.radius * 0.85,
              ),
            )
          : null,
    );

    if (widget.showUploadBadge) {
      avatar = Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Icon(Icons.camera_alt_rounded, size: iconSize, color: Colors.white),
            ),
          ),
        ],
      );
    }

    if (widget.onTap == null) return avatar;
    return GestureDetector(onTap: widget.onTap, child: avatar);
  }
}

class PersonPhotoPicker extends StatelessWidget {
  const PersonPhotoPicker({
    super.key,
    required this.name,
    this.previewFile,
    required this.onPick,
    this.onRemove,
    this.radius = 44,
  });

  final String name;
  final File? previewFile;
  final VoidCallback onPick;
  final VoidCallback? onRemove;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: radius,
              backgroundColor: AppColors.surfaceAlt,
              backgroundImage: previewFile != null ? FileImage(previewFile!) : null,
              child: previewFile == null
                  ? Text(
                      initial,
                      style: TextStyle(
                        fontSize: radius * 0.7,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    )
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPick,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(previewFile != null ? 'Change photo' : 'Add photo'),
            ),
            if (previewFile != null && onRemove != null) ...[
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Remove'),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Saved on this device only',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
