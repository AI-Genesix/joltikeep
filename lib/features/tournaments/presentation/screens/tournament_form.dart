import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joltikeep/features/tournaments/domain/models.dart';
import 'package:joltikeep/features/tournaments/presentation/screens/deck_picker.dart';
import 'package:joltikeep/features/tournaments/presentation/styles.dart';
import 'package:joltikeep/features/tournaments/presentation/widgets/date_field.dart';
import 'package:joltikeep/features/tournaments/presentation/widgets/deck_icons.dart';
import 'package:joltikeep/features/tournaments/providers.dart';

class TournamentFormScreen extends ConsumerStatefulWidget {
  const TournamentFormScreen({super.key, required this.season});
  // Passer la saison en paramètre pour ne pas faire deviner le formulaire
  final Season season;

  @override
  ConsumerState<TournamentFormScreen> createState() =>
      _TournamentFormScreenState();
}

class _TournamentFormScreenState extends ConsumerState<TournamentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  TournamentType _type =
      TournamentType.challenge; // adaptez au nom de votre valeur
  late DateTime _date;
  Deck? _deck;

  @override
  void initState() {
    super.initState();
    _date = defaultTournamentDate(widget.season, DateTime.now());
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: widget.season.start, // Dates des saisons
      lastDate: widget.season.end,
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  Future<void> _pickDeck() async {
    final deck = await Navigator.push<Deck>(
      context,
      MaterialPageRoute(builder: (_) => const DeckPickerScreen()),
    );
    if (deck == null || !mounted) return;
    setState(() => _deck = deck);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final deck = _deck;
    if (deck == null) return;

    final repository = ref.read(tournamentRepositoryProvider);
    final tournament = Tournament(
      id: repository.newTournamentId(
        widget.season.id,
      ), // adaptez à la signature
      name: _nameController.text.trim(),
      type: _type,
      date: _date,
      deck: deck,
      result: TournamentResult.outOfTop, // votre valeur « Hors-classement »
      rounds: const [],
    );
    repository.saveTournament(widget.season.id, tournament); // adaptez
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final deck = _deck;
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau tournoi')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nom du tournoi',
                hintText: 'Ex. Challenge Lyon',
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Le nom ne peut pas être vide'
                  : null,
            ),
            const SizedBox(height: 24),
            const Text('Type'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final t in TournamentType.values)
                  ChoiceChip(
                    label: Text(t.label),
                    selected: _type == t,
                    selectedColor: t.color.withValues(alpha: 0.3),
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            DateField(label: 'Date', date: _date, onTap: _pickDate),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: deck == null
                  ? null
                  : DeckIcons(pokemonIds: deck.pokemonIds),
              title: Text(deck?.name ?? 'Choisir un deck'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickDeck,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: deck == null ? null : _submit,
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }
}
