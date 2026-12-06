import 'career_profile.dart';
import 'career_shop_state.dart';
import 'europe.dart';
import 'league_progress.dart';
import 'offer_generator.dart';

/// Bir sezon boyunca oyuncunun biriktirdiği maç istatistikleri.
class PlayerSeasonStats {
  const PlayerSeasonStats({
    this.appearances = 0,
    this.starts = 0,
    this.goals = 0,
    this.assists = 0,
    this.minutes = 0,
    this.ratingSum = 0,
    this.ratedMatches = 0,
    this.bestRating = 0,
    this.saves = 0,
  });

  factory PlayerSeasonStats.fromJson(Map<String, dynamic> json) {
    return PlayerSeasonStats(
      appearances: json['appearances'] as int? ?? 0,
      starts: json['starts'] as int? ?? 0,
      goals: json['goals'] as int? ?? 0,
      assists: json['assists'] as int? ?? 0,
      minutes: json['minutes'] as int? ?? 0,
      ratingSum: (json['ratingSum'] as num?)?.toDouble() ?? 0,
      ratedMatches: json['ratedMatches'] as int? ?? 0,
      bestRating: (json['bestRating'] as num?)?.toDouble() ?? 0,
      saves: json['saves'] as int? ?? 0,
    );
  }

  final int appearances;
  final int starts;
  final int goals;
  final int assists;
  final int minutes;
  final double ratingSum;
  final int ratedMatches;
  final double bestRating;
  final int saves;

  double? get averageRating =>
      ratedMatches == 0 ? null : ratingSum / ratedMatches;

  PlayerSeasonStats addMatch({
    required bool started,
    required int minutesPlayed,
    required int goals,
    required int assists,
    required double? rating,
    int saves = 0,
  }) {
    final played = minutesPlayed > 0;
    return PlayerSeasonStats(
      appearances: appearances + (played ? 1 : 0),
      starts: starts + (started ? 1 : 0),
      goals: this.goals + goals,
      assists: this.assists + assists,
      minutes: minutes + minutesPlayed,
      ratingSum: ratingSum + (rating ?? 0),
      ratedMatches: ratedMatches + (rating == null ? 0 : 1),
      bestRating: rating != null && rating > bestRating ? rating : bestRating,
      saves: this.saves + saves,
    );
  }

  Map<String, dynamic> toJson() => {
    'appearances': appearances,
    'starts': starts,
    'goals': goals,
    'assists': assists,
    'minutes': minutes,
    'ratingSum': ratingSum,
    'ratedMatches': ratedMatches,
    'bestRating': bestRating,
    'saves': saves,
  };
}

/// Sezon başında konan, sezon sonunda değerlendirilen kişisel hedef.
class SeasonGoal {
  const SeasonGoal({required this.type, required this.target});

  factory SeasonGoal.forPosition(String position, int overall) {
    final bonus = ((overall - 67) / 4).floor().clamp(0, 6);
    return switch (position) {
      'ST' => SeasonGoal(type: 'goals', target: 8 + bonus),
      'LW' || 'RW' => SeasonGoal(type: 'goals', target: 6 + bonus),
      'CAM' ||
      'CM' ||
      'LM' ||
      'RM' => SeasonGoal(type: 'assists', target: 5 + bonus),
      _ => SeasonGoal(type: 'appearances', target: 16 + bonus),
    };
  }

  factory SeasonGoal.fromJson(Map<String, dynamic> json) =>
      SeasonGoal(type: json['type'] as String, target: json['target'] as int);

  final String type;
  final int target;

  String get label => switch (type) {
    'goals' => '$target gol at',
    'assists' => '$target asist yap',
    _ => '$target maçta forma giy',
  };

  int progress(PlayerSeasonStats stats) => switch (type) {
    'goals' => stats.goals,
    'assists' => stats.assists,
    _ => stats.appearances,
  };

  bool isMet(PlayerSeasonStats stats) => progress(stats) >= target;

  Map<String, dynamic> toJson() => {'type': type, 'target': target};
}

/// Biten bir sezonun kariyer geçmişindeki özeti.
class SeasonRecord {
  const SeasonRecord({
    required this.season,
    required this.seasonYear,
    required this.clubId,
    required this.clubName,
    required this.leagueName,
    required this.leaguePosition,
    required this.overallAtEnd,
    required this.stats,
    required this.goalMet,
    this.euroCup,
    this.euroStage,
    this.euroWon = false,
    this.ballonRank,
    this.goldenBoot = false,
    this.goldenBoy = false,
  });

  factory SeasonRecord.fromJson(Map<String, dynamic> json) {
    return SeasonRecord(
      season: json['season'] as int,
      seasonYear: json['seasonYear'] as int,
      clubId: json['clubId'] as int,
      clubName: json['clubName'] as String,
      leagueName: json['leagueName'] as String,
      leaguePosition: json['leaguePosition'] as int,
      overallAtEnd: json['overallAtEnd'] as int,
      stats: PlayerSeasonStats.fromJson(json['stats'] as Map<String, dynamic>),
      goalMet: json['goalMet'] as bool? ?? false,
      euroCup: EuroCup.fromCode(json['euroCup'] as String?),
      euroStage: json['euroStage'] as String?,
      euroWon: json['euroWon'] as bool? ?? false,
      ballonRank: json['ballonRank'] as int?,
      goldenBoot: json['goldenBoot'] as bool? ?? false,
      goldenBoy: json['goldenBoy'] as bool? ?? false,
    );
  }

  final int season;
  final int seasonYear;
  final int clubId;
  final String clubName;
  final String leagueName;
  final int leaguePosition;
  final int overallAtEnd;
  final PlayerSeasonStats stats;
  final bool goalMet;
  final EuroCup? euroCup;

  /// Avrupa'da ulaşılan aşama ("Çeyrek final", "Şampiyon" ...).
  final String? euroStage;
  final bool euroWon;

  /// Ballon d'Or sıralaması (ilk 30 dışındaysa `null`).
  final int? ballonRank;
  final bool goldenBoot;
  final bool goldenBoy;

  bool get champion => leaguePosition == 1;

  Map<String, dynamic> toJson() => {
    'season': season,
    'seasonYear': seasonYear,
    'clubId': clubId,
    'clubName': clubName,
    'leagueName': leagueName,
    'leaguePosition': leaguePosition,
    'overallAtEnd': overallAtEnd,
    'stats': stats.toJson(),
    'goalMet': goalMet,
    if (euroCup != null) 'euroCup': euroCup!.code,
    if (euroStage != null) 'euroStage': euroStage,
    'euroWon': euroWon,
    if (ballonRank != null) 'ballonRank': ballonRank,
    'goldenBoot': goldenBoot,
    'goldenBoy': goldenBoy,
  };
}

class CareerAchievement {
  const CareerAchievement(
    this.id,
    this.title,
    this.description, {
    this.legendary = false,
  });

  final String id;
  final String title;
  final String description;

  /// Ballon d'Or, kupa şampiyonlukları gibi büyük başarımlar.
  final bool legendary;
}

const careerAchievements = <CareerAchievement>[
  CareerAchievement('first_match', 'İlk Adım', 'Profesyonel ilk maçına çık.'),
  CareerAchievement('first_start', 'İlk 11', 'Bir maça ilk 11 başla.'),
  CareerAchievement('first_goal', 'İlk Gol', 'Profesyonel ilk golünü at.'),
  CareerAchievement('first_assist', 'Kilit Pas', 'İlk asistini yap.'),
  CareerAchievement('hat_trick', 'Hat-trick', 'Bir maçta 3 gol at.'),
  CareerAchievement('poker', 'Poker', 'Bir maçta 4 gol at.'),
  CareerAchievement('motm', 'Maçın Adamı', 'Bir maçta 8.5+ puan al.'),
  CareerAchievement('perfect', 'Kusursuz', 'Bir maçta 9.5+ puan al.'),
  CareerAchievement(
    'gk_wall',
    'Duvar',
    'Kaleci olarak bir maçta 6 kurtarış yap.',
  ),
  CareerAchievement('ten_goals', 'Çift Hane', 'Bir sezonda 10 gol at.'),
  CareerAchievement('twenty_goals', 'Golcü', 'Bir sezonda 20 gol at.'),
  CareerAchievement('assist_king', 'Pas Ustası', 'Bir sezonda 10 asist yap.'),
  CareerAchievement('goals50', 'Gol Makinesi', 'Kariyerinde 50 gol at.'),
  CareerAchievement('apps100', 'Asırlık', '100 resmi maça çık.'),
  CareerAchievement('season_goal', 'Hedef Tamam', 'Bir sezon hedefini tuttur.'),
  CareerAchievement('champion', 'Şampiyon', 'Ligi birinci bitir.'),
  CareerAchievement('golden_boot', 'Gol Kralı', 'Ligi gol kralı olarak bitir.'),
  CareerAchievement(
    'champion3',
    'Hanedan',
    '3 lig şampiyonluğu kazan.',
    legendary: true,
  ),
  CareerAchievement(
    'euro_debut',
    'Avrupa Gecesi',
    'Bir Avrupa kupası maçına çık.',
  ),
  CareerAchievement(
    'ucl_debut',
    'Devler Ligi',
    'Şampiyonlar Ligi\'nde forma giy.',
  ),
  CareerAchievement(
    'euro_goal',
    'Avrupa\'da İlk Gol',
    'Avrupa kupasında ilk golünü at.',
  ),
  CareerAchievement(
    'euro_knockout',
    'Eleme Turu',
    'Avrupa\'da bir eleme maçına çık.',
  ),
  CareerAchievement(
    'ucl_hattrick',
    'Yıldızlar Gecesi',
    'Şampiyonlar Ligi\'nde hat-trick yap.',
  ),
  CareerAchievement('final_goal', 'Final Golü', 'Bir Avrupa finalinde gol at.'),
  CareerAchievement(
    'uecl_winner',
    'Konferans Ligi',
    'Konferans Ligi\'ni kazan.',
    legendary: true,
  ),
  CareerAchievement(
    'uel_winner',
    'Avrupa Ligi',
    'Avrupa Ligi\'ni kazan.',
    legendary: true,
  ),
  CareerAchievement(
    'ucl_winner',
    'Kulaklı Kupa',
    'Şampiyonlar Ligi\'ni kazan.',
    legendary: true,
  ),
  CareerAchievement(
    'double',
    'Çifte Kupa',
    'Aynı sezon ligi ve bir Avrupa kupasını kazan.',
    legendary: true,
  ),
  CareerAchievement(
    'golden_boy',
    'Golden Boy',
    'Yılın en iyi genç oyuncusu (21 yaş altı) seçil.',
  ),
  CareerAchievement(
    'ballon_podium',
    'Podyum',
    'Ballon d\'Or oylamasında ilk 3\'e gir.',
  ),
  CareerAchievement(
    'ballon_dor',
    'Ballon d\'Or',
    'Ballon d\'Or\'u kazan.',
    legendary: true,
  ),
  CareerAchievement(
    'ballon_dor3',
    'Altın Çağ',
    '3 kez Ballon d\'Or kazan.',
    legendary: true,
  ),
  CareerAchievement('ovr75', 'Yükselen Yıldız', '75 OVR\'a ulaş.'),
  CareerAchievement('ovr80', 'Yıldız', '80 OVR\'a ulaş.'),
  CareerAchievement('ovr85', 'Dünya Yıldızı', '85 OVR\'a ulaş.'),
  CareerAchievement('ovr90', 'Efsane', '90 OVR\'a ulaş.', legendary: true),
];

CareerAchievement achievementById(String id) =>
    careerAchievements.firstWhere((item) => item.id == id);

/// Kariyerin tüm kalıcı durumu. Kayıt dosyası bu nesneden üretilir.
class SavedCareer {
  const SavedCareer({
    required this.profile,
    required this.offer,
    this.currentWeek = 1,
    this.season = 1,
    this.scheduleVersion = 2,
    this.trainedThisWeek = const <String>[],
    this.trainedLastWeek = const <String>[],
    this.shopState = const CareerShopState(),
    this.matchResults = const <CareerLeagueMatchResult>[],
    this.recentForm = const <double?>[],
    this.seasonStats = const PlayerSeasonStats(),
    this.seasonGoal,
    this.history = const <SeasonRecord>[],
    this.achievements = const <String>[],
    this.europe,
    this.europeStats = const PlayerSeasonStats(),
  });

  /// Eski (tek antrenman türü saklayan) alanlardan durum üretir.
  factory SavedCareer.legacy({
    required CareerProfile profile,
    required ClubOffer offer,
    int currentWeek = 1,
    int? lastTrainingWeek,
    String? lastTrainingAttribute,
    int? trainingsCompletedThisWeek,
    CareerShopState? shopState,
    List<CareerLeagueMatchResult> matchResults = const [],
    int scheduleVersion = 2,
  }) {
    final completed =
        (trainingsCompletedThisWeek ??
                (lastTrainingWeek == currentWeek ? 1 : 0))
            .clamp(0, 2);
    final attribute = lastTrainingAttribute ?? 'pace';
    return SavedCareer(
      profile: profile,
      offer: offer,
      currentWeek: currentWeek,
      scheduleVersion: scheduleVersion,
      trainedThisWeek: lastTrainingWeek == currentWeek || completed > 0
          ? List.filled(completed, attribute)
          : const [],
      trainedLastWeek:
          lastTrainingWeek == currentWeek - 1 && lastTrainingAttribute != null
          ? [lastTrainingAttribute]
          : const [],
      shopState: shopState ?? CareerShopState.initial(offer.weeklySalaryEuro),
      matchResults: matchResults,
      seasonGoal: SeasonGoal.forPosition(profile.position, profile.overall),
    );
  }

  final CareerProfile profile;
  final ClubOffer offer;
  final int currentWeek;
  final int season;

  /// 1: eski fikstür (geçiş kayıtları), 2: tam lig round-robin.
  final int scheduleVersion;
  final List<String> trainedThisWeek;
  final List<String> trainedLastWeek;
  final CareerShopState shopState;
  final List<CareerLeagueMatchResult> matchResults;

  /// Son 5 maç puanı; `null` oynamadığı maçtır.
  final List<double?> recentForm;
  final PlayerSeasonStats seasonStats;
  final SeasonGoal? seasonGoal;
  final List<SeasonRecord> history;
  final List<String> achievements;

  /// Bu sezonki Avrupa kupası (katılmıyorsa `null`).
  final EuropeCampaign? europe;

  /// Sezon istatistiklerinin yalnızca Avrupa maçlarından gelen kısmı.
  final PlayerSeasonStats europeStats;

  /// Kariyer boyunca (bu sezon dahil) toplam gol ve maç.
  int get careerGoals =>
      seasonStats.goals +
      history.fold(0, (sum, record) => sum + record.stats.goals);

  int get careerAppearances =>
      seasonStats.appearances +
      history.fold(0, (sum, record) => sum + record.stats.appearances);

  int get seasonYear => 2025 + season;
  int get trainingsCompletedThisWeek => trainedThisWeek.length.clamp(0, 2);

  int? get lastTrainingWeek => trainedThisWeek.isNotEmpty
      ? currentWeek
      : trainedLastWeek.isNotEmpty
      ? currentWeek - 1
      : null;

  String? get lastTrainingAttribute => trainedThisWeek.isNotEmpty
      ? trainedThisWeek.last
      : trainedLastWeek.isNotEmpty
      ? trainedLastWeek.last
      : null;

  SeasonGoal get activeSeasonGoal =>
      seasonGoal ?? SeasonGoal.forPosition(profile.position, profile.overall);

  /// Form puanı: son 5 maç ortalaması. Oynanmayan maç 6,2 sayılır.
  double get form => formFrom(recentForm);

  static double formFrom(List<double?> ratings) {
    if (ratings.isEmpty) return 6.5;
    final values = ratings.map((rating) => rating ?? 6.2);
    return values.reduce((a, b) => a + b) / ratings.length;
  }

  SavedCareer copyWith({
    CareerProfile? profile,
    ClubOffer? offer,
    int? currentWeek,
    int? season,
    int? scheduleVersion,
    List<String>? trainedThisWeek,
    List<String>? trainedLastWeek,
    CareerShopState? shopState,
    List<CareerLeagueMatchResult>? matchResults,
    List<double?>? recentForm,
    PlayerSeasonStats? seasonStats,
    SeasonGoal? seasonGoal,
    List<SeasonRecord>? history,
    List<String>? achievements,
    EuropeCampaign? europe,
    PlayerSeasonStats? europeStats,
  }) {
    return SavedCareer(
      profile: profile ?? this.profile,
      offer: offer ?? this.offer,
      currentWeek: currentWeek ?? this.currentWeek,
      season: season ?? this.season,
      scheduleVersion: scheduleVersion ?? this.scheduleVersion,
      trainedThisWeek: trainedThisWeek ?? this.trainedThisWeek,
      trainedLastWeek: trainedLastWeek ?? this.trainedLastWeek,
      shopState: shopState ?? this.shopState,
      matchResults: matchResults ?? this.matchResults,
      recentForm: recentForm ?? this.recentForm,
      seasonStats: seasonStats ?? this.seasonStats,
      seasonGoal: seasonGoal ?? this.seasonGoal,
      history: history ?? this.history,
      achievements: achievements ?? this.achievements,
      europe: europe ?? this.europe,
      europeStats: europeStats ?? this.europeStats,
    );
  }
}
