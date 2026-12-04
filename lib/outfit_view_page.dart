import 'package:flutter/material.dart';
import 'models.dart';
import 'theme.dart';

class OutfitViewPage extends StatelessWidget {
  const OutfitViewPage({super.key, required this.outfit});

  final Outfit outfit;

  /// Asks "Keep it / Delete". Only a Delete closes the page with `true`.
  Future<void> _confirmDelete(BuildContext context) async {
    final cs = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Delete this outfit?'),
        content: Text('"${outfit.title}" will be removed from your wardrobe.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final a = aestheticById(outfit.category);
    final accent = a == null ? Colors.white70 : readable(Color(a.color));
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: Colors.black.withValues(alpha: 0.45),
      foregroundColor: Colors.white,
      // Thin outline so the button also shows on the black background.
      side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Pinch to zoom.
          InteractiveViewer(
            maxScale: 4,
            child: Center(
              child: Hero(
                tag: 'outfit-${outfit.id}',
                child: Image.memory(
                  outfit.image,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
          // Title and notes over a dark fade at the bottom.
          Align(
            alignment: Alignment.bottomCenter,
            child: IgnorePointer(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  24,
                  96,
                  24,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xE6000000)],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(
                      '${a?.name ?? outfit.category} · '
                          '${formatDate(outfit.createdAt)}',
                      color: accent,
                    ),
                    const SizedBox(height: 8),
                    Text(outfit.title, style: serif(32, color: Colors.white)),
                    if (outfit.notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        outfit.notes,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          // Close and delete buttons.
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close',
                      style: buttonStyle,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Delete',
                      style: buttonStyle,
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => _confirmDelete(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}