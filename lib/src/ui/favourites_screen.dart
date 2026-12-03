import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import 'back_to_top.dart';
import 'detail_screen.dart';
import 'widgets.dart';
import '../l10n/l10n.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.favourites,
      builder: (context, _) {
        final ids = scope.favourites.ids;
        return BackToTop(
          builder: (context, controller) => CustomScrollView(
            controller: controller,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.strings.favouritesTitle,
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                  ),
                ),
              ),
              if (ids.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.favorite_border,
                    message: context.strings.noFavourites,
                  ),
                )
              else
                SliverList.builder(
                  itemCount: ids.length,
                  itemBuilder: (context, i) => NameTile(
                    name: scope.names.byId(ids[i]),
                    onTap: () => Navigator.of(context).push(detailRoute(ids: ids, initialIndex: i)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
