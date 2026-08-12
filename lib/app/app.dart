import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/app/theme.dart';
import 'package:mobile_assignment/core/network/dio_client.dart';
import 'package:mobile_assignment/features/coin_list/data/data_sources/coin_remote_data_source.dart';
import 'package:mobile_assignment/features/coin_list/data/repositories/coin_repository_impl.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_bloc.dart';
import 'package:mobile_assignment/features/coin_list/presentation/view/coin_list_page.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// Root widget and composition root of the application.
///
/// The whole dependency graph is built here, by hand, and handed down through
/// `RepositoryProvider`/`BlocProvider`: no service locator, so every dependency
/// a widget or Bloc has is visible in its constructor.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<CoinRepository>(
      create: (_) => CoinRepositoryImpl(
        remoteDataSource: CoinRemoteDataSourceImpl(dio: buildDioClient()),
      ),
      child: MaterialApp(
        // Off so the corner ribbon does not sit across the README screenshots.
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: buildAppTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider(
          create: (context) =>
              CoinListBloc(repository: context.read<CoinRepository>())
                ..add(const CoinListStarted()),
          child: const CoinListPage(),
        ),
      ),
    );
  }
}
