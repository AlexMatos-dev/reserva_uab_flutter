import 'package:material_ui/material_ui.dart';

import '../dados/reserva_repositorio.dart';
import '../modelos/reserva.dart';
import '../modelos/turno_item.dart';
import '../servicos/servico_backup.dart';
import '../servicos/servico_recorrencia.dart';
import '../tema/tema_app.dart';
import 'tela_nova_reserva.dart';

/// Tela principal do aplicativo Reserva UAB, adaptada para telas de celular.
class TelaPrincipal extends StatefulWidget {
  final ContratoReservaRepositorio? repositorio;
  final ServicoRecorrencia? servicoRecorrencia;

  const TelaPrincipal({
    super.key,
    this.repositorio,
    this.servicoRecorrencia,
  });

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  late final ContratoReservaRepositorio _repositorio;
  late final ServicoRecorrencia _servicoRecorrencia;
  late final ServicoBackup _servicoBackup;

  DateTime _dataAtual = _obterHoje();
  List<TurnoItem> _itensTurnos = const <TurnoItem>[];
  int _quantidadeReservasDia = 0;
  bool _carregando = true;
  bool _processandoBackup = false;

  static DateTime _obterHoje() {
    final agora = DateTime.now();
    return DateTime(agora.year, agora.month, agora.day);
  }

  @override
  void initState() {
    super.initState();
    _repositorio = widget.repositorio ?? ReservaRepositorio();
    _servicoRecorrencia = widget.servicoRecorrencia ?? ServicoRecorrencia();
    _servicoBackup = ServicoBackup(_repositorio);
    _inicializar();
  }

  Future<void> _inicializar() async {
    await _repositorio.garantirBanco();
    await _carregarTurnos();
  }

  Future<void> _carregarTurnos() async {
    final dataIso = _servicoRecorrencia.formatarDataIso(_dataAtual);
    final reservas = await _repositorio.listarPorData(dataIso);

    final itens = List<TurnoItem>.generate(nomesTurnos.length, (indice) {
      Reserva? reservaDoTurno;
      for (final r in reservas) {
        if (r.turno == indice) {
          reservaDoTurno = r;
          break;
        }
      }

      return TurnoItem(
        numero: indice,
        nomeTurno: nomesTurnos[indice],
        reserva: reservaDoTurno,
        encerrado: _servicoRecorrencia.turnoEncerrado(_dataAtual, indice),
      );
    });

    if (!mounted) return;
    setState(() {
      _itensTurnos = itens;
      _quantidadeReservasDia = reservas.length;
      _carregando = false;
    });
  }

  void _alterarDia(int deslocamento) {
    setState(() {
      _dataAtual = DateTime(
        _dataAtual.year,
        _dataAtual.month,
        _dataAtual.day + deslocamento,
      );
    });
    _carregarTurnos();
  }

  void _irParaHoje() {
    setState(() {
      _dataAtual = _obterHoje();
    });
    _carregarTurnos();
  }

  Future<void> _abrirCalendario() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dataAtual,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('pt', 'BR'),
      helpText: 'Selecione a data',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );

    if (escolhida != null && mounted) {
      setState(() {
        _dataAtual = DateTime(escolhida.year, escolhida.month, escolhida.day);
      });
      await _carregarTurnos();
    }
  }

  List<int> get _turnosLivres => _itensTurnos
      .where((item) => item.estado == EstadoTurno.livre)
      .map((item) => item.numero)
      .toList();

  Future<void> _abrirNovaReserva({int? numeroTurno}) async {
    final livres = _turnosLivres;
    if (livres.isEmpty) return;

    final turnoInicial = numeroTurno ?? livres.first;

    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TelaNovaReserva(
          dataInicial: _dataAtual,
          turnoInicial: turnoInicial,
          turnosDisponiveis: livres,
          repositorio: _repositorio,
          servicoRecorrencia: _servicoRecorrencia,
        ),
      ),
    );

    if (salvou == true) {
      await _carregarTurnos();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agenda atualizada.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmarCancelamento(TurnoItem item) async {
    final reserva = item.reserva;
    if (reserva == null || reserva.id == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Confirmar cancelamento'),
        content: Text(
          'Cancelar a reserva de ${reserva.nome} no turno ${item.nomeTurno}?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Não'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CoresApp.reservadoBorda,
            ),
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Sim, cancelar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _repositorio.apagar(reserva.id!);
      await _carregarTurnos();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reserva cancelada.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _aoTocarCartao(TurnoItem item) async {
    switch (item.estado) {
      case EstadoTurno.reservado:
        await _confirmarCancelamento(item);
      case EstadoTurno.livre:
        await _abrirNovaReserva(numeroTurno: item.numero);
      case EstadoTurno.encerrado:
        return;
    }
  }

  bool get _estaEmHoje => _dataAtual == _obterHoje();

  Future<void> _exibirAviso(String titulo, String mensagem) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  Future<void> _fazerBackup() async {
    if (_processandoBackup) return;
    setState(() => _processandoBackup = true);

    try {
      final total = await _servicoBackup.exportarECompartilharBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup pronto para envio ($total reserva(s)).'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      await _exibirAviso(
        'Erro ao gerar backup',
        'Não foi possível criar ou compartilhar o arquivo de backup.',
      );
    } finally {
      if (mounted) {
        setState(() => _processandoBackup = false);
      }
    }
  }

  Future<void> _restaurarBackup() async {
    if (_processandoBackup) return;
    setState(() => _processandoBackup = true);

    try {
      final validacao = await _servicoBackup.selecionarEValidarArquivoBackup();
      if (validacao == null || !mounted) return;

      if (!validacao.valido) {
        await _exibirAviso(
          'Arquivo inválido',
          validacao.mensagemErro ?? 'O arquivo selecionado não pôde ser validado.',
        );
        return;
      }

      final confirmar = await showDialog<bool>(
        context: context,
        builder: (contexto) => AlertDialog(
          title: const Text('Confirmar restauração'),
          content: Text(
            'Foram encontrada(s) ${validacao.reservas.length} reserva(s) no backup.\n\n'
            'Atenção: todos os dados atuais deste aparelho serão substituídos '
            'pelos dados do arquivo escolhido. Deseja continuar?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(contexto).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(contexto).pop(true),
              child: const Text('Restaurar'),
            ),
          ],
        ),
      );

      if (confirmar != true || !mounted) return;

      await _servicoBackup.restaurarReservas(validacao.reservas);
      await _carregarTurnos();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Backup restaurado com ${validacao.reservas.length} reserva(s).',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      await _exibirAviso(
        'Erro na restauração',
        'Ocorreu um problema ao restaurar o arquivo de backup.',
      );
    } finally {
      if (mounted) {
        setState(() => _processandoBackup = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final livres = _turnosLivres;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Text(
                'UAB',
                style: TextStyle(
                  color: CoresApp.primaria,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'Reserva de Laboratório',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Modo local · SQLite',
                    style: TextStyle(
                      fontSize: 12,
                      color: CoresApp.subtituloCabecalho,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          PopupMenuButton<String>(
            tooltip: 'Backup e restauração',
            enabled: !_processandoBackup,
            icon: const Icon(Icons.more_vert),
            onSelected: (opcao) {
              if (opcao == 'backup') {
                _fazerBackup();
              } else if (opcao == 'restaurar') {
                _restaurarBackup();
              }
            },
            itemBuilder: (_) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'backup',
                child: Row(
                  children: <Widget>[
                    Icon(Icons.backup_outlined, color: CoresApp.primaria),
                    SizedBox(width: 10),
                    Text('Fazer backup'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'restaurar',
                child: Row(
                  children: <Widget>[
                    Icon(Icons.restore, color: CoresApp.primaria),
                    SizedBox(width: 10),
                    Text('Restaurar backup'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Barra de navegação de data
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _BotaoNavegacaoData(
                        icone: Icons.chevron_left,
                        dica: 'Dia anterior',
                        aoTocar: () => _alterarDia(-1),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _abrirCalendario,
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: Text(
                            _servicoRecorrencia.formatarDataBr(_dataAtual),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _BotaoNavegacaoData(
                        icone: Icons.chevron_right,
                        dica: 'Próximo dia',
                        aoTocar: () => _alterarDia(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _servicoRecorrencia.formatarDataPorExtenso(_dataAtual),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: CoresApp.textoPrincipal,
                          ),
                        ),
                      ),
                      if (!_estaEmHoje)
                        TextButton(
                          onPressed: _irParaHoje,
                          child: const Text('Hoje'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_quantidadeReservasDia reserva(s) · '
                    '${_servicoRecorrencia.formatarDataBr(_dataAtual)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: CoresApp.textoSuave,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: CoresApp.borda),

            // Lista dos 3 turnos do dia
            Expanded(
              child: _carregando
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _carregarTurnos,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        itemCount: _itensTurnos.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, indice) {
                          final item = _itensTurnos[indice];
                          return _CartaoTurno(
                            item: item,
                            aoTocar: () => _aoTocarCartao(item),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: livres.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _abrirNovaReserva(),
              icon: const Icon(Icons.add),
              label: const Text('Nova reserva'),
            )
          : null,
    );
  }
}

/// Botão quadrado de navegação de dia com área confortável de toque.
class _BotaoNavegacaoData extends StatelessWidget {
  final IconData icone;
  final String dica;
  final VoidCallback aoTocar;

  const _BotaoNavegacaoData({
    required this.icone,
    required this.dica,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: OutlinedButton(
        onPressed: aoTocar,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
        ),
        child: Tooltip(
          message: dica,
          child: Icon(icone, size: 24),
        ),
      ),
    );
  }
}

/// Cartão visual de cada turno (Matutino, Vespertino ou Noturno).
class _CartaoTurno extends StatelessWidget {
  final TurnoItem item;
  final VoidCallback aoTocar;

  const _CartaoTurno({
    required this.item,
    required this.aoTocar,
  });

  Color get _corFundo {
    switch (item.estado) {
      case EstadoTurno.reservado:
        return CoresApp.reservadoFundo;
      case EstadoTurno.encerrado:
        return CoresApp.encerradoFundo;
      case EstadoTurno.livre:
        return CoresApp.livreFundo;
    }
  }

  Color get _corBorda {
    switch (item.estado) {
      case EstadoTurno.reservado:
        return CoresApp.reservadoBorda;
      case EstadoTurno.encerrado:
        return CoresApp.encerradoBorda;
      case EstadoTurno.livre:
        return CoresApp.livreBorda;
    }
  }

  String get _horarioLimite {
    switch (item.numero) {
      case 0:
        return 'até 12h';
      case 1:
        return 'até 18h';
      default:
        return 'até 22h';
    }
  }

  @override
  Widget build(BuildContext context) {
    final interativo = item.estado != EstadoTurno.encerrado;

    return Material(
      color: _corFundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: _corBorda, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: interativo ? aoTocar : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        Text(
                          item.nomeTurno,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: CoresApp.textoCartaoTitulo,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _horarioLimite,
                          style: const TextStyle(
                            fontSize: 12,
                            color: CoresApp.textoSuave,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _corBorda,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.textoEstado,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.detalhe,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: CoresApp.textoCartaoDetalhe,
                ),
              ),
              if (item.exibirDica) ...<Widget>[
                const SizedBox(height: 12),
                const Row(
                  children: <Widget>[
                    Icon(
                      Icons.add_circle_outline,
                      size: 16,
                      color: CoresApp.livreBorda,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Toque para reservar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: CoresApp.livreBorda,
                      ),
                    ),
                  ],
                ),
              ],
              if (item.estado == EstadoTurno.reservado) ...<Widget>[
                const SizedBox(height: 12),
                const Row(
                  children: <Widget>[
                    Icon(
                      Icons.delete_outline,
                      size: 16,
                      color: CoresApp.reservadoBorda,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Toque para cancelar reserva',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: CoresApp.reservadoBorda,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
