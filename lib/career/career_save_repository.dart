import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/football_repository.dart';
import 'career_profile.dart';
import 'career_shop_state.dart';
import 'career_state.dart';
import 'europe.dart';
import 'league_progress.dart';
import 'offer_generator.dart';

export 'career_state.dart';
export 'europe.dart';

class CareerSaveRepository {
  static const slotCount = 3;
  static const _legacyStorageKey = 'wonderkid.saved_career.v1';
  static const _lastSlotKey = 'wonderkid.last_slot';
  static const currentVersion = 2;

  /// Yeni kariyer akışının ve kayıtların yazılacağı slot.
  static int activeSlot = 0;

  static String _slotKey(int slot) => 'wonderkid.career.slot$slot';

  /// Eski imza: testler ve basit çağrılar için korunur.
  static Future<void> save({
    required CareerProfile profile,
    required ClubOffer offer,
    int currentWeek = 1,
    int? lastTrainingWeek,
    String? lastTrainingAttribute,
    int trainingsCompletedThisWeek = 0,
    CareerShopState? shopState,
    List<CareerLeagueMatchResult> matchResults = const [],
  }) {
    return saveCareer(
      SavedCareer.legacy(
        profile: profile,
        offer: offer,
        currentWeek: currentWeek,
        lastTrainingWeek: lastTrainingWeek,
        lastTrainingAttribute: lastTrainingAttribute,
        trainingsCompletedThisWeek: trainingsCompletedThisWeek,
        shopState: shopState,
        matchResults: matchResults,
      ),
    );
  }

  static Future<void> saveCareer(SavedCareer career, {int? slot}) async {
    final target = slot ?? activeSlot;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_slotKey(target), jsonEncode(toJson(career)));
    await preferences.setInt(_lastSlotKey, target);
  }

  static Map<String, dynamic> toJson(SavedCareer career) => {
    'version': currentVersion,
    'economyVersion': 2,
    'profile': career.profile.toJson(),
    'progress': {
      'season': career.season,
      'currentWeek': career.currentWeek,
      'scheduleVersion': career.scheduleVersion,
      'trainedThisWeek': career.trainedThisWeek,
      'trainedLastWeek': career.trainedLastWeek,
      'recentForm': career.recentForm,
      'seasonStats': career.seasonStats.toJson(),
      'seasonGoal': career.activeSeasonGoal.toJson(),
      'history': career.history.map((record) => record.toJson()).toList(),
      'achievements': career.achievements,
      if (career.europe != null) 'europe': career.europe!.toJson(),
      'europeStats': career.europeStats.toJson(),
    },
    'shop': career.shopState.toJson(),
    'matchResults': career.matchResults
        .map((result) => result.toJson())
        .toList(),
    'offer': {
      'leagueId': career.offer.league.id,
      'clubId': career.offer.club.id,
      'competitorIds': career.offer.competitors
          .map((player) => player.id)
          .toList(growable: false),
      'role': career.offer.role,
      'contractYears': career.offer.contractYears,
      'weeklySalaryEuro': career.offer.weeklySalaryEuro,
    },
  };

  /// Son oynanan slotu (yoksa ilk dolu slotu) yükler.
  static Future<SavedCareer?> load() async {
    final preferences = await SharedPreferences.getInstance();
    await _migrateLegacy(preferences);
    final last = preferences.getInt(_lastSlotKey);
    if (last != null) {
      final career = await loadSlot(last);
      if (career != null) {
        activeSlot = last;
        return career;
      }
    }
    for (var slot = 0; slot < slotCount; slot++) {
      final career = await loadSlot(slot);
      if (career != null) {
        activeSlot = slot;
        return career;
      }
    }
    return null;
  }

  static Future<List<SavedCareer?>> loadAll() async {
    final preferences = await SharedPreferences.getInstance();
    await _migrateLegacy(preferences);
    return [for (var slot = 0; slot < slotCount; slot++) await loadSlot(slot)];
  }

  static Future<int?> firstEmptySlot() async {
    final careers = await loadAll();
    final index = careers.indexWhere((career) => career == null);
    return index == -1 ? null : index;
  }

  static Future<void> deleteSlot(int slot) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_slotKey(slot));
    if (slot == 0) await preferences.remove(_legacyStorageKey);
    if (preferences.getInt(_lastSlotKey) == slot) {
      await preferences.remove(_lastSlotKey);
    }
  }

  static Future<SavedCareer?> loadSlot(int slot) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final source = preferences.getString(_slotKey(slot));
      if (source == null) return null;
      return await fromJson(jsonDecode(source) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  static Future<void> _migrateLegacy(SharedPreferences preferences) async {
    final legacy = preferences.getString(_legacyStorageKey);
    if (legacy == null || preferences.containsKey(_slotKey(0))) return;
    await preferences.setString(_slotKey(0), legacy);
    await preferences.remove(_legacyStorageKey);
    preferences.getInt(_lastSlotKey) ??
        await preferences.setInt(_lastSlotKey, 0);
  }

  static Future<SavedCareer?> fromJson(Map<String, dynamic> json) async {
    final version = json['version'];
    if (version != 1 && version != 2) return null;

    final profile = CareerProfile.fromJson(
      json['profile'] as Map<String, dynamic>,
    );
    final progressJson = json['progress'] as Map<String, dynamic>? ?? const {};
    final offerJson = json['offer'] as Map<String, dynamic>;
    final dataset = await FootballRepository.load();
    final league = dataset.leagues.firstWhere(
      (item) => item.id == offerJson['leagueId'] as int,
    );
    final club = league.clubs.firstWhere(
      (item) => item.id == offerJson['clubId'] as int,
    );
    final competitorIds = (offerJson['competitorIds'] as List<dynamic>)
        .cast<int>()
        .toSet();
    final competitors =
        dataset.players
            .where((player) => competitorIds.contains(player.id))
            .toList(growable: false)
          ..sort((a, b) => b.overall.compareTo(a.overall));

    final offer = ClubOffer(
      club: club,
      league: league,
      competitors: competitors,
      role: offerJson['role'] as String,
      contractYears: offerJson['contractYears'] as int,
      weeklySalaryEuro: offerJson['weeklySalaryEuro'] as int,
    );
    final shopJson = json['shop'] as Map<String, dynamic>?;
    var shopState = shopJson == null
        ? CareerShopState.initial(offer.weeklySalaryEuro)
        : CareerShopState.fromJson(shopJson);
    final economyVersion = json['economyVersion'] as int? ?? 1;
    if (economyVersion < 2 &&
        shopState.categoryLevels.isEmpty &&
        shopState.balanceEuro == offer.weeklySalaryEuro * 30) {
      shopState = const CareerShopState();
    }
    final matchResults = (json['matchResults'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              CareerLeagueMatchResult.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
    final currentWeek = progressJson['currentWeek'] as int? ?? 1;

    if (version == 1) {
      final lastTrainingWeek = progressJson['lastTrainingWeek'] as int?;
      // Eski sürümde son maçtan sonra hafta ilerlemiyordu. Bu haftanın maçı
      // zaten oynandıysa sezon bitmiş sayılır.
      final weekAlreadyPlayed = matchResults.any(
        (result) =>
            result.week == currentWeek &&
            (result.homeClubId == club.id || result.awayClubId == club.id),
      );
      return SavedCareer.legacy(
        profile: profile,
        offer: offer,
        currentWeek: weekAlreadyPlayed ? currentWeek + 1 : currentWeek,
        lastTrainingWeek: lastTrainingWeek,
        lastTrainingAttribute: progressJson['lastTrainingAttribute'] as String?,
        trainingsCompletedThisWeek:
            progressJson['trainingsCompletedThisWeek'] as int?,
        shopState: shopState,
        matchResults: _dedupeResults(matchResults),
        // Sezon ortasındaki eski kayıtların fikstürü bozulmasın.
        scheduleVersion: 1,
      );
    }

    List<String> strings(String key) =>
        (progressJson[key] as List<dynamic>? ?? const []).cast<String>();
    final goalJson = progressJson['seasonGoal'] as Map<String, dynamic>?;
    return SavedCareer(
      profile: profile,
      offer: offer,
      currentWeek: currentWeek,
      season: progressJson['season'] as int? ?? 1,
      scheduleVersion: progressJson['scheduleVersion'] as int? ?? 2,
      trainedThisWeek: strings('trainedThisWeek'),
      trainedLastWeek: strings('trainedLastWeek'),
      shopState: shopState,
      matchResults: matchResults,
      recentForm: (progressJson['recentForm'] as List<dynamic>? ?? const [])
          .map((value) => (value as num?)?.toDouble())
          .toList(growable: false),
      seasonStats: progressJson['seasonStats'] == null
          ? const PlayerSeasonStats()
          : PlayerSeasonStats.fromJson(
              progressJson['seasonStats'] as Map<String, dynamic>,
            ),
      seasonGoal: goalJson == null ? null : SeasonGoal.fromJson(goalJson),
      history: (progressJson['history'] as List<dynamic>? ?? const [])
          .map((item) => SeasonRecord.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      achievements: strings('achievements'),
      europe: progressJson['europe'] == null
          ? null
          : EuropeCampaign.fromJson(
              progressJson['europe'] as Map<String, dynamic>,
            ),
      europeStats: progressJson['europeStats'] == null
          ? const PlayerSeasonStats()
          : PlayerSeasonStats.fromJson(
              progressJson['europeStats'] as Map<String, dynamic>,
            ),
    );
  }

  /// Eski sürümdeki son hafta hatası aynı haftayı birden çok kez yazmış
  /// olabilir; her hafta ve takım çifti için yalnızca ilk sonuç tutulur.
  static List<CareerLeagueMatchResult> _dedupeResults(
    List<CareerLeagueMatchResult> results,
  ) {
    final seen = <String>{};
    return [
      for (final result in results)
        if (seen.add(
          '${result.week}-${result.homeClubId}-${result.awayClubId}',
        ))
          result,
    ];
  }
}
