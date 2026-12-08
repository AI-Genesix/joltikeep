import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joltikeep/features/tournaments/domain/models.dart';

Round makeRound(RoundHistory h) => Round(
  opponent: const Deck(name: 'HnS', pokemonIds: [781]),
  history: h,
);

Tournament makeTournament(int cps) => Tournament(
  id: "t1",
  name: "sample",
  type: TournamentType.regional,
  date: DateTime.now(),
  deck: Deck(name: "test", pokemonIds: [001]),
  result: TournamentResult.top16,
);

void main() {
  test('Tournament conserve ses valeurs par défaut', () {
    final tournament = Tournament(
      id: "t1",
      name: "Régional Nice",
      type: TournamentType.regional,
      date: DateTime.parse("2026-10-17"),
      deck: Deck(name: "HnS", pokemonIds: [781]),
      result: TournamentResult.finalist,
    );
    expect(tournament.rounds, isEmpty);
  });
  test('Calcul du score de tournoi', () {
    final tournament = Tournament(
      id: "t1",
      name: "Régional Nice",
      type: TournamentType.regional,
      date: DateTime.parse("2026-10-17"),
      deck: Deck(name: "HnS", pokemonIds: [781]),
      result: TournamentResult.finalist,
      rounds: [
        makeRound(RoundHistory.ww),
        makeRound(RoundHistory.lww),
        makeRound(RoundHistory.ll),
        makeRound(RoundHistory.id),
        makeRound(RoundHistory.bye),
      ],
    );
    expect(tournament.record.toString(), "3-1-1");
  });
  test('Vérification toMap()', () {
    final tournament = Tournament(
      id: "t1",
      name: "Régional Nice",
      type: TournamentType.regional,
      date: DateTime.parse("2026-10-17"),
      deck: Deck(name: "HnS", pokemonIds: [781]),
      result: TournamentResult.finalist,
      rounds: [makeRound(RoundHistory.ww)],
    );
    expect(tournament.toMap(), {
      'name': "Régional Nice",
      'type': "regional",
      'date': Timestamp.fromDate(DateTime.parse('2026-10-17')),
      'deck': {
        'name': "HnS",
        "pokemonIds": [781],
      },
      'result': 'finalist',
      'cps': 325,
      'rounds': [
        {
          'opponent': {
            'name': "HnS",
            'pokemonIds': [781],
          },
          'history': 'WW',
        },
      ],
    });
  });
  group('defaultTournamentDate', () {
    final season = Season(
      id: 's',
      label: 'Saison 2027',
      start: DateTime(2026, 9, 1),
      end: DateTime(2027, 8, 31),
    );

    test('saison en cours : le jour même, sans l\'heure', () {
      expect(
        defaultTournamentDate(season, DateTime(2026, 11, 12, 14, 30)),
        DateTime(2026, 11, 12),
      );
    });
    test('saison passée : le dernier jour', () {
      expect(
        defaultTournamentDate(season, DateTime(2027, 9, 15)),
        DateTime(2027, 8, 31),
      );
    });
    test('saison future : le premier jour', () {
      expect(
        defaultTournamentDate(season, DateTime(2026, 8, 1)),
        DateTime(2026, 9, 1),
      );
    });
    test('bornes : premier et dernier jour inclus', () {
      expect(
        defaultTournamentDate(season, DateTime(2026, 9, 1)),
        DateTime(2026, 9, 1),
      );
      expect(
        defaultTournamentDate(season, DateTime(2027, 8, 31, 23, 59)),
        DateTime(2027, 8, 31),
      );
    });
    test('bornes : la veille et le lendemain sont ramenés dans la saison', () {
      expect(
        defaultTournamentDate(season, DateTime(2026, 8, 31)),
        DateTime(2026, 9, 1),
      );
      expect(
        defaultTournamentDate(season, DateTime(2027, 9, 1)),
        DateTime(2027, 8, 31),
      );
    });
  });
}
