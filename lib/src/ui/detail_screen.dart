import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/divine_name.dart';
import '../theme/lantern_theme.dart';
import '../theme/patterns.dart';
import 'arabic_marquee.dart';
import 'audio_buttons.dart';
import 'motion.dart';
import 'tasbih_screen.dart';
import 'widgets.dart';
import '../l10n/l10n.dart';

/// Route to the name page (named for screen statistics).
Route<void> detailRoute({required List<int> ids, required int initialIndex}) =>
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'name_detail'),
      builder: (_) => DetailScreen(ids: ids, initialIndex: initialIndex),
    );

/// Swipe through [ids], starting at [initialIndex].
class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.ids, required this.initialIndex})
    : assert(ids.length > 0);

  final List<int> ids;
  final int initialIndex;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final PageController _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _logged = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_logged) {
      _logged = true;
      AppScope.of(context).telemetry.event('name_open', {'name_id': widget.ids[_index]});
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = LanternPalette.of(context);
    final current = scope.names.byId(widget.ids[_index]);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          '${current.id} / ${scope.names.names.length}',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 13),
        ),
        centerTitle: true,
        actions: [
          ListenableBuilder(
            listenable: scope.favourites,
            builder: (context, _) {
              final fav = scope.favourites.isFavourite(current.id);
              return IconButton(
                key: const Key('favourite'),
                tooltip: fav ? context.strings.removeFavourite : context.strings.addFavourite,
                isSelected: fav,
                color: p.goldText,
                onPressed: () {
                  scope.telemetry.event('favourite', {'name_id': current.id, 'on': fav ? 0 : 1});
                  scope.favourites.toggle(current.id);
                },
                icon: const Icon(Icons.favorite_border),
                selectedIcon: const Icon(Icons.favorite),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: LanternBackground(
        child: PageView.builder(
          controller: _pages,
          itemCount: widget.ids.length,
          onPageChanged: (i) {
            setState(() => _index = i);
            scope.telemetry.event('name_open', {'name_id': widget.ids[i]});
          },
          itemBuilder: (context, i) => NameDetailView(name: scope.names.byId(widget.ids[i])),
        ),
      ),
    );
  }
}

class NameDetailView extends StatelessWidget {
  const NameDetailView({super.key, required this.name});

  final DivineName name;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          FadeIn(child: _ArabicPanel(name: name)),
          const SizedBox(height: 18),
          Semantics(
            header: true,
            child: Text(
              name.transliteration,
              textAlign: TextAlign.center,
              style: text.headlineMedium,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.meaningOf(name),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500,
              fontSize: 20,
              height: 1.3,
              color: p.goldText,
            ),
          ),
          const SizedBox(height: 14),
          Center(child: PlayNameButton(id: name.id)),
          const SizedBox(height: 6),
          Center(child: _TasbihButton(name: name)),
          const SizedBox(height: 14),
          _SourcesCard(name: name),
        ],
      ),
    );
  }
}

class _ArabicPanel extends StatelessWidget {
  const _ArabicPanel({required this.name});

  final DivineName name;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return Semantics(
      container: true,
      label: context.strings.arabicLabel(name.transliteration),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: p.gold.withValues(alpha: 0.8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            const ArabesqueBand(),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: CustomPaint(
                painter: ArchFramePainter(
                  stroke: p.gold.withValues(alpha: 0.7),
                  fill: p.gold.withValues(alpha: 0.06),
                ),
                child: Container(
                  height: 190,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.fromLTRB(16, 26, 16, 6),
                  child: ArabicMarquee(
                    text: name.arabic,
                    style: TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontWeight: FontWeight.w700,
                      fontSize: 66,
                      height: 1.75,
                      color: p.arabic,
                      shadows: [
                        if (Theme.of(context).brightness == Brightness.dark)
                          Shadow(color: p.gold.withValues(alpha: 0.35), blurRadius: 22),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const ArabesqueBand(),
          ],
        ),
      ),
    );
  }
}

class _SourcesCard extends StatelessWidget {
  const _SourcesCard({required this.name});

  final DivineName name;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    final strings = context.strings;
    final meanings = AppScope.of(context).meanings;
    final somali = strings.languageCode == 'so';
    final arabicLine = !name.spellingFromQuran
        ? strings.sourceArabicTirmidhi
        : name.spellingRefHidden
        ? strings.sourceArabicQuran
        : strings.sourceArabicQuranRef(name.spellingRef);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(strings.meaningAndSources, style: text.labelSmall)),
              if (name.needsReview ||
                  (somali && meanings.hasSomali(name.id) && !meanings.somaliApproved(name.id)))
                const ReviewChip(),
            ],
          ),
          const SizedBox(height: 10),
          if (name.hasExplanation) ...[
            Text(name.explanation, style: text.bodyMedium),
            const SizedBox(height: 6),
            Text(name.explanationSource, style: text.bodySmall),
            const SizedBox(height: 12),
          ],
          Text(arabicLine, style: text.bodySmall),
          const SizedBox(height: 4),
          if (somali && meanings.hasSomali(name.id))
            Text(strings.meaningSourceLine(meanings.somaliSource(name.id)), style: text.bodySmall)
          else ...[
            Text(strings.meaningSourceLine(name.meaningSource), style: text.bodySmall),
            if (somali) ...[
              const SizedBox(height: 4),
              Text(strings.somaliMeaningMissing, style: text.bodySmall),
            ],
          ],
        ],
      ),
    );
  }
}

class _TasbihButton extends StatelessWidget {
  const _TasbihButton({required this.name});

  final DivineName name;

  @override
  Widget build(BuildContext context) {
    final tasbih = AppScope.of(context).tasbih;
    final p = LanternPalette.of(context);
    return ListenableBuilder(
      // The daily clock too: at midnight "today" starts again from 0.
      listenable: Listenable.merge([tasbih, AppScope.of(context).daily]),
      builder: (context, _) {
        final today = tasbih.today(name.id);
        return OutlinedButton.icon(
          key: const Key('open-tasbih'),
          style: OutlinedButton.styleFrom(
            foregroundColor: p.goldText,
            side: BorderSide(color: p.gold.withValues(alpha: 0.7)),
            minimumSize: const Size(160, 48),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: 'tasbih'),
              builder: (_) => TasbihScreen(name: name),
            ),
          ),
          icon: const Icon(Icons.touch_app_outlined),
          label: Text(today == 0 ? context.strings.tasbih : context.strings.tasbihToday(today)),
        );
      },
    );
  }
}
