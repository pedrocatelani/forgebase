import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';

class TournamentCreatePage extends StatefulWidget {
  const TournamentCreatePage({super.key});

  @override
  State<TournamentCreatePage> createState() => _TournamentCreatePageState();
}

class _TournamentCreatePageState extends State<TournamentCreatePage> {
  final TournamentService _service = TournamentService();
  final _name = TextEditingController();
  final _fee = TextEditingController();
  final _pix = TextEditingController();

  String? _code;
  bool _started = false;
  bool _loading = false;
  bool _saving = false;
  bool _failed = false;
  DateTime? _date;
  int _rounds = 3;
  bool _play = true;
  bool _sealed = false;
  bool _hasFee = false;
  String? _nameError;
  String? _feeError;
  String? _pixError;

  bool get _editing => _code != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['code'] != null) {
      _code = '${args['code']}';
      _loadExisting();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _fee.dispose();
    _pix.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final t = await _service.getTournament(_code!);
      if (!mounted) return;
      if (t == null) {
        setState(() {
          _loading = false;
          _failed = true;
        });
        return;
      }
      setState(() {
        _name.text = t.name;
        _date = t.date;
        _rounds = t.rounds;
        _sealed = t.sealed;
        _hasFee = t.hasFee;
        if (t.hasFee) {
          _fee.text = t.fee!
              .toStringAsFixed(t.fee! % 1 == 0 ? 0 : 2)
              .replaceAll('.', ',');
        }
        _pix.text = t.pixKey;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _date ?? now;
    final day = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _date ?? DateTime(now.year, now.month, now.day, 14),
      ),
    );
    if (!mounted) return;
    setState(() {
      _date = DateTime(
        day.year,
        day.month,
        day.day,
        time?.hour ?? 0,
        time?.minute ?? 0,
      );
    });
  }

  num? _parseFee() {
    final text = _fee.text.trim().replaceAll(',', '.');
    final value = double.tryParse(text);
    if (value == null || value <= 0 || value > 10000) return null;
    return (value * 100).round() / 100;
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    final fee = _hasFee ? _parseFee() : null;
    final pix = _pix.text.trim();
    setState(() {
      _nameError = name.length < 3 ? translate('TOURNAMENT.ERROR_NAME') : null;
      _feeError =
          _hasFee && fee == null ? translate('TOURNAMENT.ERROR_FEE') : null;
      _pixError =
          _hasFee && pix.length > 140
              ? translate('TOURNAMENT.ERROR_PIX')
              : null;
    });
    if (_nameError != null || _feeError != null || _pixError != null) return;

    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      if (_editing) {
        await _service.updateInfo(
          _code!,
          name: name,
          date: _date,
          rounds: _rounds,
          sealed: _sealed,
          fee: fee,
          pixKey: pix,
        );
        if (mounted) navigator.pop();
      } else {
        final code = await _service.create(
          name: name,
          date: _date,
          rounds: _rounds,
          sealed: _sealed,
          fee: fee,
          pixKey: pix,
          play: _play,
        );
        if (mounted) {
          navigator.pop(code);
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        showTournamentSnack(context, tournamentError(error));
      }
    }
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: TextStyle(fontWeight: FontWeight.bold, color: context.fb.muted),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const CustomBackground(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      TBackButton(tooltip: translate('COMMON.BACK')),
                      Expanded(
                        child: Text(
                          translate(
                            _editing
                                ? 'TOURNAMENT.EDIT_TITLE'
                                : 'TOURNAMENT.CREATE_TITLE',
                          ),
                          style: titleStyle(20, context.fb.title),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child:
                      _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _failed
                          ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 8,
                              children: [
                                Text(translate('TOURNAMENT.ERROR_NOT_FOUND')),
                                TLinkButton(
                                  label: translate('TOURNAMENT.RETRY'),
                                  onPressed: _loadExisting,
                                ),
                              ],
                            ),
                          )
                          : _form(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(translate('TOURNAMENT.FIELD_NAME')),
                TextField(
                  controller: _name,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: tFieldDecoration(
                    context,
                    hint: translate('TOURNAMENT.FIELD_NAME_HINT'),
                  ).copyWith(errorText: _nameError),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(translate('TOURNAMENT.FIELD_DATE')),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          alignment: Alignment.centerLeft,
                          foregroundColor: Colors.white,
                          backgroundColor: context.fb.sunken,
                          side: BorderSide(color: context.fb.divider),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _date == null
                              ? translate('TOURNAMENT.FIELD_DATE_HINT')
                              : formatShortDate(context, _date!),
                        ),
                      ),
                    ),
                    if (_date != null)
                      IconButton(
                        tooltip: translate('TOURNAMENT.CLEAR'),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _date = null),
                      ),
                  ],
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(translate('TOURNAMENT.FIELD_ROUNDS')),
                Row(
                  spacing: 14,
                  children: [
                    TStepper(
                      value: _rounds,
                      onChanged: (v) => setState(() => _rounds = v),
                      decreaseLabel: translate('TOURNAMENT.ROUNDS_DECREASE'),
                      increaseLabel: translate('TOURNAMENT.ROUNDS_INCREASE'),
                    ),
                    Expanded(
                      child: Text(
                        translate('TOURNAMENT.ROUNDS_HINT'),
                        style: TextStyle(fontSize: 13, color: context.fb.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (!_editing)
              TSwitchCard(
                title: translate('TOURNAMENT.PLAY_TITLE'),
                subtitle: translate('TOURNAMENT.PLAY_TEXT'),
                value: _play,
                onChanged: (v) => setState(() => _play = v),
              ),
            TSwitchCard(
              title: translate('TOURNAMENT.SEALED_TITLE'),
              subtitle: translate('TOURNAMENT.SEALED_TEXT'),
              value: _sealed,
              onChanged: (v) => setState(() => _sealed = v),
            ),
            TSwitchCard(
              title: translate('TOURNAMENT.FEE_SWITCH_TITLE'),
              subtitle: translate('TOURNAMENT.FEE_SWITCH_TEXT'),
              value: _hasFee,
              onChanged: (v) => setState(() => _hasFee = v),
            ),
            if (_hasFee) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(translate('TOURNAMENT.FIELD_FEE')),
                  TextField(
                    controller: _fee,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: tFieldDecoration(
                      context,
                      prefix: 'R\$ ',
                    ).copyWith(errorText: _feeError),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(translate('TOURNAMENT.FIELD_PIX')),
                  TextField(
                    controller: _pix,
                    maxLength: 140,
                    decoration: tFieldDecoration(
                      context,
                      hint: translate('TOURNAMENT.FIELD_PIX_HINT'),
                    ).copyWith(errorText: _pixError),
                  ),
                  Text(
                    translate('TOURNAMENT.FIELD_PIX_NOTE'),
                    style: TextStyle(fontSize: 13, color: context.fb.muted),
                  ),
                ],
              ),
            ],
            TButton(
              label: translate(
                _editing ? 'TOURNAMENT.SAVE' : 'TOURNAMENT.CREATE_AND_OPEN',
              ),
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ],
    );
  }
}
