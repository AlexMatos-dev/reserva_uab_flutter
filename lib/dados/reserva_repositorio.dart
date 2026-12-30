import 'package:sqflite/sqflite.dart';

import '../modelos/reserva.dart';
import 'banco_dados.dart';

/// Resultado da tentativa de gravar uma ou mais reservas no banco de dados.
class ResultadoInsercaoLote {
  /// Quantidade de reservas gravadas com sucesso.
  final int inseridos;

  /// Lista de datas (no formato AAAA-MM-DD) que já estavam ocupadas.
  final List<String> falhas;

  const ResultadoInsercaoLote({
    required this.inseridos,
    required this.falhas,
  });

  /// Indica se houve pelo menos um conflito de horário no lote.
  bool get possuiConflitos => falhas.isNotEmpty;
}

/// Contrato abstrato de acesso aos dados de reservas.
///
/// Manter as telas dependendo deste contrato permite trocar o SQLite local
/// por Firebase, Supabase ou outra nuvem no futuro sem alterar a interface.
abstract class ContratoReservaRepositorio {
  /// Garante que a estrutura de armazenamento esteja pronta para uso.
  Future<void> garantirBanco();

  /// Retorna todas as reservas de uma data específica (AAAA-MM-DD),
  /// ordenadas por turno (Matutino, Vespertino, Noturno).
  Future<List<Reserva>> listarPorData(String data);

  /// Retorna todas as reservas cadastradas, ordenadas por data e turno.
  Future<List<Reserva>> listarTodas();

  /// Verifica se já existe uma reserva ocupando a data e o turno informados.
  Future<bool> existeConflito(String data, int turno);

  /// Grava uma lista de reservas em uma única transação, ignorando apenas
  /// as datas que apresentarem conflito de turno já ocupado.
  Future<ResultadoInsercaoLote> inserirLote(List<Reserva> reservas);

  /// Cancela (apaga) uma reserva pelo seu identificador único.
  Future<bool> apagar(int id);

  /// Substitui todas as reservas armazenadas pela lista informada
  /// (usado na restauração de backup).
  Future<void> substituirTodas(List<Reserva> reservas);
}

/// Implementação local do repositório de reservas usando SQLite.
class ReservaRepositorio implements ContratoReservaRepositorio {
  final BancoDados _bancoDados;

  ReservaRepositorio({BancoDados? bancoDados})
      : _bancoDados = bancoDados ?? BancoDados.instancia;

  @override
  Future<void> garantirBanco() async {
    await _bancoDados.obterBanco();
  }

  @override
  Future<List<Reserva>> listarPorData(String data) async {
    final banco = await _bancoDados.obterBanco();
    final linhas = await banco.query(
      BancoDados.nomeTabelaReservas,
      where: 'data = ?',
      whereArgs: <Object?>[data],
      orderBy: 'turno ASC',
    );

    return linhas.map(Reserva.deMapa).toList();
  }

  @override
  Future<List<Reserva>> listarTodas() async {
    final banco = await _bancoDados.obterBanco();
    final linhas = await banco.query(
      BancoDados.nomeTabelaReservas,
      orderBy: 'data ASC, turno ASC',
    );

    return linhas.map(Reserva.deMapa).toList();
  }

  @override
  Future<bool> existeConflito(String data, int turno) async {
    final banco = await _bancoDados.obterBanco();
    final linhas = await banco.query(
      BancoDados.nomeTabelaReservas,
      columns: <String>['id'],
      where: 'data = ? AND turno = ?',
      whereArgs: <Object?>[data, turno],
      limit: 1,
    );

    return linhas.isNotEmpty;
  }

  @override
  Future<ResultadoInsercaoLote> inserirLote(List<Reserva> reservas) async {
    var inseridos = 0;
    final falhas = <String>[];
    final banco = await _bancoDados.obterBanco();

    await banco.transaction((transacao) async {
      for (final reserva in reservas) {
        try {
          await transacao.insert(
            BancoDados.nomeTabelaReservas,
            reserva.paraMapa(),
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          inseridos++;
        } on DatabaseException catch (erro) {
          if (erro.isUniqueConstraintError()) {
            falhas.add(reserva.data);
          } else {
            rethrow;
          }
        }
      }
    });

    return ResultadoInsercaoLote(
      inseridos: inseridos,
      falhas: falhas,
    );
  }

  @override
  Future<bool> apagar(int id) async {
    try {
      final banco = await _bancoDados.obterBanco();
      final removidos = await banco.delete(
        BancoDados.nomeTabelaReservas,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      return removidos > 0;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> substituirTodas(List<Reserva> reservas) async {
    final banco = await _bancoDados.obterBanco();

    await banco.transaction((transacao) async {
      await transacao.delete(BancoDados.nomeTabelaReservas);
      for (final reserva in reservas) {
        final dados = reserva.paraMapa()..remove('id');
        await transacao.insert(
          BancoDados.nomeTabelaReservas,
          dados,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }
}
