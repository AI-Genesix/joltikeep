import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joltikeep/features/tournaments/providers.dart';

class TournamentDetailScreen extends ConsumerWidget {
  const TournamentDetailScreen({
    super.key,
    required this.seasonId,
    required this.tournamentId,
  });

  final String seasonId;
  final String tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (seasonId: seasonId, tournamentId: tournamentId);
    final tournament = ref.watch(tournamentProvider(key));

    return Scaffold(
      appBar: AppBar(
        title: Text(tournament.maybeWhen(data: (t) => t?.name ?? '', orElse: () => '')),
      ),
      body: tournament.when(
        data: (t) => t == null
            ? const Center(child: Text('Tournoi introuvable'))
            : Center(child: Text('${t.rounds.length} rondes')),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Erreur : $e')),
      ),
    );
  }
}