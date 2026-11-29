import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:month_year_picker/month_year_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'core/bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/route.dart';
import 'features/repository/auth_repository.dart';

import 'features/repository/database_repository.dart';
import 'features/repository/settings_repository.dart';
import 'features/ui/app_bloc/app_bloc.dart';
import 'features/ui/language_currency/lang_export.dart';
import 'features/ui/language_currency/lang_currency_bloc.dart';
import 'features/ui/main/home/bloc/home_bloc.dart';
import 'features/ui/main/profile/bloc/profile_bloc.dart';
import 'features/ui/main/statistics/bloc/statistics_bloc.dart';
import 'features/ui/main/transaction/bloc/transaction_bloc.dart';
import 'injection.dart';

// adb shell "pm uninstall com.mayudev.cling"
// adb shell "rm -rf /data/app/com.mayudev.cling-*"

Future<void> main() async {
  Bloc.observer = MyGlobalObserver();
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.current();
  config.validateNativeApplicationId(
    (await PackageInfo.fromPlatform()).packageName,
  );
  await initSl(config);

  final collectCrashlytics = config.isProduction && !kDebugMode;
  await getIt<FirebaseCrashlytics>()
      .setCrashlyticsCollectionEnabled(collectCrashlytics);
  if (collectCrashlytics) {
    final Function? originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails errorDetails) async {
      await getIt<FirebaseCrashlytics>().recordFlutterError(errorDetails);
      originalOnError!(errorDetails);
    };
  }

  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  static var navKeyGlobal = GlobalKey<NavigatorState>();

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AppBloc(
            authRepo: getIt<AuthRepository>(),
            dbRepo: getIt<DatabaseRepository>(),
          ),
        ),
        BlocProvider(
          create: (_) => LangCurrencyBloc(
            settingsRepo: getIt<SettingsRepository>(),
          )
            ..add(GetLanguage())
            ..add(GetCurrency()),
        ),
        BlocProvider(
          create: (_) => ProfileBloc(
            authRepo: getIt<AuthRepository>(),
            dbRepo: getIt<DatabaseRepository>(),
            settingsRepo: getIt<SettingsRepository>(),
          )
            ..add(GetProfile())
            ..add(GetVerifiedStatus()),
        ),
        BlocProvider(
          create: (_) => TransactionBloc(dbRepo: getIt<DatabaseRepository>())
            ..add(GetData()),
        ),
        BlocProvider(
          create: (_) => HomeBloc(dbRepo: getIt<DatabaseRepository>())
            ..add(GetIncomeExpenseAmountTotalCurrMonth())
            ..add(GetGoalsHomeWithCount())
            ..add(GetTodayExpenses())
            ..add(GetNotificationCount()),
        ),
        BlocProvider(
          create: (_) => StatisticsBloc(dbRepo: getIt<DatabaseRepository>())
            ..add(GetIncomeExpenseTotalAllMonth())
            ..add(GetMost())
            ..add(GetYearlyIncome())
            ..add(GetIncomeBreakdown())
            ..add(GetExpenseBreakdownAndPieData()),
        ),
      ],
      child: initApp(),
    );
  }

  Widget initApp() {
    return GestureDetector(
      onTap: () {
        final FocusScopeNode currentFocus = FocusScope.of(context);

        if (!currentFocus.hasPrimaryFocus) {
          currentFocus.unfocus();
        }
      },
      child: BlocBuilder<LangCurrencyBloc, LangCurrencyState>(
        buildWhen: (prev, curr) {
          return prev.selectedLanguage != curr.selectedLanguage;
        },
        builder: (context, state) {
          return MaterialApp(
            builder: FToastBuilder(),
            navigatorKey: MainApp.navKeyGlobal,
            scrollBehavior: const MaterialScrollBehavior().copyWith(
              physics: const BouncingScrollPhysics(),
            ),
            theme: ThemeData(
              primaryColor: Colors.white,
              colorScheme: const ColorScheme.dark(
                surface: Colors.black,
              ),
              canvasColor: Colors.black,
              scaffoldBackgroundColor: Colors.black,
            ),
            locale: state.selectedLanguage.value,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              ...AppLocalizations.localizationsDelegates,
              GlobalMaterialLocalizations.delegate,
              MonthYearPickerLocalizations.delegate,
            ],
            onGenerateRoute: RouteGen.generateRoute,
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
