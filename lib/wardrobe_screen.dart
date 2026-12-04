import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'add_outfit_sheet.dart';
import 'database.dart';
import 'models.dart';
import 'outfit_view_page.dart';
import 'theme.dart';

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({
    super.key,
    required this.user,
    this.isDarkMode = true,
    this.onToggleTheme,
    required this.onChangeStyle,
    required this.onLogout,
  });

  final User user;
  final bool isDarkMode;
  final VoidCallback? onToggleTheme;
  final VoidCallback onChangeStyle;
  final VoidCallback onLogout;

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  List<Outfit> _outfits = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Only the outfits of the aesthetic the user saved.
  Future<void> _load() async {
    final list = await db.outfits(
      widget.user.id,
      category: widget.user.aesthetic,
    );
    if (mounted) {
      setState(() {
        _outfits = list;
        _loaded = true;
      });
    }
  }

  Future<void> _add() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) =>
          AddOutfitSheet(user: widget.user, category: widget.user.aesthetic!),
    );
    if (saved == true) _load();
  }

  Future<void> _open(Outfit o) async {
    final deleted = await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, __, ___) => OutfitViewPage(outfit: o),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    if (deleted == true) {
      await db.deleteOutfit(widget.user.id, o.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = aestheticById(widget.user.aesthetic)!;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final isDark = widget.isDarkMode;

    final content = SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header(mine, narrow, isDark)),
              if (!_loaded)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_outfits.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyWardrobe(
                    aesthetic: mine,
                    isDark: isDark,
                    onAdd: _add,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                  sliver: SliverToBoxAdapter(
                    child: _OutfitMasonry(outfits: _outfits, onTap: _open),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onChangeStyle();
      },
      child: Scaffold(
        backgroundColor: isDark ? AppColors.bg : const Color(0xFFF6F6F9),
        floatingActionButton: _outfits.isEmpty
            ? null
            : FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: const Text('Add outfit'),
        ),
        body: isDark
            ? GlowBackground(color: Color(mine.color), child: content)
            : Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-1.0, -1.1),
              radius: 1.1,
              colors: [
                Color(mine.color).withValues(alpha: 0.16),
                const Color(0xFFF6F6F9),
              ],
            ),
          ),
          child: content,
        ),
      ),
    );
  }

  Widget _header(Aesthetic mine, bool narrow, bool isDark) {
    final n = _outfits.length;
    final titleColor = isDark ? Colors.white : const Color(0xFF14141A);
    final subColor = isDark ? Colors.white60 : Colors.black54;
    final btnBg = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.06);
    final btnFg = isDark ? Colors.white70 : Colors.black87;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tooltip(
                message: 'Change aesthetic',
                child: StylePill(
                  aesthetic: mine,
                  onTap: widget.onChangeStyle,
                  trailing: Icons.swap_horiz_rounded,
                ),
              ),
              const Spacer(),
              if (!narrow)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    widget.user.email,
                    style: TextStyle(color: subColor),
                  ),
                ),
              IconButton(
                tooltip:
                isDark ? 'Switch to light mode' : 'Switch to dark mode',
                onPressed: widget.onToggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  size: 20,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: btnBg,
                  foregroundColor: btnFg,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Log out',
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: btnBg,
                  foregroundColor: btnFg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Eyebrow(
            !_loaded
                ? ''
                : n == 1
                ? '1 fit saved'
                : '$n fits saved',
            color: isDark ? readable(Color(mine.color)) : Color(mine.color),
          ),
          const SizedBox(height: 8),
          Text(
            'My Wardrobe',
            style: serif(narrow ? 42 : 54, color: titleColor),
          ),
          const SizedBox(height: 8),
          Text(
            mine.vibe,
            style: TextStyle(fontSize: 15, color: subColor),
          ),
        ],
      ),
    );
  }
}

/// Outfit photos in staggered columns ("Pinterest" style).
class _OutfitMasonry extends StatelessWidget {
  const _OutfitMasonry({required this.outfits, required this.onTap});

  final List<Outfit> outfits;
  final void Function(Outfit) onTap;

  static const _ratios = [0.72, 0.9, 0.8, 0.66];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final columns = math.max(2, box.maxWidth ~/ 260);
        final lists = List.generate(columns, (_) => <Widget>[]);
        for (var i = 0; i < outfits.length; i++) {
          final o = outfits[i];
          lists[i % columns].add(
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _OutfitTile(
                outfit: o,
                ratio: _ratios[i % _ratios.length],
                onTap: () => onTap(o),
              ),
            ),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            for (final list in lists) Expanded(child: Column(children: list)),
          ],
        );
      },
    );
  }
}

class _OutfitTile extends StatelessWidget {
  const _OutfitTile({
    required this.outfit,
    required this.ratio,
    required this.onTap,
  });

  final Outfit outfit;
  final double ratio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: ratio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'outfit-${outfit.id}',
              child: Image.memory(
                outfit.image,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: 720,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: AppColors.surfaceHigh,
                  child: Center(child: Icon(Icons.broken_image_outlined)),
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(0, 0.1),
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xD9000000)],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    outfit.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatDate(outfit.createdAt).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWardrobe extends StatelessWidget {
  const _EmptyWardrobe({
    required this.aesthetic,
    required this.isDark,
    required this.onAdd,
  });

  final Aesthetic aesthetic;
  final bool isDark;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = Color(aesthetic.color);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 64),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [c.withValues(alpha: 0.35), c.withValues(alpha: 0.04)],
              ),
              border: Border.all(color: c.withValues(alpha: 0.5)),
            ),
            child: Icon(
              aestheticIcon(aesthetic.id),
              size: 46,
              color: isDark ? readable(c) : c,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Your ${aesthetic.name} closet\nis empty',
            textAlign: TextAlign.center,
            style: serif(
              28,
              color: isDark ? Colors.white : const Color(0xFF14141A),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Add a photo of your first fit and it will live here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Add your first fit'),
          ),
        ],
      ),
    );
  }
}