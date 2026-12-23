import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'routes.dart';
import 'theme.dart';

/// Stand-in for a route that hasn't been ported yet. Shows which legacy
/// file to port and the parameters the route received, so navigation can be
/// tested end to end before the screens exist.
class UnmigratedScreen extends StatelessWidget {
  const UnmigratedScreen({super.key, required this.route, required this.state});

  final LegacyRoute route;
  final GoRouterState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final params = {...state.pathParameters, ...state.uri.queryParameters};
    final body = Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.construction_rounded, size: 40, color: p.amber),
            const SizedBox(height: 12),
            Text(route.path, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'legacy-rn/src/app/${route.legacyFile}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.mono
                  .copyWith(color: p.foregroundMuted),
            ),
            const SizedBox(height: 4),
            Text(route.status.name, style: TextStyle(color: p.foregroundMuted)),
            if (params.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(params.toString(), textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
    if (route.presentation == Presentation.tab) return body;
    return Scaffold(appBar: AppBar(), body: body);
  }
}
