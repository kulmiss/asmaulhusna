import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/divine_name.dart';
import '../theme/lantern_theme.dart';
import '../theme/patterns.dart';
import '../l10n/l10n.dart';

/// Small gold "NEEDS REVIEW" chip.
class ReviewChip extends StatelessWidget {
  const ReviewChip({super.key});

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return Semantics(
      container: true,
      label: context.strings.contentNeedsReview,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: p.gold.withValues(alpha: 0.6)),
        ),
        child: Text(context.strings.needsReview, style: Theme.of(context).textTheme.labelSmall),
      ),
    );
  }
}

/// One row in a list of names.
class NameTile extends StatelessWidget {
  const NameTile({super.key, required this.name, required this.onTap});

  final DivineName name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    final favourites = AppScope.of(context).favourites;
    return ListenableBuilder(
      listenable: favourites,
      builder: (context, _) {
        final fav = favourites.isFavourite(name.id);
        return Semantics(
          button: true,
          label: [
            context.strings.nameRowLabel(name.id, name.transliteration, context.meaningOf(name)),
            if (fav) context.strings.favouriteMark,
          ].join(' '),
          onTapHint: context.strings.openHint,
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.line)),
              ),
              child: Row(
                children: [
                  NumberMedallion(number: name.id),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.transliteration, style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(context.meaningOf(name), style: text.bodySmall),
                      ],
                    ),
                  ),
                  if (fav)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.favorite, size: 16, color: p.goldText),
                    ),
                  const SizedBox(width: 6),
                  // Takes its share of the row, so every Arabic name ends on
                  // the same right edge.
                  Expanded(
                    child: Text(
                      name.arabic,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: TextStyle(
                        fontFamily: AppFonts.arabic,
                        fontSize: 26,
                        height: 1.6,
                        color: p.arabic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Centered icon + text for empty lists.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: p.goldText),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: p.inkMuted),
          ),
        ],
      ),
    );
  }
}
