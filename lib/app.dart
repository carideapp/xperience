import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'core/routing/app_router.dart';
import 'core/theme/theme.dart';

class XperienceFxApp extends StatefulWidget {
  const XperienceFxApp({
    super.key,
    this.dependencies,
  });

  final AppDependencies? dependencies;

  @override
  State<XperienceFxApp> createState() => _XperienceFxAppState();
}

class _XperienceFxAppState extends State<XperienceFxApp> {
  late final AppDependencies _deps;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _deps = widget.dependencies ?? AppDependencies();
    _router = createAppRouter(_deps.authRepository);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: _deps.providers,
      child: MaterialApp.router(
        title: 'XperienceFx',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}
