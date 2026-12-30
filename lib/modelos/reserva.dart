/// Modelo que representa uma reserva de laboratório na tabela `reservas`.
class Reserva {
  /// Identificador único gerado automaticamente pelo banco de dados.
  final int? id;

  /// Data da reserva no formato AAAA-MM-DD (ex.: 2026-08-15).
  final String data;

  /// Número do turno: 0 = Matutino, 1 = Vespertino, 2 = Noturno.
  final int turno;

  /// Nome da pessoa que solicitou a reserva (obrigatório).
  final String nome;

  /// Motivo ou atividade prevista para a reserva (opcional).
  final String finalidade;

  /// Nome do atendente responsável pelo registro.
  final String atendente;

  /// Identificador compartilhado entre reservas criadas na mesma recorrência.
  final String? grupoId;

  /// Indica se a reserva faz parte de uma repetição semanal.
  final bool recorrente;

  /// Data e hora de criação no formato ISO (ex.: 2026-08-10T14:30:00).
  final String criadoEm;

  const Reserva({
    this.id,
    required this.data,
    required this.turno,
    required this.nome,
    this.finalidade = '',
    this.atendente = '',
    this.grupoId,
    this.recorrente = false,
    required this.criadoEm,
  });

  /// Converte a reserva para o formato de mapa aceito pelo SQLite.
  Map<String, Object?> paraMapa() {
    final mapa = <String, Object?>{
      'data': data,
      'turno': turno,
      'nome': nome,
      'finalidade': finalidade,
      'atendente': atendente,
      'grupo_id': grupoId,
      'recorrente': recorrente ? 1 : 0,
      'criado_em': criadoEm,
    };

    if (id != null) {
      mapa['id'] = id;
    }

    return mapa;
  }

  /// Cria uma instância de [Reserva] a partir de uma linha retornada pelo SQLite.
  factory Reserva.deMapa(Map<String, Object?> mapa) {
    return Reserva(
      id: mapa['id'] as int?,
      data: (mapa['data'] as String?) ?? '',
      turno: (mapa['turno'] as int?) ?? 0,
      nome: (mapa['nome'] as String?) ?? '',
      finalidade: (mapa['finalidade'] as String?) ?? '',
      atendente: (mapa['atendente'] as String?) ?? '',
      grupoId: mapa['grupo_id'] as String?,
      recorrente: ((mapa['recorrente'] as int?) ?? 0) == 1,
      criadoEm: (mapa['criado_em'] as String?) ?? '',
    );
  }

  /// Retorna uma cópia da reserva alterando apenas os campos informados.
  Reserva copiarCom({
    int? id,
    String? data,
    int? turno,
    String? nome,
    String? finalidade,
    String? atendente,
    String? grupoId,
    bool? recorrente,
    String? criadoEm,
  }) {
    return Reserva(
      id: id ?? this.id,
      data: data ?? this.data,
      turno: turno ?? this.turno,
      nome: nome ?? this.nome,
      finalidade: finalidade ?? this.finalidade,
      atendente: atendente ?? this.atendente,
      grupoId: grupoId ?? this.grupoId,
      recorrente: recorrente ?? this.recorrente,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
