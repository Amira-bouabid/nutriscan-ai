import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});
  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _picker = ImagePicker();
  File? _file;
  bool _uploading = false;
  String? _error;

  Future<void> _pick(ImageSource source) async {
    final x = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 80); // compression côté client
    if (x == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _file = File(x.path);
      _uploading = true;
      _error = null;
    });
    try {
      final id = await ref.read(apiProvider).createScan(_file!);
      if (!mounted) return;
      await context.push('/result/$id', extra: x.path);
    } catch (e) {
      setState(() => _error = "L'envoi a échoué. Vérifie ta connexion et réessaie.");
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _file = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Scanner un repas', style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Cadre ton assiette de dessus, bien éclairée.', style: tt.bodyLarge),
            const SizedBox(height: 24),
            Expanded(
              child: Hero(
                tag: 'scan-image',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: AppColors.forest),
                      if (_file != null) Image.file(_file!, fit: BoxFit.cover),
                      CustomPaint(painter: _ViewfinderPainter()),
                      Center(
                        child: _uploading
                            ? const Column(mainAxisSize: MainAxisSize.min, children: [
                                CircularProgressIndicator(color: AppColors.peach),
                                SizedBox(height: 14),
                                Text('Envoi…', style: TextStyle(color: AppColors.cream)),
                              ])
                            : const Icon(Icons.restaurant, size: 56, color: AppColors.mint),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _uploading ? null : () => _pick(ImageSource.camera),
              icon: const Icon(Icons.photo_camera),
              label: const Text('Prendre une photo'),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: _uploading ? null : () => _pick(ImageSource.gallery), child: const Center(child: Text('Choisir dans la galerie'))),
          ],
        ),
      ),
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const m = 28.0, l = 40.0;
    void corner(double x, double y, double dx, double dy) {
      canvas.drawLine(Offset(x, y), Offset(x + dx * l, y), p);
      canvas.drawLine(Offset(x, y), Offset(x, y + dy * l), p);
    }

    corner(m, m, 1, 1);
    corner(size.width - m, m, -1, 1);
    corner(m, size.height - m, 1, -1);
    corner(size.width - m, size.height - m, -1, -1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
