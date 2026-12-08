import 'package:firebase_core/firebase_core.dart'; // Point d'entrée Firebase
import 'package:flutter/material.dart'; // Widgets de base Flutter
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Gestion d'état
import 'package:firebase_auth/firebase_auth.dart'; // Authentification
import 'package:joltikeep/app/theme.dart';
import 'package:joltikeep/features/tournaments/domain/models.dart';
import 'package:joltikeep/features/tournaments/presentation/screens/deck_picker.dart';
import 'package:joltikeep/features/tournaments/presentation/screens/season_form.dart';
import 'package:joltikeep/features/tournaments/presentation/screens/tournament_form.dart';
import 'package:joltikeep/features/tournaments/presentation/widgets/season_header.dart';
import 'package:joltikeep/features/tournaments/presentation/widgets/season_picker_sheet.dart';
import 'package:joltikeep/features/tournaments/presentation/widgets/tournament_card.dart';
import 'package:joltikeep/features/tournaments/presentation/widgets/confirm_deletion.dart';
import 'package:joltikeep/features/tournaments/providers.dart';

import 'firebase_options.dart'; // Identifiants projet

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Liaison Flutter / Android
  await Firebase.initializeApp(
    // Connexion au projet Firebase
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Connexion anonyme
  if (FirebaseAuth.instance.currentUser == null) {
    await FirebaseAuth.instance.signInAnonymously();
  }
  // debugPrint('uid = ${FirebaseAuth.instance.currentUser?.uid}');

  // Test écriture et lecture
  /*
  try {
    final ref = FirebaseFirestore.instance.collection('users')
    .doc('fakeuser').collection('seasons').doc('test');
    await ref.set({'label': 'Saison test'});

    final snap = await ref.get();
    debugPrint('Résultat get : ${snap.data()}');
  }
  catch (e) {
    debugPrint(e.toString());
  }
  */

  runApp(const ProviderScope(child: JoltikeepApp()));
}

// Dummy screen
class JoltikeepApp extends StatelessWidget {
  // Futur : gestion thème / navigation
  const JoltikeepApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(theme: buildTheme(), home: HomeScreen());
  }
}

//HomeScreen
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final season = ref.watch(displayedSeasonProvider);
    final displayed = season.maybeWhen(data: (s) => s, orElse: () => null);
    return Scaffold(
      floatingActionButton: displayed == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => TournamentFormScreen(season: displayed),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Nouveau tournoi'),
            ),
      body: SafeArea(
        child: season.when(
          data: (s) => s == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Aucune saison'),
                      SizedBox(height: 24),
                      FilledButton(
                        onPressed: () {
                          openSeasonForm(context);
                        },
                        child: Text("Ajouter une saison"),
                      ),
                    ],
                  ),
                )
              : _SeasonView(season: s),
          error: (e, st) => Center(child: Text('Erreur : $e')),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

class _SeasonView extends ConsumerWidget {
  const _SeasonView({required this.season});

  final Season season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournaments = ref.watch(tournamentsProvider(season.id));
    return Column(
      children: [
        TextButton(
          onPressed: () {
            final repo = ref.read(tournamentRepositoryProvider);
            repo.saveTournament(
              season.id,
              Tournament(
                id: repo.newTournamentId(season.id),
                name: "Tournoi test",
                type: TournamentType.challenge,
                date: DateTime.now(),
                deck: const Deck(name: "Hide 'n Sneak", pokemonIds: [781, 384]),
                result: TournamentResult.top8,
              ),
            );
          },
          child: const Text('Ajouter un tournoi test'),
        ),
        TextButton(
          onPressed: () async {
            final deck = await Navigator.push<Deck>(
              context,
              MaterialPageRoute(builder: (_) => const DeckPickerScreen()),
            );
            debugPrint('Deck choisi : ${deck?.name} ${deck?.pokemonIds}}');
          },
          child: const Text('Test sélection deck'),
        ),
        Expanded(
          child: tournaments.when(
            data: (list) => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SeasonHeader(
                  label: season.label,
                  isCurrent: season.isActiveAt(DateTime.now()),
                  tournamentCount: list.length,
                  record: seasonRecord(list),
                  onSeasonTap: () => showModalBottomSheet(
                    context: context,
                    builder: (context) => const SeasonPickerSheet(),
                  ),
                ),
                const SizedBox(height: 24),
                for (final t in list) ...[
                  TournamentCard(
                    tournament: t,
                    onLongPress: () async {
                      final ok = await confirmDelete(
                        context,
                        title: "Supprimer ce tournoi ?",
                        message:
                            "${t.name} et ses rondes seront supprimés définitivement.",
                      );
                      if (!ok || !context.mounted) return;
                      ref
                          .read(tournamentRepositoryProvider)
                          .deleteTournament(season.id, t.id);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                Padding(padding: EdgeInsetsGeometry.all(40))
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Center(child: Text('Erreur : $e')),
          ),
        ),
      ],
    );
  }
}
