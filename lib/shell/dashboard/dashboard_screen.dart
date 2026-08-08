import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import '../../core/theme/glass_surface.dart';
import '../../core/updater/app_updater.dart';
import '../../subapps/registry.dart';
import '../../subapps/subapp.dart';

/// Tile grid rendered from the sub-app registry.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _surfaceUpdates());
  }

  /// Surfaces OTA patch state as a banner: "downloading" while a new patch
  /// is fetched, then "restart to apply" once it's ready.
  Future<void> _surfaceUpdates() async {
    final updater = ref.read(shorebirdUpdaterProvider);
    if (!updater.isAvailable) return;
    final status = await updater.checkForUpdate();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    switch (status) {
      case UpdateStatus.outdated:
        messenger.showMaterialBanner(
          const MaterialBanner(
            content: Text('Update available — downloading…'),
            actions: [SizedBox.shrink()],
          ),
        );
        try {
          await updater.update();
          if (!mounted) return;
          messenger
            ..clearMaterialBanners()
            ..showMaterialBanner(_restartBanner(messenger));
        } on UpdateException {
          if (mounted) messenger.clearMaterialBanners();
        }
      case UpdateStatus.restartRequired:
        messenger.showMaterialBanner(_restartBanner(messenger));
      case UpdateStatus.upToDate:
      case UpdateStatus.unavailable:
        break;
    }
  }

  MaterialBanner _restartBanner(ScaffoldMessengerState messenger) {
    return MaterialBanner(
      content: const Text(
        'Update ready — fully close and reopen the app to apply.',
      ),
      actions: [
        TextButton(
          onPressed: messenger.clearMaterialBanners,
          child: const Text('Dismiss'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GlassAppBar(
        title: const Text('The Multi Tool'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [for (final app in subApps) _SubAppTile(app: app)],
      ),
    );
  }
}

class _SubAppTile extends StatelessWidget {
  const _SubAppTile({required this.app});

  final SubApp app;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/apps/${app.id}'),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(app.icon, size: 48),
            const SizedBox(height: 12),
            Text(app.name, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
