import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as caminho_util;
import 'package:path_provider/path_provider.dart';

import '../dados/reserva_repositorio.dart';
import '../modelos/reserva.dart';

/// Resultado da leitura e validação de um arquivo de backup em formato JSON.
class ResultadoValidacaoBackup {
  /// Reservas extraídas do arquivo quando a validação passa.
  final List<Reserva> reservas;

  /// Data/hora em que o backup foi gerado, quando disponível no arquivo.
  final String? geradoEm;

  /// Mensagem explicando o motivo da falha, ou `null` quando o arquivo é válido.
  final String? mensagemErro;

  const ResultadoValidacaoBackup({
    required this.reservas,
    this.geradoEm,
    this.mensagemErro,
  });

  /// Indica se o arquivo de backup está íntegro e pronto para restauração.
  bool get valido => mensagemErro == null;
}

/// Serviço responsável por exportar e restaurar backups em arquivo JSON,
/// compatível com Android 15 sem exigir permissões manuais de armazenamento.
class ServicoBackup {
  static const int _versaoFormato = 1;
  static const MethodChannel _canalCompartilhamento =
      MethodChannel('br.uab.reserva/compartilhar');
  static final RegExp _formatoDataIso = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  final ContratoReservaRepositorio _repositorio;

  ServicoBackup(this._repositorio);

  /// Gera o texto JSON formatado contendo todas as reservas informadas.
  String gerarConteudoJson(List<Reserva> reservas, {DateTime? agora}) {
    final referencia = agora ?? DateTime.now();
    final geradoEm = _formatarDataHoraIso(referencia);

    final listaJson = reservas.map((reserva) {
      final mapa = reserva.paraMapa()..remove('id');
      return mapa;
    }).toList();

    final estrutura = <String, Object?>{
      'aplicativo': 'Reserva UAB',
      'versao': _versaoFormato,
      'gerado_em': geradoEm,
      'total_reservas': listaJson.length,
      'reservas': listaJson,
    };

    return const JsonEncoder.withIndent('  ').convert(estrutura);
  }

  /// Valida a estrutura de um texto JSON e converte os registros para [Reserva].
  ResultadoValidacaoBackup validarEConverterJson(String conteudoJson) {
    try {
      final decodificado = jsonDecode(conteudoJson);
      if (decodificado is! Map<String, dynamic>) {
        return const ResultadoValidacaoBackup(
          reservas: <Reserva>[],
          mensagemErro: 'O arquivo selecionado não possui um formato de backup válido.',
        );
      }

      final listaBruta = decodificado['reservas'];
      if (listaBruta is! List) {
        return const ResultadoValidacaoBackup(
          reservas: <Reserva>[],
          mensagemErro: 'O arquivo não contém a lista de reservas esperada.',
        );
      }

      final reservasConvertidas = <Reserva>[];
      final chavesVistas = <String>{};

      for (var i = 0; i < listaBruta.length; i++) {
        final item = listaBruta[i];
        if (item is! Map) {
          return ResultadoValidacaoBackup(
            reservas: const <Reserva>[],
            mensagemErro: 'Registro #${i + 1} do backup está corrompido.',
          );
        }

        final data = item['data'];
        final turno = item['turno'];
        final nome = item['nome'];

        if (data is! String || !_formatoDataIso.hasMatch(data)) {
          return ResultadoValidacaoBackup(
            reservas: const <Reserva>[],
            mensagemErro: 'Registro #${i + 1} possui uma data inválida.',
          );
        }

        if (turno is! int || turno < 0 || turno > 2) {
          return ResultadoValidacaoBackup(
            reservas: const <Reserva>[],
            mensagemErro: 'Registro #${i + 1} possui um turno inválido.',
          );
        }

        if (nome is! String || nome.trim().isEmpty) {
          return ResultadoValidacaoBackup(
            reservas: const <Reserva>[],
            mensagemErro: 'Registro #${i + 1} não possui nome do solicitante.',
          );
        }

        final chaveUnica = '$data|$turno';
        if (!chavesVistas.add(chaveUnica)) {
          return ResultadoValidacaoBackup(
            reservas: const <Reserva>[],
            mensagemErro:
                'O arquivo possui reservas duplicadas para a mesma data e turno ($data).',
          );
        }

        final recorrenteBruto = item['recorrente'];
        final recorrente = recorrenteBruto is bool
            ? recorrenteBruto
            : (recorrenteBruto is int ? recorrenteBruto == 1 : false);

        final finalidade = item['finalidade'] is String
            ? item['finalidade'] as String
            : '';
        final atendente = item['atendente'] is String
            ? item['atendente'] as String
            : '';
        final grupoId = item['grupo_id'] is String
            ? item['grupo_id'] as String
            : null;
        final criadoEm = item['criado_em'] is String &&
                (item['criado_em'] as String).isNotEmpty
            ? item['criado_em'] as String
            : _formatarDataHoraIso(DateTime.now());

        reservasConvertidas.add(
          Reserva(
            data: data,
            turno: turno,
            nome: nome.trim(),
            finalidade: finalidade.trim(),
            atendente: atendente.trim(),
            grupoId: grupoId,
            recorrente: recorrente,
            criadoEm: criadoEm,
          ),
        );
      }

      final geradoEm = decodificado['gerado_em'] is String
          ? decodificado['gerado_em'] as String
          : null;

      return ResultadoValidacaoBackup(
        reservas: reservasConvertidas,
        geradoEm: geradoEm,
      );
    } on FormatException {
      return const ResultadoValidacaoBackup(
        reservas: <Reserva>[],
        mensagemErro: 'O arquivo escolhido não é um JSON válido.',
      );
    } catch (_) {
      return const ResultadoValidacaoBackup(
        reservas: <Reserva>[],
        mensagemErro: 'Não foi possível ler o arquivo de backup selecionado.',
      );
    }
  }

  /// Exporta todas as reservas para um arquivo `.json` com data no nome
  /// e abre o menu nativo de compartilhamento do Android (WhatsApp, Drive, etc.).
  Future<int> exportarECompartilharBackup() async {
    final reservas = await _repositorio.listarTodas();
    final agora = DateTime.now();
    final conteudoJson = gerarConteudoJson(reservas, agora: agora);

    final pastaTemporaria = await getTemporaryDirectory();
    final nomeArquivo = 'reservas_uab_${_formatarCarimboArquivo(agora)}.json';
    final caminhoArquivo = caminho_util.join(pastaTemporaria.path, nomeArquivo);

    final arquivo = File(caminhoArquivo);
    await arquivo.writeAsString(conteudoJson, encoding: utf8);

    await _canalCompartilhamento.invokeMethod<void>(
      'compartilharArquivo',
      <String, Object>{
        'caminho': caminhoArquivo,
        'assunto': 'Backup Reserva UAB',
        'texto':
            'Backup das reservas do laboratório UAB (${reservas.length} registro(s)).',
      },
    );

    return reservas.length;
  }

  /// Abre o seletor de arquivos do Android para escolher um `.json` e valida
  /// o conteúdo antes de gravar. Retorna `null` se o usuário cancelar a escolha.
  Future<ResultadoValidacaoBackup?> selecionarEValidarArquivoBackup() async {
    final selecao = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json'],
    );

    if (selecao.isEmpty) {
      return null;
    }

    final arquivoEscolhido = selecao.first;
    final caminho = arquivoEscolhido.path;

    if (caminho == null || caminho.isEmpty) {
      return const ResultadoValidacaoBackup(
        reservas: <Reserva>[],
        mensagemErro: 'Não foi possível acessar o conteúdo do arquivo escolhido.',
      );
    }

    final conteudo = await File(caminho).readAsString(encoding: utf8);
    return validarEConverterJson(conteudo);
  }

  /// Substitui todas as reservas atuais do banco pelas reservas do backup.
  Future<void> restaurarReservas(List<Reserva> reservas) async {
    await _repositorio.substituirTodas(reservas);
  }

  String _formatarCarimboArquivo(DateTime dataHora) {
    final ano = dataHora.year.toString().padLeft(4, '0');
    final mes = dataHora.month.toString().padLeft(2, '0');
    final dia = dataHora.day.toString().padLeft(2, '0');
    final hora = dataHora.hour.toString().padLeft(2, '0');
    final minuto = dataHora.minute.toString().padLeft(2, '0');
    final segundo = dataHora.second.toString().padLeft(2, '0');
    return '$ano$mes${dia}_$hora$minuto$segundo';
  }

  String _formatarDataHoraIso(DateTime dataHora) {
    final ano = dataHora.year.toString().padLeft(4, '0');
    final mes = dataHora.month.toString().padLeft(2, '0');
    final dia = dataHora.day.toString().padLeft(2, '0');
    final hora = dataHora.hour.toString().padLeft(2, '0');
    final minuto = dataHora.minute.toString().padLeft(2, '0');
    final segundo = dataHora.second.toString().padLeft(2, '0');
    return '$ano-$mes-${dia}T$hora:$minuto:$segundo';
  }
}
