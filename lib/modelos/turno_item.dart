import 'reserva.dart';

/// Possíveis situações de um turno na tela principal.
enum EstadoTurno {
  livre,
  reservado,
  encerrado,
}

/// Nomes fixos dos três turnos diários, na ordem dos códigos 0, 1 e 2.
const List<String> nomesTurnos = <String>[
  'Matutino',
  'Vespertino',
  'Noturno',
];

/// Lista fixa de atendentes disponíveis no cadastro de reservas.
const List<String> listaAtendentes = <String>[
  'Nelma Maria',
  'José Augusto',
  'Alex Sandro',
];

/// Representa um cartão de turno exibido para uma data específica.
class TurnoItem {
  /// Código do turno: 0 = Matutino, 1 = Vespertino, 2 = Noturno.
  final int numero;

  /// Nome legível do turno (ex.: Matutino).
  final String nomeTurno;

  /// Reserva associada a este turno, quando estiver ocupado.
  final Reserva? reserva;

  /// Indica se o horário deste turno já passou.
  final bool encerrado;

  const TurnoItem({
    required this.numero,
    required this.nomeTurno,
    this.reserva,
    required this.encerrado,
  });

  /// Estado atual do turno para controle visual e de interação.
  EstadoTurno get estado {
    if (reserva != null) return EstadoTurno.reservado;
    if (encerrado) return EstadoTurno.encerrado;
    return EstadoTurno.livre;
  }

  /// Texto curto exibido na etiqueta do cartão.
  String get textoEstado {
    switch (estado) {
      case EstadoTurno.reservado:
        return 'Reservado';
      case EstadoTurno.encerrado:
        return 'Encerrado';
      case EstadoTurno.livre:
        return 'Livre';
    }
  }

  /// Texto descritivo exibido no corpo do cartão de turno.
  String get detalhe {
    final reservaAtual = reserva;
    if (reservaAtual != null) {
      final linhas = <String>[reservaAtual.nome];
      if (reservaAtual.finalidade.trim().isNotEmpty) {
        linhas.add(reservaAtual.finalidade.trim());
      }
      if (reservaAtual.atendente.trim().isNotEmpty) {
        linhas.add('Atendente: ${reservaAtual.atendente.trim()}');
      }
      if (reservaAtual.recorrente) {
        linhas.add('(Reserva recorrente)');
      }
      return linhas.join('\n');
    }

    return encerrado ? 'Turno já encerrado.' : 'Disponível para reserva.';
  }

  /// Indica se o cartão deve mostrar a dica de toque para reservar.
  bool get exibirDica => reserva == null && !encerrado;
}
