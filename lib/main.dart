import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:workmanager/workmanager.dart';
import 'firebase_options.dart';

import 'package:provider/provider.dart';
import 'data/packs/pack_registry.dart';
import 'state/template_pack_seeder.dart';
import 'data/repositories/car_repository.dart';
import 'data/repositories/service_repository.dart';
import 'data/repositories/pack_repository.dart';
import 'data/repositories/feedback_repository.dart';
import 'data/repositories/document_repository.dart';
import 'state/car_provider.dart';
import 'state/service_provider.dart';
import 'auth/auth_gate.dart';
import 'notifications/notification_service.dart';
import 'background/parts_reminder_worker.dart';

final GlobalKey<NavigatorState> appNavKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  Workmanager().initialize(callbackDispatcher, isInDebugMode: false);

  const seeder = TemplatePackSeeder();
  for (final p in PackRegistry.packs) {
    await seeder.seedFromAssetIfNeeded(p.assetPath);
  }

  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => CarRepository()),
        Provider(create: (_) => ServiceRepository()),
        Provider(create: (_) => PackRepository()),
        Provider(create: (_) => FeedbackRepository()),
        Provider(create: (_) => DocumentRepository()),
        ChangeNotifierProvider(create: (ctx) => CarProvider(ctx.read<CarRepository>())),
        ChangeNotifierProvider(create: (ctx) => ServiceProvider(ctx.read<ServiceRepository>())),
      ],
      child: MaterialApp(
        navigatorKey: appNavKey,
        debugShowCheckedModeBanner: false,
        title: 'Car Service Tracker',
        theme: ThemeData(useMaterial3: true),
        home: const AuthGate(),
      ),
    );
  }
}
