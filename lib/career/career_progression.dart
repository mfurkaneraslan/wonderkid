import 'dart:math';

import '../data/football_repository.dart';
import '../match/match_simulation.dart';
import 'career_profile.dart';
import 'career_state.dart';
import 'europe.dart';
import 'fixture_generator.dart';
import 'league_progress.dart';
import 'offer_generator.dart';

/// Bir maçtan sonra kazanılan paranın dökümü.
class MatchEarnings {
  const MatchEarnings({
    required this.salary,
    required this.winBonus,
    required this.goalBonus,
    required this.sponsor,
  });

  final int salary;
  final int winBonus;
  final int goalBonus;
  final int sponsor;

  int get bonus => winBonus + goalBonus;
  int get total => salary + winBonus + goalBonus + sponsor;
}

/// Maç sonu ekranında gösterilen "bu maçın etkisi".
class MatchImpact {
  const MatchImpact({
    required this.formBefore,
    required this.formAfter,
    required this.startChanceBefore,
    required this.startChanceAfter,
    required this.positionBefore,
    required this.positionAfter,
    required this.earnings,
    required this.unlocked,
    this.europeLabel,
    this.europeValue,
    this.europePositive = true,
  });

  final double formBefore;
  final double formAfter;
  final double startChanceBefore;
  final double startChanceAfter;
  final int positionBefore;
  final int positionAfter;
  final MatchEarnings earnings;
  final List<CareerAchievement> unlocked;

  /// Avrupa maçında lig sırası yerine gösterilen satır.
  final String? europeLabel;
  final String? europeValue;
  final bool europePositive;
}

/// Sezonun Avrupa kupası özeti.
class EuropeSeasonSummary {
  const EuropeSeasonSummary({
    required this.cup,
    required this.stage,
    required this.won,
    required this.champion,
  });

  final EuroCup cup;
  final String stage;
  final bool won;
  final CareerClub? champion;
}

class BallonEntry {
  const BallonEntry({
    required this.name,
    required this.club,
    required this.score,
    this.isUser = false,
  });

  final String name;
  final String club;
  final double score;
  final bool isUser;
}

/// Sezon sonu bireysel ödülleri.
class SeasonAwards {
  const SeasonAwards({
    required this.ballonRank,
    required this.ballonTop,
    required this.goldenBoot,
    required this.leagueGoals,
    required this.topRivalName,
    required this.topRivalGoals,
    required this.goldenBoyEligible,
    required this.goldenBoy,
    required this.goldenBoyWinner,
  });

  /// 1'den başlar; 30'dan büyükse ilk 30'a giremedi.
  final int ballonRank;
  final List<BallonEntry> ballonTop;
  final bool goldenBoot;
  final int leagueGoals;
  final String topRivalName;
  final int topRivalGoals;
  final bool goldenBoyEligible;
  final bool goldenBoy;
  final String goldenBoyWinner;
}

class MatchOutcome {
  const MatchOutcome({required this.career, required this.impact});

  final SavedCareer career;
  final MatchImpact impact;
}

class SeasonSummary {
  const SeasonSummary({
    required this.record,
    required this.champion,
    required this.table,
    required this.goal,
    required this.goalReward,
    required this.unlocked,
    this.europe,
    this.awards,
  });

  final EuropeSeasonSummary? europe;
  final SeasonAwards? awards;
  final SeasonRecord record;
  final CareerClub champion;
  final List<CareerStanding> table;
  final SeasonGoal goal;
  final int goalReward;
  final List<CareerAchievement> unlocked;
}

class CareerProgression {
  static CareerSeasonFixture fixtureFor(SavedCareer career) {
    return CareerFixtureGenerator.generate(
      league: career.offer.league,
      club: career.offer.club,
      seed: career.profile.seed,
      season: career.season,
      scheduleVersion: career.scheduleVersion,
      europe: career.europe,
    );
  }

  /// Yeni kariyerin ilk sezonundaki Avrupa kupası (kulüp gücüne göre).
  static EuropeCampaign? europeForNewCareer(
    FootballDataset dataset,
    CareerProfile profile,
    ClubOffer offer,
  ) => EuropeQualifier.campaignFor(
    clubId: offer.club.id,
    leagues: dataset.leagues,
    seed: profile.seed,
    season: 1,
  );

  /// Gelecek sezonun kupa katılımcıları; [table] biten sezonun lig tablosu.
  static Map<EuroCup, List<CareerClub>> nextSeasonEuropeFields(
    FootballDataset dataset,
    SavedCareer career,
    List<CareerStanding> table,
  ) => EuropeQualifier.fields(
    leagues: dataset.leagues,
    seed: career.profile.seed,
    season: career.season + 1,
    tables: {
      career.offer.league.id: [for (final row in table) row.club],
    },
  );

  static bool isSeasonComplete(SavedCareer career) =>
      career.currentWeek > fixtureFor(career).matches.length;

  static int roundTo100(num value) => (value / 100).round() * 100;

  /// Yüksek OVR'da sponsor anlaşmalarından gelen haftalık gelir.
  static int sponsorWeekly(int overall) {
    if (overall >= 85) return 3500;
    if (overall >= 80) return 1800;
    if (overall >= 76) return 800;
    if (overall >= 72) return 300;
    return 0;
  }

  static MatchEarnings earningsFor(
    SavedCareer career,
    CareerMatchSimulation match,
  ) {
    final salary = career.offer.weeklySalaryEuro;
    final played = match.minutesPlayed > 0;
    final cupFactor = switch (match.fixture.cup) {
      EuroCup.ucl => 2.0,
      EuroCup.uel => 1.5,
      EuroCup.uecl => 1.2,
      null => 1.0,
    };
    return MatchEarnings(
      salary: salary,
      winBonus: match.userWon && played
          ? roundTo100(salary * 0.25 * cupFactor)
          : 0,
      goalBonus:
          roundTo100(salary * 0.15) * match.playerGoals +
          roundTo100(salary * 0.10) * match.playerAssists,
      sponsor: sponsorWeekly(career.profile.overall),
    );
  }

  static int leaguePosition(
    SavedCareer career,
    List<CareerLeagueMatchResult> results,
  ) {
    final table = CareerLeagueSimulator.standings(
      league: career.offer.league,
      results: results,
    );
    return table.indexWhere(
          (standing) => standing.club.id == career.offer.club.id,
        ) +
        1;
  }

  static MatchOutcome applyMatch(
    SavedCareer career,
    CareerMatchSimulation match,
  ) {
    final fixture = match.fixture;
    final campaign = career.europe;
    final european = fixture.isEuropean && campaign != null;
    var results = career.matchResults;
    EuropeCampaign? europe = campaign;
    String? europeLabel;
    String? europeValue;
    var europePositive = true;
    if (european) {
      final round = fixture.week;
      final before = EuropeSimulator(
        campaign,
        seed: career.profile.seed,
        season: career.season,
      );
      int? penaltyWinner;
      String? penaltyScore;
      if (EuroRound.isKnockout(round) && match.homeGoals == match.awayGoals) {
        final shootout = before.penalties(
          round,
          match.homeClub,
          match.awayClub,
        );
        penaltyWinner = shootout.winnerId;
        penaltyScore = shootout.score;
      }
      final result = EuroMatchResult(
        round: round,
        homeClubId: match.homeClub.id,
        awayClubId: match.awayClub.id,
        homeGoals: match.homeGoals,
        awayGoals: match.awayGoals,
        penaltyWinnerId: penaltyWinner,
        penaltyScore: penaltyScore,
      );
      europe = campaign.withResult(result);
      if (EuroRound.isKnockout(round)) {
        final advanced = result.winnerId == campaign.userClubId;
        final viaPenalties = penaltyScore == null
            ? ''
            : advanced
            ? ' (pen. $penaltyScore)'
            : ' (pen. ${penaltyScore.split('-').reversed.join('-')})';
        europeLabel = EuroRound.label(round);
        europeValue = round == EuroRound.finalRound
            ? (advanced
                  ? 'ŞAMPİYON!$viaPenalties'
                  : 'Final kaybedildi$viaPenalties')
            : (advanced ? 'Tur atladın$viaPenalties' : 'Elendin$viaPenalties');
        europePositive = advanced;
      } else {
        final after = EuropeSimulator(
          europe,
          seed: career.profile.seed,
          season: career.season,
        );
        final previous = before.userLeaguePosition();
        final now = after.userLeaguePosition()!;
        europeLabel = '${campaign.cup.short} lig aşaması';
        europeValue = previous == null ? '$now.' : '$previous. → $now.';
        europePositive = previous == null ? now <= 24 : now <= previous;
      }
    } else {
      final weekResults = CareerLeagueSimulator.simulateWeek(
        league: career.offer.league,
        playerMatch: match,
        seed: career.profile.seed,
        season: career.season,
        scheduleVersion: career.scheduleVersion,
      );
      results = [...career.matchResults, ...weekResults];
    }
    final earnings = earningsFor(career, match);
    final played = match.minutesPlayed > 0;
    final form = [...career.recentForm, played ? match.playerRating : null];
    final recentForm = form.length > 5 ? form.sublist(form.length - 5) : form;
    PlayerSeasonStats addTo(PlayerSeasonStats base) => base.addMatch(
      started: match.squadStatus == PlayerSquadStatus.starting,
      minutesPlayed: match.minutesPlayed,
      goals: match.playerGoals,
      assists: match.playerAssists,
      rating: played ? match.playerRating : null,
      saves: match.playerSaves,
    );
    final stats = addTo(career.seasonStats);

    var updated = SavedCareer(
      profile: career.profile,
      offer: career.offer,
      currentWeek: career.currentWeek + 1,
      season: career.season,
      scheduleVersion: career.scheduleVersion,
      trainedThisWeek: const [],
      trainedLastWeek: career.trainedThisWeek,
      shopState: career.shopState.credit(earnings.total),
      matchResults: results,
      recentForm: recentForm,
      seasonStats: stats,
      seasonGoal: career.seasonGoal,
      history: career.history,
      achievements: career.achievements,
      europe: europe,
      europeStats: european ? addTo(career.europeStats) : career.europeStats,
    );
    final unlocked = <CareerAchievement>[];
    void unlock(String id, bool condition) {
      if (!condition || updated.achievements.contains(id)) return;
      updated = updated.copyWith(achievements: [...updated.achievements, id]);
      unlocked.add(achievementById(id));
    }

    final rating = played ? (match.playerRating ?? 0) : 0.0;
    unlock('first_match', played);
    unlock('first_start', match.squadStatus == PlayerSquadStatus.starting);
    unlock('first_goal', match.playerGoals > 0);
    unlock('first_assist', match.playerAssists > 0);
    unlock('hat_trick', match.playerGoals >= 3);
    unlock('poker', match.playerGoals >= 4);
    unlock('motm', rating >= 8.5);
    unlock('perfect', rating >= 9.5);
    unlock('gk_wall', career.profile.isGoalkeeper && match.playerSaves >= 6);
    unlock('ten_goals', stats.goals >= 10);
    unlock('twenty_goals', stats.goals >= 20);
    unlock('assist_king', stats.assists >= 10);
    unlock('goals50', updated.careerGoals >= 50);
    unlock('apps100', updated.careerAppearances >= 100);
    if (european) {
      final round = fixture.week;
      final ucl = fixture.cup == EuroCup.ucl;
      unlock('euro_debut', played);
      unlock('ucl_debut', played && ucl);
      unlock('euro_goal', match.playerGoals > 0);
      unlock('euro_knockout', played && EuroRound.isKnockout(round));
      unlock('ucl_hattrick', ucl && match.playerGoals >= 3);
      unlock(
        'final_goal',
        round == EuroRound.finalRound && match.playerGoals > 0,
      );
      unlock('${fixture.cup!.code}_winner', europe!.wonCup);
    }

    return MatchOutcome(
      career: updated,
      impact: MatchImpact(
        formBefore: career.form,
        formAfter: updated.form,
        startChanceBefore: CareerMatchEngine.startingChance(
          profile: career.profile,
          offer: career.offer,
          form: career.form,
        ),
        startChanceAfter: CareerMatchEngine.startingChance(
          profile: updated.profile,
          offer: updated.offer,
          form: updated.form,
        ),
        positionBefore: leaguePosition(career, career.matchResults),
        positionAfter: leaguePosition(career, results),
        earnings: earnings,
        unlocked: unlocked,
        europeLabel: europeLabel,
        europeValue: europeValue,
        europePositive: europePositive,
      ),
    );
  }

  /// OVR eşiklerine ulaşınca açılan başarımlar (antrenman/mağaza sonrası).
  static (SavedCareer, List<CareerAchievement>) checkOverallAchievements(
    SavedCareer career,
  ) {
    var updated = career;
    final unlocked = <CareerAchievement>[];
    for (final (id, threshold) in const [
      ('ovr75', 75),
      ('ovr80', 80),
      ('ovr85', 85),
      ('ovr90', 90),
    ]) {
      if (career.profile.overall >= threshold &&
          !updated.achievements.contains(id)) {
        updated = updated.copyWith(achievements: [...updated.achievements, id]);
        unlocked.add(achievementById(id));
      }
    }
    return (updated, unlocked);
  }

  static SeasonSummary summarizeSeason(
    SavedCareer career, {
    FootballDataset? dataset,
  }) {
    final table = CareerLeagueSimulator.standings(
      league: career.offer.league,
      results: career.matchResults,
    );
    final position =
        table.indexWhere(
          (standing) => standing.club.id == career.offer.club.id,
        ) +
        1;
    final goal = career.activeSeasonGoal;
    final goalMet = goal.isMet(career.seasonStats);

    EuropeSeasonSummary? europe;
    final campaign = career.europe;
    if (campaign != null && campaign.results.isNotEmpty) {
      final simulator = EuropeSimulator(
        campaign,
        seed: career.profile.seed,
        season: career.season,
      );
      europe = EuropeSeasonSummary(
        cup: campaign.cup,
        stage: EuroRound.stageReached(
          campaign.highestRound,
          won: campaign.wonCup,
        ),
        won: campaign.wonCup,
        champion: simulator.champion(),
      );
    }
    final awards = dataset == null
        ? null
        : seasonAwards(career, dataset, leaguePosition: position);

    final has = career.achievements.toSet();
    final unlocked = <CareerAchievement>[];
    void unlock(String id, bool condition) {
      if (condition && has.add(id)) unlocked.add(achievementById(id));
    }

    final titles =
        career.history.where((record) => record.champion).length +
        (position == 1 ? 1 : 0);
    final ballons =
        career.history.where((record) => record.ballonRank == 1).length +
        (awards?.ballonRank == 1 ? 1 : 0);
    unlock('champion', position == 1);
    unlock('season_goal', goalMet);
    unlock('champion3', titles >= 3);
    unlock('double', position == 1 && (europe?.won ?? false));
    if (awards != null) {
      unlock('golden_boot', awards.goldenBoot);
      unlock('golden_boy', awards.goldenBoy);
      unlock('ballon_podium', awards.ballonRank <= 3);
      unlock('ballon_dor', awards.ballonRank == 1);
      unlock('ballon_dor3', ballons >= 3);
    }

    return SeasonSummary(
      record: SeasonRecord(
        season: career.season,
        seasonYear: career.seasonYear,
        clubId: career.offer.club.id,
        clubName: career.offer.club.name,
        leagueName: career.offer.league.name,
        leaguePosition: position,
        overallAtEnd: career.profile.overall,
        stats: career.seasonStats,
        goalMet: goalMet,
        euroCup: europe?.cup,
        euroStage: europe?.stage,
        euroWon: europe?.won ?? false,
        ballonRank: awards == null || awards.ballonRank > 30
            ? null
            : awards.ballonRank,
        goldenBoot: awards?.goldenBoot ?? false,
        goldenBoy: awards?.goldenBoy ?? false,
      ),
      champion: table.first.club,
      table: table,
      goal: goal,
      goalReward: goalMet ? career.offer.weeklySalaryEuro * 6 : 0,
      unlocked: unlocked,
      europe: europe,
      awards: awards,
    );
  }

  /// Oyuncunun sezon performans puanı (Ballon d'Or ve Golden Boy için).
  static double seasonScore(SavedCareer career, {required int leaguePosition}) {
    final stats = career.seasonStats;
    if (stats.appearances == 0) return 0;
    final average = stats.averageRating ?? 6.0;
    final campaign = career.europe;
    var europeBonus = 0.0;
    if (campaign != null) {
      final round = campaign.highestRound;
      final won = campaign.wonCup;
      europeBonus = switch (campaign.cup) {
        EuroCup.ucl =>
          won
              ? 16
              : round >= EuroRound.finalRound
              ? 9
              : round >= EuroRound.semiFinal
              ? 5
              : round >= EuroRound.quarterFinal
              ? 3
              : 0,
        EuroCup.uel => won ? 7 : (round >= EuroRound.finalRound ? 3 : 0),
        EuroCup.uecl => won ? 4 : 0,
      };
    }
    final leagueBonus = leaguePosition == 1
        ? 8.0
        : leaguePosition <= 3
        ? 3.0
        : 0.0;
    final rounds = max(1, career.offer.league.clubs.length * 2 - 2);
    final presence = min(1.0, stats.appearances / (rounds * 0.6));
    final raw =
        (average - 6.5) * 14 +
        stats.goals * 1.1 +
        stats.assists * 0.7 +
        stats.saves * 0.12 +
        leagueBonus +
        europeBonus +
        (career.profile.overall - 75) * 0.9;
    return max(0, raw) * presence;
  }

  static SeasonAwards seasonAwards(
    SavedCareer career,
    FootballDataset dataset, {
    required int leaguePosition,
  }) {
    final profile = career.profile;
    final seasonSalt = profile.seed ^ (career.season * 7717);

    // Gol krallığı: ligin en iyi golcüsünün sezonu simüle edilir.
    final leagueGoals = career.seasonStats.goals - career.europeStats.goals;
    final clubIds = {for (final club in career.offer.league.clubs) club.id};
    final strikers =
        dataset.players
            .where(
              (player) =>
                  clubIds.contains(player.clubId) &&
                  player.shortName != profile.name &&
                  const {
                    'ST',
                    'CF',
                    'LW',
                    'RW',
                  }.contains(player.positions.first),
            )
            .toList()
          ..sort((a, b) => b.overall.compareTo(a.overall));
    final rounds = career.offer.league.clubs.length * 2 - 2;
    final bootRandom = Random(seasonSalt ^ 0x51ab);
    final rivalGoals = (rounds * 0.58 + bootRandom.nextInt(9) - 4).round();
    final rivalName = strikers.isEmpty
        ? 'Rakip golcü'
        : strikers.first.shortName;
    final goldenBoot = leagueGoals > 0 && leagueGoals >= rivalGoals;

    // Ballon d'Or: dünyanın en iyi 30 oyuncusu ile karşılaştırma.
    final userScore = seasonScore(career, leaguePosition: leaguePosition);
    final stars =
        dataset.players
            .where((player) => player.shortName != profile.name)
            .toList()
          ..sort((a, b) => b.overall.compareTo(a.overall));
    double rivalScore(CareerPlayer player, double base, double spread) {
      final random = Random(seasonSalt ^ (player.id * 2654435761));
      return base + random.nextDouble() * spread;
    }

    final entries = [
      for (final player in stars.take(30))
        BallonEntry(
          name: player.shortName,
          club: player.clubName,
          score: rivalScore(player, (player.overall - 80) * 2 + 28, 22),
        ),
      BallonEntry(
        name: profile.name,
        club: career.offer.club.name,
        score: userScore,
        isUser: true,
      ),
    ]..sort((a, b) => b.score.compareTo(a.score));
    final rank = entries.indexWhere((entry) => entry.isUser) + 1;

    // Golden Boy: 21 yaş altı en iyi oyuncu.
    final eligible = profile.age <= 21;
    final young = stars.where((player) => player.age <= 21).take(10).toList();
    var bestYoung = 'Rakip genç yıldız';
    var bestYoungScore = 0.0;
    for (final player in young) {
      final score = rivalScore(player, (player.overall - 78) * 1.5 + 18, 16);
      if (score > bestYoungScore) {
        bestYoungScore = score;
        bestYoung = player.shortName;
      }
    }
    final goldenBoy = eligible && userScore > bestYoungScore;

    return SeasonAwards(
      ballonRank: rank,
      ballonTop: entries.take(3).toList(growable: false),
      goldenBoot: goldenBoot,
      leagueGoals: leagueGoals,
      topRivalName: rivalName,
      topRivalGoals: rivalGoals,
      goldenBoyEligible: eligible,
      goldenBoy: goldenBoy,
      goldenBoyWinner: goldenBoy ? profile.name : bestYoung,
    );
  }

  /// Yaşlanma: 31 yaşından sonra her sezon fiziksel özellikler düşer.
  static CareerProfile ageProfile(CareerProfile profile) {
    var aged = profile.withAge(profile.age + 1);
    final newAge = aged.age;
    if (newAge >= 31) {
      final decline = min(3.0, (newAge - 30).toDouble());
      aged = aged
          .increaseAttributeBy('pace', -decline)
          .increaseAttributeBy('physical', -decline * 0.7)
          .increaseAttributeBy('dribbling', -decline * 0.4);
    }
    return aged;
  }

  /// Yeni sezon için yeni teklifler (mevcut kulüp hariç).
  static List<ClubOffer> newSeasonOffers(
    FootballDataset dataset,
    SavedCareer career,
    CareerProfile agedProfile,
  ) {
    return CareerOfferEngine.generate(
      dataset: dataset,
      profile: agedProfile,
      count: 2,
      season: career.season + 1,
      excludeClubIds: {career.offer.club.id},
    );
  }

  static SavedCareer startNewSeason({
    required SavedCareer career,
    required SeasonSummary summary,
    required CareerProfile agedProfile,
    required ClubOffer offer,
    FootballDataset? dataset,
  }) {
    final europe = dataset == null
        ? null
        : EuropeQualifier.campaignFor(
            clubId: offer.club.id,
            leagues: dataset.leagues,
            seed: career.profile.seed,
            season: career.season + 1,
            tables: {
              career.offer.league.id: [
                for (final row in summary.table) row.club,
              ],
            },
          );
    final achievements = [
      ...career.achievements,
      for (final item in summary.unlocked)
        if (!career.achievements.contains(item.id)) item.id,
    ];
    return SavedCareer(
      profile: agedProfile,
      offer: offer,
      currentWeek: 1,
      season: career.season + 1,
      scheduleVersion: 2,
      shopState: career.shopState.credit(summary.goalReward),
      recentForm: const [],
      seasonStats: const PlayerSeasonStats(),
      seasonGoal: SeasonGoal.forPosition(
        agedProfile.position,
        agedProfile.overall,
      ),
      history: [...career.history, summary.record],
      achievements: achievements,
      europe: europe,
    );
  }
}
