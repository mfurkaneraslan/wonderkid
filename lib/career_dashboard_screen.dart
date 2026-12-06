import 'dart:math';

import 'package:flutter/material.dart';

import 'career/career_profile.dart';
import 'career/career_progression.dart';
import 'career/career_save_repository.dart';
import 'career/career_shop_state.dart';
import 'career/europe.dart';
import 'career/fixture_generator.dart';
import 'career/league_progress.dart';
import 'career/offer_generator.dart';
import 'data/football_repository.dart';
import 'main.dart';
import 'match/match_simulation.dart';
import 'match/match_simulation_screen.dart';
import 'season/season_end_screen.dart';
import 'settings/settings_screen.dart';
import 'training/training_game_screen.dart';
import 'widgets/fc_player_card.dart';
import 'widgets/wk_style.dart';

part 'dashboard/common_widgets.dart';
part 'dashboard/fixture_sheets.dart';
part 'dashboard/overview_tab.dart';
part 'dashboard/shop_tab.dart';
part 'dashboard/team_tab.dart';
part 'dashboard/training_tab.dart';

class CareerDashboardScreen extends StatefulWidget {
  const CareerDashboardScreen({
    super.key,
    required this.profile,
    required this.offer,
    this.career,
    this.currentWeek = 1,
    this.lastTrainingWeek,
    this.lastTrainingAttribute,
    this.trainingsCompletedThisWeek,
    this.shopState,
    this.matchResults = const <CareerLeagueMatchResult>[],
  });

  /// Kayıttan gelen tam kariyer durumu. Verilmezse diğer alanlardan üretilir.
  final SavedCareer? career;
  final CareerProfile profile;
  final ClubOffer offer;
  final int currentWeek;
  final int? lastTrainingWeek;
  final String? lastTrainingAttribute;
  final int? trainingsCompletedThisWeek;
  final CareerShopState? shopState;
  final List<CareerLeagueMatchResult> matchResults;

  factory CareerDashboardScreen.fromCareer(SavedCareer career, {Key? key}) {
    return CareerDashboardScreen(
      key: key,
      career: career,
      profile: career.profile,
      offer: career.offer,
    );
  }

  @override
  State<CareerDashboardScreen> createState() => _CareerDashboardScreenState();
}

class _CareerDashboardScreenState extends State<CareerDashboardScreen> {
  static const _accent = WK.accent;
  int _selectedIndex = 0;
  late SavedCareer _career;
  late CareerSeasonFixture _fixture;

  @override
  void initState() {
    super.initState();
    _career =
        widget.career ??
        SavedCareer.legacy(
          profile: widget.profile,
          offer: widget.offer,
          currentWeek: widget.currentWeek,
          lastTrainingWeek: widget.lastTrainingWeek,
          lastTrainingAttribute: widget.lastTrainingAttribute,
          trainingsCompletedThisWeek: widget.trainingsCompletedThisWeek,
          shopState: widget.shopState,
          matchResults: widget.matchResults,
          // Testlerde ve eski çağrılarda kullanıcının fikstürü korunur.
          scheduleVersion: 1,
        );
    _fixture = CareerProgression.fixtureFor(_career);
  }

  CareerProfile get _profile => _career.profile;

  Future<void> _save() => CareerSaveRepository.saveCareer(_career);

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF183A29),
          content: Text(message),
        ),
      );
  }

  void _announceAchievements(List<CareerAchievement> unlocked) {
    if (unlocked.isEmpty || !mounted) return;
    _showMessage(
      'Başarım açıldı: ${unlocked.map((item) => item.title).join(', ')}',
    );
  }

  Future<void> _showFixture() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A2116),
      barrierColor: Colors.black.withValues(alpha: 0.72),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FixtureSheet(
        fixture: _fixture,
        league: _career.offer.league,
        selectedClub: _career.offer.club,
        results: _career.matchResults,
        europe: _career.europe,
      ),
    );
  }

  Future<void> _showStandings() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A2116),
      barrierColor: Colors.black.withValues(alpha: 0.72),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _StandingsSheet(
        league: _career.offer.league,
        selectedClub: _career.offer.club,
        results: _career.matchResults,
        europe: _career.europe == null
            ? null
            : EuropeSimulator(
                _career.europe!,
                seed: _career.profile.seed,
                season: _career.season,
              ),
      ),
    );
  }

  void _openMainMenu() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SettingsScreen(playingSlot: CareerSaveRepository.activeSlot),
      ),
    );
  }

  Future<void> _playNextMatch() async {
    if (CareerProgression.isSeasonComplete(_career)) {
      await _finishSeason();
      return;
    }
    if (_career.trainingsCompletedThisWeek == 0) {
      final skipTraining = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('skipTrainingDialog'),
          backgroundColor: const Color(0xFF102A1D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0x33C8FF4D)),
          ),
          icon: const Icon(
            Icons.fitness_center_rounded,
            color: Color(0xFFC8FF4D),
            size: 32,
          ),
          title: const Text(
            'ANTRENMAN YAPMADIN',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          content: const Text(
            'Bu haftaki antrenmanı atlamak mı istiyorsun?',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              key: const Key('goToTrainingButton'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('ANTRENMANA GİT'),
            ),
            FilledButton(
              key: const Key('skipTrainingButton'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFC8FF4D),
                foregroundColor: const Color(0xFF092115),
              ),
              child: const Text('ATLA VE MAÇA ÇIK'),
            ),
          ],
        ),
      );
      if (!mounted || skipTraining == null) return;
      if (!skipTraining) {
        setState(() => _selectedIndex = 1);
        return;
      }
    }

    final match = _fixture.matches[_career.currentWeek - 1];
    final dataset = await FootballRepository.load();
    if (!mounted) return;
    final career = _career;
    final simulation = CareerMatchEngine.generate(
      profile: career.profile,
      offer: career.offer,
      fixture: match,
      userClubPlayers: dataset.playersForClub(career.offer.club.id),
      opponentPlayers: dataset.playersForClub(match.opponent.id),
      form: career.form,
      season: career.season,
    );
    final result = await Navigator.of(context).push<CareerMatchSimulation>(
      MaterialPageRoute<CareerMatchSimulation>(
        builder: (_) => MatchSimulationScreen(
          profile: career.profile,
          leagueName: match.competitionName(career.offer.league.name),
          simulation: simulation,
          userClubPlayers: dataset.playersForClub(career.offer.club.id),
          opponentPlayers: dataset.playersForClub(match.opponent.id),
          impactFor: (finished) =>
              CareerProgression.applyMatch(career, finished).impact,
        ),
      ),
    );
    if (!mounted || result == null) return;
    // Aynı haftanın iki kez işlenmesini engelle.
    if (_career.currentWeek != match.slot) return;
    final outcome = CareerProgression.applyMatch(_career, result);
    setState(() {
      _career = outcome.career;
      // Eleme turları sonuçlara göre fikstüre eklenir.
      _fixture = CareerProgression.fixtureFor(outcome.career);
    });
    await _save();
    _announceAchievements(outcome.impact.unlocked);
  }

  Future<void> _finishSeason() async {
    final next = await Navigator.of(context).push<SavedCareer>(
      MaterialPageRoute<SavedCareer>(
        builder: (_) => SeasonEndScreen(career: _career),
      ),
    );
    if (!mounted || next == null) return;
    setState(() {
      _career = next;
      _fixture = CareerProgression.fixtureFor(next);
      _selectedIndex = 0;
    });
    await _save();
  }

  Set<String> get _blockedTrainingAttributes => _career.trainedLastWeek.toSet();

  Future<void> _openTraining(TrainingAttribute attribute) async {
    if (_career.trainingsCompletedThisWeek >= 2) {
      _showMessage('Bu haftaki iki antrenmanını tamamladın.');
      return;
    }
    if (_blockedTrainingAttributes.contains(attribute.name)) {
      _showMessage('Geçen haftaki antrenmanı üst üste seçemezsin.');
      return;
    }
    final currentValue = _profile.attributeValue(attribute.name);
    final statIncrease = CareerProfile.trainingIncrement(currentValue);
    final result = await Navigator.of(context).push<TrainingResult>(
      MaterialPageRoute<TrainingResult>(
        builder: (_) => TrainingGameScreen(
          attribute: attribute,
          currentStat: currentValue,
          statIncrease: statIncrease,
          playerAvatarAsset: _profile.avatarAssetPath,
        ),
      ),
    );
    if (!mounted || result == null) return;
    final updatedProfile = result.isSuccessful
        ? _profile.increaseAttribute(attribute.name)
        : _profile;
    final (updated, unlocked) = CareerProgression.checkOverallAchievements(
      _career.copyWith(
        profile: updatedProfile,
        trainedThisWeek: [..._career.trainedThisWeek, attribute.name],
      ),
    );
    setState(() => _career = updated);
    await _save();
    if (!mounted) return;
    final label = CareerProfile.longLabel(
      attribute.name,
      goalkeeper: _profile.isGoalkeeper,
    );
    final message = result.wasAbandoned
        ? 'Antrenmanı yarıda bıraktın. Bir hakkın kullanıldı.'
        : result.isSuccessful
        ? '$label özelliğin ${formatCareerAttribute(statIncrease)} puan arttı.'
        : 'Antrenman tamamlandı ancak özellik puanı kazanamadın.';
    _showMessage(message);
    _announceAchievements(unlocked);
  }

  Future<void> _buyShopItem(_ShopItem item) async {
    final shopState = _career.shopState;
    final currentLevel = shopState.levelFor(item.categoryId);
    if (item.bonus <= currentLevel) return;
    final price = item.priceFor(
      _career.offer.weeklySalaryEuro,
      currentLevel: currentLevel,
    );
    if (shopState.balanceEuro < price) {
      _showMessage('Bu ürün için bakiyen yeterli değil.');
      return;
    }

    final bonusIncrease = item.bonus - currentLevel;
    final updatedProfile = _profile.increaseAttributeBy(
      item.attribute,
      bonusIncrease.toDouble(),
    );
    final (updated, unlocked) = CareerProgression.checkOverallAchievements(
      _career.copyWith(
        profile: updatedProfile,
        shopState: shopState.purchase(
          categoryId: item.categoryId,
          level: item.bonus,
          priceEuro: price,
        ),
      ),
    );
    setState(() => _career = updated);
    await _save();
    if (!mounted) return;
    _showMessage(
      '${item.name} alındı • ${_attributeShortLabel(item.attribute)} +$bonusIncrease',
    );
    _announceAchievements(unlocked);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _OverviewTab(
        career: _career,
        fixture: _fixture,
        onOpenFixture: _showFixture,
        onOpenStandings: _showStandings,
        onOpenTraining: () => setState(() => _selectedIndex = 1),
        onOpenSettings: _openSettings,
        onOpenMainMenu: _openMainMenu,
        onPlayMatch: _playNextMatch,
        onFinishSeason: _finishSeason,
      ),
      _TrainingTab(
        profile: _profile,
        trainingsCompletedThisWeek: _career.trainingsCompletedThisWeek,
        blockedAttributes: _blockedTrainingAttributes,
        onStartTraining: _openTraining,
      ),
      _TeamTab(
        career: _career,
        onOpenFixture: _showFixture,
        onOpenStandings: _showStandings,
      ),
      _ShopTab(
        shopState: _career.shopState,
        weeklySalaryEuro: _career.offer.weeklySalaryEuro,
        onBuy: _buyShopItem,
      ),
    ];

    return Scaffold(
      key: const Key('careerDashboard'),
      backgroundColor: WK.bg,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: NavigationBar(
              height: 68,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
              backgroundColor: const Color(0xFF0C2419),
              indicatorColor: _accent,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: const [
                NavigationDestination(
                  key: Key('dashboardTab'),
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: Color(0xFF092115),
                  ),
                  label: 'Ana Sayfa',
                ),
                NavigationDestination(
                  key: Key('trainingTab'),
                  icon: Icon(Icons.fitness_center_outlined),
                  selectedIcon: Icon(
                    Icons.fitness_center_rounded,
                    color: Color(0xFF092115),
                  ),
                  label: 'Antrenman',
                ),
                NavigationDestination(
                  key: Key('teamTab'),
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(
                    Icons.groups_rounded,
                    color: Color(0xFF092115),
                  ),
                  label: 'Kariyer',
                ),
                NavigationDestination(
                  key: Key('shopTab'),
                  icon: Icon(Icons.shopping_bag_outlined),
                  selectedIcon: Icon(
                    Icons.shopping_bag_rounded,
                    color: Color(0xFF092115),
                  ),
                  label: 'Alışveriş',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
