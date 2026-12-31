import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/app_update.dart';
import '../../providers/update_providers.dart';
import '../widgets/update_dialog.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'search_screen.dart';
import 'tags_screen.dart';
import 'account/account_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;
  final Set<int> _mountedTabs = {0};
  bool _updateDialogShown = false;

  static const _screens = [
    HomeScreen(),
    SearchScreen(),
    TagsScreen(),
    LibraryScreen(),
    AccountScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runSilentUpdateCheck();
    });
  }

  Future<void> _runSilentUpdateCheck() async {
    if (!mounted) return;
    await ref.read(appUpdateProvider.notifier).checkForUpdate(manual: false);
    if (!mounted || _updateDialogShown) return;
    final status = ref.read(appUpdateProvider).status;
    if (status == AppUpdateStatus.available) {
      _updateDialogShown = true;
      await UpdateDialog.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: List.generate(
          _screens.length,
          (i) => _mountedTabs.contains(i)
              ? _screens[i]
              : const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() {
            _index = i;
            _mountedTabs.add(i);
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.sell_outlined),
            selectedIcon: Icon(Icons.sell),
            label: 'Tags',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}
