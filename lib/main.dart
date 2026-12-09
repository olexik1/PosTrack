import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mail_tracking_service/models/parcel_provider.dart';
import 'package:mail_tracking_service/router.dart';
import 'package:mail_tracking_service/services/storage_repository.dart';
import 'package:mail_tracking_service/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:mail_tracking_service/secrets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mail_tracking_service/models/auth_provider.dart';
import 'package:mail_tracking_service/services/auth_repository.dart';
import 'package:mail_tracking_service/services/firestore_parcel_repository.dart';
import 'models/parcel_repository.dart';
import 'package:mail_tracking_service/config/app_config.dart';

Future<void> main() async {
  await SentryFlutter.init((options) {
        options.dsn = sentryDsn;
        options.environment = AppConfig.appEnv;
        options.tracesSampleRate = AppConfig.sentryTracesSampleRate;
      },
      appRunner: () async {
        WidgetsFlutterBinding.ensureInitialized();
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );

        await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);

        if (AppConfig.enableAnalyticsDebug) {
          await FirebaseAnalytics.instance.logEvent(
            name: 'test_analytics',
            parameters: {
              'debug_mode': 1,
              'env': AppConfig.appEnv,
            },
          );
        }

        await FirebaseAuth.instance.authStateChanges().first;
        setupAnalyticsTracking();

        await Supabase.initialize(
          url: supabaseUrl,
          publishableKey: supabaseAnonKey,
          accessToken: () async {
            return await FirebaseAuth.instance.currentUser?.getIdToken();
          },
        );

        await initializeDateFormatting('uk', null);

        runApp(const MyApp());
      }
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
        providers: [
          Provider<StorageRepository>(create: (_) => SupabaseStorageRepository()),
          Provider<ParcelRepository>(create: (_) => FirestoreParcelRepository()),
          ChangeNotifierProvider(
            create: (ctx) => AppAuthProvider(
              AuthRepository(),
              ctx.read<StorageRepository>(),
            ),
          ),
          ChangeNotifierProxyProvider<AppAuthProvider, ParcelProvider>(
            create: (ctx) => ParcelProvider(
              ctx.read<ParcelRepository>(),
              ctx.read<StorageRepository>(),
            ),
            update: (_, auth, parcels) => parcels!..setUser(auth.user?.uid),
          ),
        ],
      child: MaterialApp.router(
        title: AppConfig.appName,
        theme: AppTheme.light,
        routerConfig: router,
        debugShowCheckedModeBanner: AppConfig.showDebugBanner,
      ),
    );
  }
}
