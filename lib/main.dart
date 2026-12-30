import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'telas/tela_principal.dart';
import 'tema/tema_app.dart';

void main() {
  runApp(const ReservaUabApp());
}

/// Aplicativo principal Reserva UAB.
class ReservaUabApp extends StatelessWidget {
  const ReservaUabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reserva UAB',
      debugShowCheckedModeBanner: false,
      theme: TemaApp.construirTema(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const <Locale>[
        Locale('pt', 'BR'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const TelaPrincipal(),
    );
  }
}
