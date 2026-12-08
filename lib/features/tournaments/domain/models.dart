import 'package:cloud_firestore/cloud_firestore.dart';

enum TournamentType {
  challenge,
  cup,
  regional,
  international,
  worlds,
} // enum des types de tournoi

enum TournamentResult {
  winner,
  finalist,
  top4,
  top8,
  top16,
  top32,
  top64,
  top128,
  top256,
  top512,
  top1024,
  top2048,
  outOfTop,
}

enum MatchOutcome { win, tie, loss } // enum résultats de match

enum RoundHistory {
  w('W', MatchOutcome.win),
  ww('WW', MatchOutcome.win),
  lww('LWW', MatchOutcome.win),
  wlw('WLW', MatchOutcome.win),
  bye('Bye', MatchOutcome.win),

  l('L', MatchOutcome.loss),
  ll('LL', MatchOutcome.loss),
  lwl('LWL', MatchOutcome.loss),
  wll('WLL', MatchOutcome.loss),

  t('T', MatchOutcome.tie),
  wlt('WLT', MatchOutcome.tie),
  lwt('LWT', MatchOutcome.tie),
  id('ID', MatchOutcome.tie);

  // Constructeur de l'enum
  const RoundHistory(this.code, this.outcome);
  final String code;
  final MatchOutcome outcome;

  // Renvoi valeur enum
  static RoundHistory fromCode(String code) {
    return RoundHistory.values.firstWhere((r) => r.code == code);
  }
}

class Deck {
  // Classe des decks
  const Deck({required this.name, required this.pokemonIds});

  final String name;
  final List<int> pokemonIds;

  Map<String, dynamic> toMap() {
    return {'name': name, 'pokemonIds': pokemonIds};
  }

  factory Deck.fromMap(Map<String, dynamic> map) {
    return Deck(
      name: map['name'] as String,
      pokemonIds: List<int>.from(map['pokemonIds'] as List),
    );
  }
}

String deckName(List<String> names) {
  return names.join(" / ");
}

class Round {
  const Round({required this.opponent, required this.history});

  final Deck opponent;
  final RoundHistory history;

  MatchOutcome get outcome => history.outcome;

  Map<String, dynamic> toMap() {
    return {'opponent': opponent.toMap(), 'history': history.code};
  }

  factory Round.fromMap(Map<String, dynamic> map) {
    return Round(
      opponent: Deck.fromMap(Map<String, dynamic>.from(map['opponent'] as Map)),
      history: RoundHistory.fromCode(map['history'] as String),
    );
  }
}

class Tournament {
  const Tournament({
    required this.id,
    required this.name,
    required this.type,
    required this.date,
    required this.deck,
    required this.result,
    this.rounds = const [],
  });

  final String id;
  final String name;
  final TournamentType type;
  final DateTime date;
  final Deck deck;
  final TournamentResult result;
  final List<Round> rounds;

  MatchRecord get record {
    var wins = 0, losses = 0, ties = 0;

    for (final round in rounds) {
      switch (round.outcome) {
        case MatchOutcome.win:
          wins++;
        case MatchOutcome.loss:
          losses++;
        case MatchOutcome.tie:
          ties++;
      }
    }
    return MatchRecord(wins, losses, ties);
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type.name,
      'date': Timestamp.fromDate(date),
      'deck': deck.toMap(),
      'result': result.name,
      'rounds': rounds.map((r) => r.toMap()).toList(),
    };
  }

  factory Tournament.fromMap(String id, Map<String, dynamic> map) {
    return Tournament(
      id: id,
      name: map["name"] as String,
      type: TournamentType.values.byName(map['type'] as String),
      result: TournamentResult.values.byName(map['result'] as String),
      date: (map['date'] as Timestamp).toDate(),
      deck: Deck.fromMap(Map<String, dynamic>.from(map['deck'] as Map)),
      rounds: (map['rounds'] as List? ?? [])
          .map((r) => Round.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList(),
    );
  }
}

class MatchRecord {
  const MatchRecord(this.wins, this.losses, this.ties);

  final int wins;
  final int losses;
  final int ties;

  @override
  String toString() => '$wins-$losses-$ties';

  int get total => wins + losses + ties;

  double? get winRate {
    return total > 0 ? (wins + ties * 0.5) / total : null;
  }
}

class Season {
  const Season({
    required this.id,
    required this.label,
    required this.start,
    required this.end,
  });

  final String id;
  final String label;
  final DateTime start;
  final DateTime end;

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'start': Timestamp.fromDate(start),
      'end': Timestamp.fromDate(end),
    };
  }

  factory Season.fromMap(String id, Map<String, dynamic> map) {
    return Season(
      id: id,
      label: map['label'] as String,
      start: (map['start'] as Timestamp).toDate(),
      end: (map['end'] as Timestamp).toDate(),
    );
  }

  bool isActiveAt(DateTime date) {
    final endExclusive = DateTime(end.year, end.month, end.day + 1);
    return !date.isBefore(start) && date.isBefore(endExclusive);
  }
}

MatchRecord seasonRecord(List<Tournament> tournaments) {
  final wins = tournaments.fold<int>(
    0,
    (total, tournament) => total + tournament.record.wins,
  );
  final ties = tournaments.fold<int>(
    0,
    (total, tournament) => total + tournament.record.ties,
  );
  final losses = tournaments.fold<int>(
    0,
    (total, tournament) => total + tournament.record.losses,
  );

  return MatchRecord(wins, losses, ties);
}

Season? pickSeason(List<Season> seasons, String? selectedId, DateTime now) {
  if (seasons.isEmpty) {
    return null;
  } else {
    return seasons.firstWhere(
      (s) => s.id == selectedId,
      orElse: () => seasons.firstWhere(
        (t) => t.isActiveAt(now),
        orElse: () => seasons.first,
      ),
    );
  }
}

DateTime defaultSeasonStart(DateTime now) {
  return now.isBefore(DateTime(now.year, 9, 1))
      ? DateTime(now.year - 1, 9, 1)
      : DateTime(now.year, 9, 1);
}

String? seasonDatesError(DateTime start, DateTime end) {
  return end.isBefore(start)
      ? "La date de fin doit être ultérieure à celle de début"
      : null;
}

DateTime defaultTournamentDate(Season season, DateTime now) {
  // Clamp de date pour la contenir dans la saison
  final today = DateTime(now.year, now.month, now.day);
  if (today.isBefore(season.start)) return season.start;
  if (today.isAfter(season.end)) return season.end;
  return today;
}
