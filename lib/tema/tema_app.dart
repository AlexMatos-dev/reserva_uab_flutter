import 'package:material_ui/material_ui.dart';

/// Paleta de cores oficial do Reserva UAB, reaproveitada do Tema.xaml
/// e dos cartões de turno do projeto desktop.
class CoresApp {
  CoresApp._();

  // Cores institucionais principais
  static const Color primaria = Color(0xFF1565C0);
  static const Color primariaEscura = Color(0xFF0D47A1);
  static const Color primariaClara = Color(0xFFE3F2FD);
  static const Color subtituloCabecalho = Color(0xFFBBDEFB);

  // Fundos, bordas e textos
  static const Color fundoTela = Color(0xFFF5F7FA);
  static const Color textoPrincipal = Color(0xFF263238);
  static const Color textoSuave = Color(0xFF607D8B);
  static const Color textoCartaoTitulo = Color(0xFF37474F);
  static const Color textoCartaoDetalhe = Color(0xFF455A64);
  static const Color textoDica = Color(0xFF78909C);
  static const Color borda = Color(0xFFCFD8DC);

  // Cores de estado dos turnos
  static const Color livreFundo = Color(0xFFE8F5E9);
  static const Color livreBorda = Color(0xFF43A047);

  static const Color reservadoFundo = Color(0xFFFDECEA);
  static const Color reservadoBorda = Color(0xFFE53935);

  static const Color encerradoFundo = Color(0xFFF0F0F0);
  static const Color encerradoBorda = Color(0xFF9E9E9E);
}

/// Configuração do tema visual Material Design 3 adaptado para telas de celular.
class TemaApp {
  TemaApp._();

  static ThemeData construirTema() {
    final esquemaCores = ColorScheme.fromSeed(
      seedColor: CoresApp.primaria,
      primary: CoresApp.primaria,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquemaCores,
      scaffoldBackgroundColor: CoresApp.fundoTela,
      appBarTheme: const AppBarTheme(
        backgroundColor: CoresApp.primaria,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: CoresApp.borda),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: const TextStyle(color: CoresApp.textoSuave),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: CoresApp.borda),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: CoresApp.borda),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: CoresApp.primaria, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CoresApp.primaria,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CoresApp.primaria,
          backgroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: CoresApp.borda),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CoresApp.primaria,
        foregroundColor: Colors.white,
      ),
    );
  }
}
