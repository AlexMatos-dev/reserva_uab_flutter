import 'package:material_ui/material_ui.dart';

import '../dados/reserva_repositorio.dart';
import '../modelos/reserva.dart';
import '../modelos/turno_item.dart';
import '../servicos/servico_recorrencia.dart';
import '../tema/tema_app.dart';

/// Tela de cadastro de nova reserva, adaptada para uso confortável no celular.
class TelaNovaReserva extends StatefulWidget {
  final DateTime dataInicial;
  final int turnoInicial;
  final List<int> turnosDisponiveis;
  final ContratoReservaRepositorio repositorio;
  final ServicoRecorrencia servicoRecorrencia;

  const TelaNovaReserva({
    super.key,
    required this.dataInicial,
    required this.turnoInicial,
    required this.turnosDisponiveis,
    required this.repositorio,
    required this.servicoRecorrencia,
  });

  @override
  State<TelaNovaReserva> createState() => _TelaNovaReservaState();
}

class _TelaNovaReservaState extends State<TelaNovaReserva> {
  final TextEditingController _controladorNome = TextEditingController();
  final TextEditingController _controladorFinalidade = TextEditingController();

  late int _turnoSelecionado;
  String _atendenteSelecionado = listaAtendentes.first;
  bool _recorrente = false;
  int _totalSemanas = semanasPadraoRecorrencia;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _turnoSelecionado = widget.turnoInicial;
  }

  @override
  void dispose() {
    _controladorNome.dispose();
    _controladorFinalidade.dispose();
    super.dispose();
  }

  List<DateTime> get _datasCalculadas {
    if (!_recorrente) {
      return <DateTime>[widget.dataInicial];
    }
    return widget.servicoRecorrencia.calcularDatas(
      widget.dataInicial,
      _totalSemanas,
    );
  }

  String _montarTextoPrevia() {
    final datas = _datasCalculadas;
    if (datas.isEmpty) {
      return 'Nenhuma data válida.';
    }

    final listaFormatada =
        datas.map(widget.servicoRecorrencia.formatarDiaMes).join(', ');
    final foiCortado = datas.length < _totalSemanas;
    final fimSemestre = widget.servicoRecorrencia.fimSemestre(widget.dataInicial);
    final avisoFim = foiCortado
        ? '\n⚠ Parou no fim do semestre (${widget.servicoRecorrencia.formatarDataBr(fimSemestre)}).'
        : '';

    return '${datas.length} reserva(s): $listaFormatada$avisoFim';
  }

  Future<void> _exibirAlerta(String titulo, String mensagem) async {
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

  Future<void> _salvarReserva() async {
    if (_salvando) return;

    final nome = _controladorNome.text.trim();
    final finalidade = _controladorFinalidade.text.trim();
    final datas = _datasCalculadas;

    final erroValidacao = widget.servicoRecorrencia.validarNovaReserva(
      nome: nome,
      recorrente: _recorrente,
      datas: datas,
    );

    if (erroValidacao != null) {
      await _exibirAlerta('Campo obrigatório', erroValidacao);
      return;
    }

    setState(() => _salvando = true);

    try {
      final grupoId =
          datas.length > 1 ? widget.servicoRecorrencia.gerarGrupoId() : null;
      final criadoEm =
          widget.servicoRecorrencia.formatarDataHoraCriacao(DateTime.now());

      final reservas = datas
          .map(
            (data) => Reserva(
              data: widget.servicoRecorrencia.formatarDataIso(data),
              turno: _turnoSelecionado,
              nome: nome,
              finalidade: finalidade,
              atendente: _atendenteSelecionado,
              grupoId: grupoId,
              recorrente: datas.length > 1,
              criadoEm: criadoEm,
            ),
          )
          .toList();

      final resultado = await widget.repositorio.inserirLote(reservas);

      if (!mounted) return;

      if (datas.length == 1 && resultado.falhas.length == 1) {
        await _exibirAlerta(
          'Turno ocupado',
          'Este turno acabou de ser reservado. A tela será atualizada.',
        );
      } else if (resultado.possuiConflitos) {
        final datasOcupadas = resultado.falhas
            .map(widget.servicoRecorrencia.formatarDataIsoParaDiaMes)
            .join(', ');
        await _exibirAlerta(
          'Reservas com conflito',
          '${resultado.inseridos} reserva(s) gravada(s).\n\n'
              'Turnos já ocupados: $datasOcupadas',
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final nomeTurnoAtual = nomesTurnos[_turnoSelecionado];
    final dataFormatada =
        widget.servicoRecorrencia.formatarDataBr(widget.dataInicial);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova reserva'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Cabeçalho resumindo turno e data
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: CoresApp.primariaClara,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CoresApp.borda),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.event_available,
                      color: CoresApp.primaria,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '$nomeTurnoAtual — $dataFormatada',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: CoresApp.textoPrincipal,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.servicoRecorrencia
                                .formatarDataPorExtenso(widget.dataInicial),
                            style: const TextStyle(
                              fontSize: 12,
                              color: CoresApp.textoSuave,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Seletor de turno quando houver mais de um turno livre no dia
              if (widget.turnosDisponiveis.length > 1) ...<Widget>[
                const SizedBox(height: 16),
                const Text(
                  'Turno',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: CoresApp.textoSuave,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.turnosDisponiveis.map((numero) {
                    final selecionado = numero == _turnoSelecionado;
                    return ChoiceChip(
                      label: Text(nomesTurnos[numero]),
                      selected: selecionado,
                      selectedColor: CoresApp.primariaClara,
                      onSelected: _salvando
                          ? null
                          : (_) => setState(() => _turnoSelecionado = numero),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 18),

              // Campo Solicitante
              TextField(
                controller: _controladorNome,
                maxLength: 80,
                enabled: !_salvando,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Solicitante *',
                  hintText: 'Nome de quem está reservando',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 10),

              // Campo Finalidade
              TextField(
                controller: _controladorFinalidade,
                maxLength: 120,
                enabled: !_salvando,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Finalidade',
                  hintText: 'Aula, reunião, prova, oficina...',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 10),

              // Seleção de Atendente
              DropdownButtonFormField<String>(
                initialValue: _atendenteSelecionado,
                decoration: const InputDecoration(
                  labelText: 'Atendente',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                items: listaAtendentes
                    .map(
                      (atendente) => DropdownMenuItem<String>(
                        value: atendente,
                        child: Text(atendente),
                      ),
                    )
                    .toList(),
                onChanged: _salvando
                    ? null
                    : (novoValor) {
                        if (novoValor != null) {
                          setState(() => _atendenteSelecionado = novoValor);
                        }
                      },
              ),
              const SizedBox(height: 18),

              // Interruptor de recorrência semanal
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CoresApp.borda),
                ),
                child: SwitchListTile(
                  title: const Text(
                    'Repetir toda semana',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: CoresApp.textoPrincipal,
                    ),
                  ),
                  subtitle: const Text(
                    'Respeita automaticamente o fim do semestre',
                    style: TextStyle(fontSize: 12, color: CoresApp.textoSuave),
                  ),
                  value: _recorrente,
                  activeThumbColor: CoresApp.primaria,
                  onChanged: _salvando
                      ? null
                      : (valor) => setState(() => _recorrente = valor),
                ),
              ),

              // Painel de opções e prévia da recorrência
              if (_recorrente) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: CoresApp.primariaClara,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CoresApp.borda),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Número de semanas:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CoresApp.textoPrincipal,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: opcoesSemanasRecorrencia.map((qtd) {
                          final selecionado = qtd == _totalSemanas;
                          return ChoiceChip(
                            label: Text('$qtd'),
                            selected: selecionado,
                            selectedColor: CoresApp.primaria,
                            labelStyle: TextStyle(
                              color: selecionado
                                  ? Colors.white
                                  : CoresApp.textoPrincipal,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: _salvando
                                ? null
                                : (_) => setState(() => _totalSemanas = qtd),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _montarTextoPrevia(),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: CoresApp.textoCartaoDetalhe,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Botões de ação adaptados para toque no celular
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _salvando
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _salvando ? null : _salvarReserva,
                      child: _salvando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Reservar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
