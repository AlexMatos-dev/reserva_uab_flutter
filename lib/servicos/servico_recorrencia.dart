import 'dart:math';

/// Opções fixas de quantidade de semanas para reservas recorrentes.
const List<int> opcoesSemanasRecorrencia = <int>[2, 4, 6, 8, 10, 12, 16, 20];

/// Quantidade padrão de semanas selecionada ao ativar a recorrência.
const int semanasPadraoRecorrencia = 8;

/// Serviço responsável pelas regras de recorrência semanal, limite de semestre,
/// validação de formulário e verificação de encerramento de turnos.
class ServicoRecorrencia {
  final Random _aleatorio = Random();

  /// Calcula a data limite do semestre letivo correspondente à [data] informada:
  /// - Até 30/06: encerra em 30/06 do mesmo ano.
  /// - De 01/07 até 15/12: encerra em 15/12 do mesmo ano.
  /// - Após 15/12: encerra em 30/06 do ano seguinte.
  DateTime fimSemestre(DateTime data) {
    final ano = data.year;
    final dataSemHora = DateTime(ano, data.month, data.day);
    final junho = DateTime(ano, 6, 30);
    final dezembro = DateTime(ano, 12, 15);

    if (!dataSemHora.isAfter(junho)) {
      return junho;
    }
    if (!dataSemHora.isAfter(dezembro)) {
      return dezembro;
    }
    return DateTime(ano + 1, 6, 30);
  }

  /// Gera as datas semanais a partir de [inicio], respeitando [totalSemanas]
  /// e parando automaticamente no fim do semestre.
  List<DateTime> calcularDatas(DateTime inicio, int totalSemanas) {
    final fim = fimSemestre(inicio);
    final datas = <DateTime>[];
    var cursor = DateTime(inicio.year, inicio.month, inicio.day);

    while (datas.length < totalSemanas && !cursor.isAfter(fim)) {
      datas.add(cursor);
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 7);
    }

    return datas;
  }

  /// Verifica se um turno já encerrou para a [dataSelecionada]:
  /// - Datas passadas: todos os turnos encerrados.
  /// - Datas futuras: nenhum turno encerrado.
  /// - Hoje: Matutino encerra às 12h, Vespertino às 18h e Noturno às 22h.
  bool turnoEncerrado(
    DateTime dataSelecionada,
    int turno, {
    DateTime? agora,
  }) {
    final referencia = agora ?? DateTime.now();
    final hoje = DateTime(referencia.year, referencia.month, referencia.day);
    final dataAlvo = DateTime(
      dataSelecionada.year,
      dataSelecionada.month,
      dataSelecionada.day,
    );

    if (dataAlvo.isBefore(hoje)) return true;
    if (dataAlvo.isAfter(hoje)) return false;

    final hora = referencia.hour;
    switch (turno) {
      case 0:
        return hora >= 12;
      case 1:
        return hora >= 18;
      default:
        return hora >= 22;
    }
  }

  /// Valida os dados antes de gravar uma nova reserva.
  /// Retorna uma mensagem de aviso caso haja erro, ou `null` se estiver tudo certo.
  String? validarNovaReserva({
    required String nome,
    required bool recorrente,
    required List<DateTime> datas,
  }) {
    if (nome.trim().isEmpty) {
      return 'Informe o nome do solicitante.';
    }
    if (recorrente && datas.isEmpty) {
      return 'Não há datas válidas para reservar.';
    }
    return null;
  }

  /// Gera um identificador único para agrupar reservas recorrentes do mesmo lote.
  String gerarGrupoId() {
    final tempo = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
    final sufixo = _aleatorio.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return 'grupo_${tempo}_$sufixo';
  }

  /// Formata uma data no padrão aceito pelo banco SQLite (`AAAA-MM-DD`).
  String formatarDataIso(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }

  /// Formata data e hora no padrão ISO sem milissegundos (`AAAA-MM-DDTHH:MM:SS`).
  String formatarDataHoraCriacao(DateTime dataHora) {
    final data = formatarDataIso(dataHora);
    final hora = dataHora.hour.toString().padLeft(2, '0');
    final minuto = dataHora.minute.toString().padLeft(2, '0');
    final segundo = dataHora.second.toString().padLeft(2, '0');
    return '${data}T$hora:$minuto:$segundo';
  }

  /// Formata uma data no padrão brasileiro completo (`DD/MM/AAAA`).
  String formatarDataBr(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString().padLeft(4, '0');
    return '$dia/$mes/$ano';
  }

  /// Formata uma data no padrão curto (`DD/MM`).
  String formatarDiaMes(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes';
  }

  /// Converte uma data no formato `AAAA-MM-DD` para `DD/MM` (usado em avisos de conflito).
  String formatarDataIsoParaDiaMes(String dataIso) {
    final partes = dataIso.split('-');
    if (partes.length != 3) return dataIso;
    return '${partes[2]}/${partes[1]}';
  }

  /// Formata a data por extenso em Português do Brasil
  /// (ex.: `segunda-feira, 15 de agosto de 2026`).
  String formatarDataPorExtenso(DateTime data) {
    const diasSemana = <String>[
      'segunda-feira',
      'terça-feira',
      'quarta-feira',
      'quinta-feira',
      'sexta-feira',
      'sábado',
      'domingo',
    ];
    const meses = <String>[
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];

    final nomeDia = diasSemana[data.weekday - 1];
    final dia = data.day.toString().padLeft(2, '0');
    final nomeMes = meses[data.month - 1];
    return '$nomeDia, $dia de $nomeMes de ${data.year}';
  }
}
