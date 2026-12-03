import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/divine_name.dart';
import '../data/search.dart';
import '../theme/lantern_theme.dart';
import 'audio_buttons.dart';
import 'back_to_top.dart';
import 'daily_cards.dart';
import 'detail_screen.dart';
import 'strings.dart';
import 'widgets.dart';
import '../l10n/l10n.dart';

class NamesScreen extends StatefulWidget {
  const NamesScreen({super.key});

  @override
  State<NamesScreen> createState() => _NamesScreenState();
}

class _NamesScreenState extends State<NamesScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final all = scope.names.names;
    final shown = searchNames(all, _query, meaningOf: context.meaningOf);
    final anyDraft = all.any((n) => n.needsReview);

    return BackToTop(
      builder: (context, controller) => CustomScrollView(
        controller: controller,
        slivers: [
          SliverToBoxAdapter(child: _Header(draft: anyDraft)),
          const SliverToBoxAdapter(child: PushAskCard()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                key: const Key('search'),
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: context.strings.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.strings.clearSearch,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            _search.clear();
                            _query = '';
                          }),
                        ),
                ),
              ),
            ),
          ),
          if (shown.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(icon: Icons.search_off, message: context.strings.noSearchResults),
            )
          else
            SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (context, i) =>
                  NameTile(name: shown[i], onTap: () => _open(context, shown, i)),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  void _open(BuildContext context, List<DivineName> list, int index) {
    Navigator.of(context).push(detailRoute(ids: [for (final n in list) n.id], initialIndex: index));
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.draft});

  final bool draft;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    final count = AppScope.of(context).names.names.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(AppText.appName, style: text.displaySmall),
                ),
              ),
              const PlayAllButton(),
            ],
          ),
          Text(
            AppText.titleArabic,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: AppFonts.arabic,
              fontSize: 22,
              height: 1.7,
              color: p.goldText,
            ),
          ),
          const SizedBox(height: 10),
          const NameOfDayCard(),
          const SizedBox(height: 8),
          Text(context.strings.namesCount(count), style: text.bodySmall),
          if (draft) ...[
            const SizedBox(height: 10),
            Container(
              key: const Key('review-banner'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: p.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.gold.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.fact_check_outlined, size: 18, color: p.goldText),
                  const SizedBox(width: 10),
                  Expanded(child: Text(context.strings.reviewBanner, style: text.bodySmall)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
