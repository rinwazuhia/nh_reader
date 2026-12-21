import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/main_shell.dart';
import 'providers/core_providers.dart';

class NhReaderApp extends ConsumerWidget {
  const NhReaderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    ref.watch(appConfigProvider);

    return MaterialApp(
      title: 'NH Reader',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(settings.themeOption),
      home: const MainShell(),
    );
  }
}
