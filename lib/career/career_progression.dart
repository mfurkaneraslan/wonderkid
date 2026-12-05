import 'dart:math';

import '../data/football_repository.dart';
import '../match/match_simulation.dart';
import 'career_profile.dart';
import 'career_state.dart';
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
  });

  final double formBefore;
  final double formAfter;
  final double startChanceBefore;
  final double startChanceAfter;
  final int positionBefore;
  final int positionAfter;
  final MatchEarnings earnings;
  final List<CareerAchievement> unlocked;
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
  });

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
    );
  }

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
    return MatchEarnings(
      salary: salary,
      winBonus: match.userWon && played ? roundTo100(salary * 0.25) : 0,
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
    final weekResults = CareerLeagueSimulator.simulateWeek(
      league: career.offer.league,
      playerMatch: match,
      seed: career.profile.seed,
      season: career.season,
      scheduleVersion: career.scheduleVersion,
    );
    final results = [...career.matchResults, ...weekResults];
    final earnings = earningsFor(career, match);
    final played = match.minutesPlayed > 0;
    final form = [...career.recentForm, played ? match.playerRating : null];
    final recentForm = form.length > 5 ? form.sublist(form.length - 5) : form;
    final stats = career.seasonStats.addMatch(
      started: match.squadStatus == PlayerSquadStatus.starting,
      minutesPlayed: match.minutesPlayed,
      goals: match.playerGoals,
      assists: match.playerAssists,
      rating: played ? match.playerRating : null,
      saves: match.playerSaves,
    );

    var updated = career.copyWith(
      matchResults: results,
      shopState: career.shopState.credit(earnings.total),
      currentWeek: career.currentWeek + 1,
      trainedLastWeek: career.trainedThisWeek,
      trainedThisWeek: const [],
      recentForm: recentForm,
      seasonStats: stats,
    );
    final unlocked = <CareerAchievement>[];
    void unlock(String id, bool condition) {
      if (!condition || updated.achievements.contains(id)) return;
      updated = updated.copyWith(achievements: [...updated.achievements, id]);
      unlocked.add(careerAchievements.firstWhere((item) => item.id == id));
    }

    unlock('first_match', played);
    unlock('first_start', match.squadStatus == PlayerSquadStatus.starting);
    unlock('first_goal', match.playerGoals > 0);
    unlock('first_assist', match.playerAssists > 0);
    unlock('hat_trick', match.playerGoals >= 3);
    unlock('motm', played && (match.playerRating ?? 0) >= 8.5);
    unlock('ten_goals', stats.goals >= 10);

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
    ]) {
      if (career.profile.overall >= threshold &&
          !updated.achievements.contains(id)) {
        updated = updated.copyWith(achievements: [...updated.achievements, id]);
        unlocked.add(careerAchievements.firstWhere((item) => item.id == id));
      }
    }
    return (updated, unlocked);
  }

  static SeasonSummary summarizeSeason(SavedCareer career) {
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
    final unlocked = <CareerAchievement>[
      if (position == 1 && !career.achievements.contains('champion'))
        careerAchievements.firstWhere((item) => item.id == 'champion'),
      if (goalMet && !career.achievements.contains('season_goal'))
        careerAchievements.firstWhere((item) => item.id == 'season_goal'),
    ];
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
      ),
      champion: table.first.club,
      table: table,
      goal: goal,
      goalReward: goalMet ? career.offer.weeklySalaryEuro * 6 : 0,
      unlocked: unlocked,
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
  }) {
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
    );
  }
}
