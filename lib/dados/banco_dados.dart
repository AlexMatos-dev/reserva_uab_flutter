import 'package:path/path.dart' as caminho_util;
import 'package:sqflite/sqflite.dart';

/// Responsável por abrir, criar e gerenciar a conexão com o banco SQLite local.
class BancoDados {
  static const String nomeArquivoBanco = 'reservas.db';
  static const String nomeTabelaReservas = 'reservas';
  static const int versaoBanco = 1;

  static final BancoDados instancia = BancoDados._interno();

  Database? _banco;

  BancoDados._interno();

  /// Retorna o caminho completo do arquivo `reservas.db` no aparelho.
  Future<String> obterCaminhoBanco() async {
    final pastaBancos = await getDatabasesPath();
    return caminho_util.join(pastaBancos, nomeArquivoBanco);
  }

  /// Retorna a conexão aberta com o banco, criando as tabelas na primeira vez.
  Future<Database> obterBanco() async {
    if (_banco != null && _banco!.isOpen) {
      return _banco!;
    }

    final caminho = await obterCaminhoBanco();
    _banco = await openDatabase(
      caminho,
      version: versaoBanco,
      onCreate: _criarEstrutura,
    );

    return _banco!;
  }

  /// Cria a tabela `reservas` e o índice único para evitar dois agendamentos
  /// no mesmo dia e turno.
  Future<void> _criarEstrutura(Database banco, int versao) async {
    await banco.execute('''
      CREATE TABLE IF NOT EXISTS $nomeTabelaReservas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data TEXT NOT NULL,
        turno INTEGER NOT NULL,
        nome TEXT NOT NULL,
        finalidade TEXT,
        atendente TEXT,
        grupo_id TEXT,
        recorrente INTEGER NOT NULL DEFAULT 0,
        criado_em TEXT NOT NULL,
        UNIQUE(data, turno)
      )
    ''');

    await banco.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_reservas_data_turno
      ON $nomeTabelaReservas(data, turno)
    ''');
  }

  /// Fecha a conexão atual com o banco de dados, se estiver aberta.
  Future<void> fechar() async {
    if (_banco != null && _banco!.isOpen) {
      await _banco!.close();
      _banco = null;
    }
  }
}
