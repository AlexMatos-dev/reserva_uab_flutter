import 'package:flutter_test/flutter_test.dart';

import 'package:reserva_uab_flutter/dados/reserva_repositorio.dart';
import 'package:reserva_uab_flutter/modelos/reserva.dart';
import 'package:reserva_uab_flutter/servicos/servico_backup.dart';
import 'package:reserva_uab_flutter/servicos/servico_recorrencia.dart';

/// Repositório em memória usado apenas nos testes unitários.
class _RepositorioMemoria implements ContratoReservaRepositorio {
  final List<Reserva> _itens = <Reserva>[];

  @override
  Future<void> garantirBanco() async {}

  @override
  Future<List<Reserva>> listarPorData(String data) async =>
      _itens.where((r) => r.data == data).toList();

  @override
  Future<List<Reserva>> listarTodas() async => List<Reserva>.from(_itens);

  @override
  Future<bool> existeConflito(String data, int turno) async =>
      _itens.any((r) => r.data == data && r.turno == turno);

  @override
  Future<ResultadoInsercaoLote> inserirLote(List<Reserva> reservas) async {
    _itens.addAll(reservas);
    return ResultadoInsercaoLote(inseridos: reservas.length, falhas: const <String>[]);
  }

  @override
  Future<bool> apagar(int id) async => true;

  @override
  Future<void> substituirTodas(List<Reserva> reservas) async {
    _itens
      ..clear()
      ..addAll(reservas);
  }
}

void main() {
  group('ServicoRecorrencia', () {
    final servico = ServicoRecorrencia();

    test('calcula fim do primeiro semestre em 30/06', () {
      final fim = servico.fimSemestre(DateTime(2026, 3, 10));
      expect(fim, DateTime(2026, 6, 30));
    });

    test('calcula fim do segundo semestre em 15/12', () {
      final fim = servico.fimSemestre(DateTime(2026, 8, 10));
      expect(fim, DateTime(2026, 12, 15));
    });

    test('corta recorrencia ao atingir o fim do semestre', () {
      final datas = servico.calcularDatas(DateTime(2026, 6, 20), 4);
      expect(datas, <DateTime>[DateTime(2026, 6, 20), DateTime(2026, 6, 27)]);
    });

    test('valida nome obrigatorio do solicitante', () {
      final erro = servico.validarNovaReserva(
        nome: '   ',
        recorrente: false,
        datas: <DateTime>[DateTime(2026, 8, 10)],
      );
      expect(erro, isNotNull);
    });
  });

  group('ServicoBackup', () {
    final servicoBackup = ServicoBackup(_RepositorioMemoria());

    test('gera e valida JSON de backup corretamente', () {
      const lista = <Reserva>[
        Reserva(
          id: 1,
          data: '2026-08-15',
          turno: 0,
          nome: 'Maria Silva',
          finalidade: 'Aula prática',
          atendente: 'Nelma Maria',
          recorrente: false,
          criadoEm: '2026-08-10T09:00:00',
        ),
      ];

      final jsonGerado = servicoBackup.gerarConteudoJson(lista);
      final resultado = servicoBackup.validarEConverterJson(jsonGerado);

      expect(resultado.valido, isTrue);
      expect(resultado.reservas.length, 1);
      expect(resultado.reservas.first.nome, 'Maria Silva');
      expect(resultado.reservas.first.turno, 0);
    });

    test('rejeita JSON corrompido ou sem lista de reservas', () {
      final invalido1 = servicoBackup.validarEConverterJson('{nao e json');
      expect(invalido1.valido, isFalse);

      final invalido2 = servicoBackup.validarEConverterJson('{"outro": 123}');
      expect(invalido2.valido, isFalse);
    });
  });
}
