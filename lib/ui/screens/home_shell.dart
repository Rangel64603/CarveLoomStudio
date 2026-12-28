import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../core/app_info.dart';
import '../../l10n/app_strings.dart';
import '../theme/carveloom_theme.dart';
import '../widgets/common.dart';
import 'design_screen.dart';
import 'help_screen.dart';
import 'license_screens.dart';
import 'machine_screen.dart';
import 'privacy_screen.dart';
import 'relief_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.watch<AppController>();
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 720;
    final rail = width >= 1000;
    final navItems = _navItems(context);
    final page = switch (_index) {
      0 => const DesignScreen(),
      1 => ReliefScreen(onGoToDesign: () => _select(0)),
      2 => const MachineScreen(),
      _ => const SettingsScreen(),
    };
    final body = Column(
      children: [
        if (app.isOnTrial) _TrialBanner(app: app),
        Expanded(child: page),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: BrandTitle(compact: width < 520),
        actions: [
          ConnectionChip(
            compact: narrow || width < 900,
            onTap: () => _select(2),
          ),
          const LanguageMenu(),
          PopupMenuButton<String>(
            tooltip: s.t('more'),
            color: BrandColors.cardHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: BrandColors.border),
            ),
            onSelected: (value) => _openMenu(context, value),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'help',
                child: _menuItem(Icons.help_outline_rounded, s.t('menuHelp')),
              ),
              PopupMenuItem(
                value: 'privacy',
                child: _menuItem(
                  Icons.privacy_tip_outlined,
                  s.t('menuPrivacy'),
                ),
              ),
              PopupMenuItem(
                value: 'license',
                child: _menuItem(
                  Icons.key_rounded,
                  s.t('manageLicense'),
                ),
              ),
              PopupMenuItem(
                value: 'licenses',
                child: _menuItem(
                  Icons.description_outlined,
                  s.t('menuLicenses'),
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: rail
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  extended: width >= 1320,
                  labelType: width >= 1320
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.selected,
                  destinations: navItems
                      .map(
                        (item) => NavigationRailDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(item.selectedIcon),
                          label: Text(item.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: rail
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: navItems
                  .map(
                    (item) => NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                    ),
                  )
                  .toList(),
            ),
    );
  }

  List<({IconData icon, IconData selectedIcon, String label})> _navItems(
    BuildContext context,
  ) {
    final s = context.s;
    return [
      (
        icon: Icons.design_services_outlined,
        selectedIcon: Icons.design_services_rounded,
        label: s.t('navDesign'),
      ),
      (
        icon: Icons.view_in_ar_outlined,
        selectedIcon: Icons.view_in_ar_rounded,
        label: s.t('navRelief'),
      ),
      (
        icon: Icons.precision_manufacturing_outlined,
        selectedIcon: Icons.precision_manufacturing_rounded,
        label: s.t('navMachine'),
      ),
      (
        icon: Icons.tune_outlined,
        selectedIcon: Icons.tune_rounded,
        label: s.t('navSettings'),
      ),
    ];
  }

  Widget _menuItem(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 18, color: BrandColors.orange),
        const SizedBox(width: 10),
        Text(label),
      ],
    );
  }

  void _openMenu(BuildContext context, String value) {
    switch (value) {
      case 'help':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HelpScreen()),
        );
      case 'privacy':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
        );
      case 'license':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const LicenseScreen()),
        );
      case 'licenses':
        showLicensePage(
          context: context,
          applicationName: AppInfo.name,
          applicationVersion: AppInfo.version,
          applicationIcon: const Padding(
            padding: EdgeInsets.all(8),
            child: BrandMark(size: 54),
          ),
          applicationLegalese: AppInfo.copyright,
        );
    }
  }
}

class _TrialBanner extends StatelessWidget {
  const _TrialBanner({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF2A1B0D),
        border: Border(
          bottom: BorderSide(
            color: BrandColors.orange.withValues(alpha: 0.22),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 7, 10, 7),
      child: Row(
        children: [
          const Icon(
            Icons.hourglass_bottom_rounded,
            size: 16,
            color: BrandColors.orangeBright,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              s.t(
                'trialBanner',
                args: {'days': app.trialDaysRemaining},
              ),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: BrandColors.orangeBright,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LicenseScreen()),
            ),
            child: Text(s.t('manageLicense')),
          ),
        ],
      ),
    );
  }
}
