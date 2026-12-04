import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'camera_screen.dart';
import 'database.dart';
import 'models.dart';
import 'theme.dart';

class AddOutfitSheet extends StatefulWidget {
  const AddOutfitSheet({super.key, required this.user, required this.category});

  final User user;

  /// The user's saved aesthetic: new outfits always go into it.
  final String category;

  @override
  State<AddOutfitSheet> createState() => _AddOutfitSheetState();
}

class _AddOutfitSheetState extends State<AddOutfitSheet> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  Uint8List? _image; // the photo, kept in memory until we press Save
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Opens the camera and keeps the photo bytes.
  Future<void> _pick() async {
    final bytes = await CameraScreen.takePhoto(context);
    if (bytes == null || !mounted) return; // closed without a photo
    setState(() {
      _image = bytes;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_image == null) {
      setState(() => _error = 'Take a photo of your outfit first.');
      return;
    }
    setState(() => _saving = true);
    await db.addOutfit(
      userId: widget.user.id,
      category: widget.category,
      title: _title.text,
      notes: _notes.text,
      image: _image!,
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final a = aestheticById(widget.category)!;
    return Padding(
      // Move up when the keyboard opens.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Add to wardrobe'),
                      const SizedBox(height: 4),
                      Text('New fit', style: serif(30)),
                    ],
                  ),
                ),
                StylePill(aesthetic: a),
              ],
            ),
            const SizedBox(height: 18),
            _PhotoBox(image: _image, accent: Color(a.color), onTap: _pick),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. Friday gig fit',
                prefixIcon: Icon(Icons.edit_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'e.g. thrifted jacket, Docs, silver rings',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              ErrorBanner(_error!),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Save outfit'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The big photo area in the "New fit" sheet.
class _PhotoBox extends StatelessWidget {
  const _PhotoBox({
    required this.image,
    required this.accent,
    required this.onTap,
  });

  final Uint8List? image;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SizedBox(
        height: math.min(box.maxWidth * 0.95, 380),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image == null)
                CustomPaint(
                  foregroundPainter: _DashedBorder(
                    Colors.white.withValues(alpha: 0.22),
                  ),
                  child: ColoredBox(
                    color: Colors.white.withValues(alpha: 0.03),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.18),
                          ),
                          child: Icon(
                            Icons.photo_camera_outlined,
                            size: 30,
                            color: readable(accent),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Tap to take a photo',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Stand back so the whole fit is in frame',
                          style: TextStyle(fontSize: 12.5, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Image.memory(image!, fit: BoxFit.cover, gaplessPlayback: true),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'Retake',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints a dashed rounded border.
class _DashedBorder extends CustomPainter {
  _DashedBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(23),
        ),
      );
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 14) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 8, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}