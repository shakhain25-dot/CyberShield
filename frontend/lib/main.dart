import 'package:material_ui/material_ui.dart';

import 'models/health_response.dart';
import 'screens/analytics_screen.dart';
import 'screens/auth/auth_flow_screen.dart';
import 'screens/phishing_detection_screen.dart';
import 'screens/scan_history_screen.dart';
import 'screens/transaction_fraud_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/scan_history_service.dart';
import 'theme/cyber_theme.dart';
import 'widgets/cyber_hero_visual.dart';
import 'widgets/cyber_motion.dart';
import 'widgets/cyber_shell_widgets.dart';

export 'theme/cyber_theme.dart';
export 'widgets/cyber_shell_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  final AuthService? authService;
  final ApiService? apiService;

  const MyApp({super.key, this.authService, this.apiService});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthService _authService;
  late final bool _ownsAuthService;

  @override
  void initState() {
    super.initState();
    _ownsAuthService = widget.authService == null;
    _authService = widget.authService ?? AuthService();
    _authService.restoreSession();
  }

  @override
  void dispose() {
    if (_ownsAuthService) {
      _authService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CyberShield AI',
      theme: buildCyberTheme(),
      home: ListenableBuilder(
        listenable: _authService,
        builder: (context, _) {
          if (_authService.isRestoring) {
            return const _AuthLoadingScreen(key: ValueKey('auth_loading'));
          }

          // Protected workspace screens are only reachable with a valid session.
          return AnimatedSwitcher(
            duration: CyberMotion.effective(context, CyberMotion.medium),
            switchInCurve: CyberMotion.easeOut,
            switchOutCurve: CyberMotion.easeInOut,
            child: _authService.isAuthenticated
                ? AppShell(
                    key: const ValueKey('app_shell'),
                    authService: _authService,
                    apiService: widget.apiService,
                  )
                : AuthFlowScreen(
                    key: const ValueKey('auth_flow'),
                    authService: _authService,
                  ),
          );
        },
      ),
    );
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 58,
              width: 58,
              decoration: BoxDecoration(
                color: AppColors.acidLime.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(CyberRadii.lg),
                border: Border.all(
                  color: AppColors.acidLime.withValues(alpha: 0.3),
                ),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: AppColors.acidLime,
                size: 30,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.acidLime,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Restoring secure session...',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItemData {
  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;

  const _NavItemData({
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.selectedIcon,
  });
}

class AppShell extends StatefulWidget {
  final AuthService? authService;
  final VoidCallback? onOpenAuth;
  final ApiService? apiService;

  const AppShell({
    super.key,
    this.authService,
    this.onOpenAuth,
    this.apiService,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final ApiService _apiService = widget.apiService ?? const ApiService();
  final ScanHistoryService _scanHistoryService = ScanHistoryService();

  int selectedIndex = 0;
  HealthResponse? _health;
  bool _isCheckingHealth = false;
  String? _healthError;

  static const List<_NavItemData> _navItems = [
    _NavItemData(
      label: 'Dashboard',
      shortLabel: 'Home',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
    ),
    _NavItemData(
      label: 'Phishing Detection',
      shortLabel: 'Phishing',
      icon: Icons.link_outlined,
      selectedIcon: Icons.link_rounded,
    ),
    _NavItemData(
      label: 'Transaction Fraud',
      shortLabel: 'Fraud',
      icon: Icons.account_balance_outlined,
      selectedIcon: Icons.account_balance_rounded,
    ),
    _NavItemData(
      label: 'Scan History',
      shortLabel: 'History',
      icon: Icons.history_outlined,
      selectedIcon: Icons.history_rounded,
    ),
    _NavItemData(
      label: 'Analytics',
      shortLabel: 'Analytics',
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkBackendHealth();
    _scanHistoryService.loadHistory();
  }

  @override
  void dispose() {
    _scanHistoryService.dispose();
    super.dispose();
  }

  void _selectPage(int index) {
    if (selectedIndex == index) return;
    setState(() => selectedIndex = index);
  }

  Future<void> _checkBackendHealth() async {
    if (_isCheckingHealth) return;

    setState(() {
      _isCheckingHealth = true;
      _healthError = null;
    });

    try {
      final response = await _apiService.getHealth();
      if (!mounted) return;
      setState(() {
        _health = response;
        _isCheckingHealth = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _health = null;
        _healthError = error.message;
        _isCheckingHealth = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _health = null;
        _healthError = 'Unable to check backend status: $error';
        _isCheckingHealth = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isDesktop)
                  _CyberSidebar(
                    items: _navItems,
                    selectedIndex: selectedIndex,
                    onSelect: _selectPage,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      _CyberTopBar(
                        title: _navItems[selectedIndex].label,
                        isDesktop: isDesktop,
                        isConnected: _health != null,
                        isChecking: _isCheckingHealth,
                        onRefreshHealth: _checkBackendHealth,
                        authService: widget.authService,
                        onOpenAuth: widget.onOpenAuth,
                      ),
                      Expanded(
                        child: CyberAnimatedTabStack(
                          activeIndex: selectedIndex,
                          children: [
                            DashboardScreen(
                              health: _health,
                              isCheckingHealth: _isCheckingHealth,
                              healthError: _healthError,
                              onRefreshHealth: _checkBackendHealth,
                              onNavigate: _selectPage,
                            ),
                            PhishingDetectionScreen(
                              apiService: _apiService,
                              historyService: _scanHistoryService,
                            ),
                            TransactionFraudScreen(
                              apiService: _apiService,
                              historyService: _scanHistoryService,
                            ),
                            ScanHistoryScreen(
                              historyService: _scanHistoryService,
                            ),
                            AnalyticsScreen(
                              historyService: _scanHistoryService,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: isDesktop
              ? null
              : Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: NavigationBar(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: _selectPage,
                    destinations: _navItems
                        .map(
                          (item) => NavigationDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: item.shortLabel,
                          ),
                        )
                        .toList(),
                  ),
                ),
        );
      },
    );
  }
}

class _CyberSidebar extends StatelessWidget {
  final List<_NavItemData> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _CyberSidebar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 256,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
            child: Row(
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: AppColors.acidLime.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(CyberRadii.md),
                    border: Border.all(
                      color: AppColors.acidLime.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: AppColors.acidLime,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CyberShield AI',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'BANKING SECURITY',
                        style: TextStyle(
                          fontSize: 8.5,
                          color: AppColors.textDim,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.border, height: 1),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(
              'WORKSPACE',
              style: CyberTextStyles.microLabel,
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                return _SidebarNavTile(
                  item: items[index],
                  selected: selectedIndex == index,
                  onTap: () => onSelect(index),
                );
              },
            ),
          ),
          const Divider(color: AppColors.border, height: 1),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Text(
              'ACADEMIC PROJECT\nAI-POWERED BANKING SECURITY',
              textAlign: TextAlign.left,
              style: TextStyle(
                color: AppColors.textDim,
                fontSize: 8.5,
                height: 1.7,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavTile extends StatefulWidget {
  final _NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_SidebarNavTile> createState() => _SidebarNavTileState();
}

class _SidebarNavTileState extends State<_SidebarNavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final duration = CyberMotion.effective(context, CyberMotion.fast);
    final selected = widget.selected;

    final bgColor = selected
        ? AppColors.acidLime.withValues(alpha: 0.1)
        : _hovered
            ? AppColors.cardElevated
            : Colors.transparent;

    final fgColor = selected
        ? AppColors.acidLime
        : _hovered
            ? AppColors.textPrimary
            : AppColors.muted;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: CyberMotion.easeOut,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(CyberRadii.md),
            border: Border.all(
              color: selected
                  ? AppColors.acidLime.withValues(alpha: 0.24)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              // Animated left rail pill indicator
              AnimatedContainer(
                duration: duration,
                curve: CyberMotion.easeOut,
                width: 3,
                height: selected ? 18 : 0,
                decoration: BoxDecoration(
                  color: AppColors.acidLime,
                  borderRadius: BorderRadius.circular(CyberRadii.pill),
                ),
              ),
              AnimatedContainer(
                duration: duration,
                width: selected ? 10 : 6,
              ),
              Icon(
                selected ? widget.item.selectedIcon : widget.item.icon,
                color: fgColor,
                size: 19,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: CyberMotion.easeOut,
                  style: TextStyle(
                    color: fgColor,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                  child: Text(
                    widget.item.label,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CyberTopBar extends StatelessWidget {
  final String title;
  final bool isDesktop;
  final bool isConnected;
  final bool isChecking;
  final VoidCallback onRefreshHealth;
  final AuthService? authService;
  final VoidCallback? onOpenAuth;

  const _CyberTopBar({
    required this.title,
    required this.isDesktop,
    required this.isConnected,
    required this.isChecking,
    required this.onRefreshHealth,
    required this.authService,
    required this.onOpenAuth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          if (!isDesktop) ...[
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                color: AppColors.acidLime.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(CyberRadii.sm),
                border: Border.all(
                  color: AppColors.acidLime.withValues(alpha: 0.28),
                ),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: AppColors.acidLime,
                size: 17,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isDesktop)
                  const Text(
                    'CYBERSHIELD AI',
                    style: TextStyle(
                      color: AppColors.textDim,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.25,
                  ),
                ),
              ],
            ),
          ),
          BackendStatusBadge(
            isConnected: isConnected,
            isChecking: isChecking,
            onRefresh: onRefreshHealth,
          ),
          const SizedBox(width: 10),
          AccountMenuButton(
            authService: authService,
            onOpenAuth: onOpenAuth,
          ),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  final HealthResponse? health;
  final bool isCheckingHealth;
  final String? healthError;
  final VoidCallback onRefreshHealth;
  final ValueChanged<int>? onNavigate;

  const DashboardScreen({
    super.key,
    required this.health,
    required this.isCheckingHealth,
    required this.healthError,
    required this.onRefreshHealth,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1220),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CyberStaggeredEntrance(
                    index: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SECURITY COMMAND  /  OVERVIEW',
                          style: CyberTextStyles.eyebrow,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Banking Security Intelligence',
                          style: isWide
                              ? CyberTextStyles.display
                              : CyberTextStyles.displayCompact,
                        ),
                        const SizedBox(height: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: const Text(
                            'AI-powered detection of phishing attacks and suspicious banking transactions.',
                            style: CyberTextStyles.body,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  CyberStaggeredEntrance(
                    index: 1,
                    child: CyberHeroBanner(
                      onOpenPhishing:
                          onNavigate != null ? () => onNavigate!(1) : null,
                      onOpenFraud:
                          onNavigate != null ? () => onNavigate!(2) : null,
                    ),
                  ),
                  const SizedBox(height: 26),
                  CyberStaggeredEntrance(
                    index: 2,
                    child: BackendHealthPanel(
                      health: health,
                      isChecking: isCheckingHealth,
                      errorMessage: healthError,
                      onRefresh: onRefreshHealth,
                    ),
                  ),
                  const SizedBox(height: 32),
                  const CyberStaggeredEntrance(
                    index: 3,
                    child: SectionHeading(
                      indexLabel: '01',
                      title: 'System Overview',
                      meta: 'Active Stack',
                    ),
                  ),
                  const SizedBox(height: 16),
                  CyberStaggeredEntrance(
                    index: 4,
                    child: LayoutBuilder(
                      builder: (context, inner) {
                        final count = inner.maxWidth > 720 ? 3 : 1;
                        final width =
                            (inner.maxWidth - (count - 1) * 14) / count;

                        return Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: [
                            SizedBox(
                              width: width,
                              child: const StatCard(
                                title: 'Security Modules',
                                value: '02',
                                subtitle: 'Phishing & Transaction',
                                icon: Icons.security_rounded,
                                color: AppColors.acidLime,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: const StatCard(
                                title: 'Transaction Models',
                                value: '03',
                                subtitle: 'DT, Random Forest, XGBoost',
                                icon: Icons.memory_rounded,
                                color: AppColors.blue,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: const StatCard(
                                title: 'Deep Learning Models',
                                value: '01',
                                subtitle: 'Phishing CNN',
                                icon: Icons.psychology_rounded,
                                color: AppColors.orange,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 34),
                  const CyberStaggeredEntrance(
                    index: 5,
                    child: SectionHeading(
                      indexLabel: '02',
                      title: 'Security Modules',
                      meta: 'Interactive',
                    ),
                  ),
                  const SizedBox(height: 16),
                  CyberStaggeredEntrance(
                    index: 6,
                    child: LayoutBuilder(
                      builder: (context, inner) {
                        final count = inner.maxWidth > 750 ? 2 : 1;
                        final width =
                            (inner.maxWidth - (count - 1) * 16) / count;

                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            SizedBox(
                              width: width,
                              child: SecurityModuleCard(
                                title: 'Phishing Detection',
                                description:
                                    'Analyze suspicious URLs and identify potential phishing websites using a CNN model.',
                                icon: Icons.link_rounded,
                                color: AppColors.acidLime,
                                tag: 'DEEP LEARNING',
                                onTap: onNavigate != null
                                    ? () => onNavigate!(1)
                                    : null,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: SecurityModuleCard(
                                title: 'Transaction Fraud Detection',
                                description:
                                    'Evaluate banking transactions using Decision Tree, Random Forest and XGBoost.',
                                icon: Icons.account_balance_rounded,
                                color: AppColors.orange,
                                tag: 'MACHINE LEARNING',
                                onTap: onNavigate != null
                                    ? () => onNavigate!(2)
                                    : null,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 34),
                  const CyberStaggeredEntrance(
                    index: 7,
                    child: SectionHeading(
                      indexLabel: '03',
                      title: 'AI Model Architecture',
                      meta: '04 Models',
                    ),
                  ),
                  const SizedBox(height: 16),
                  const CyberStaggeredEntrance(
                    index: 8,
                    child: PanelCard(
                      child: Column(
                        children: [
                          ModelRow(
                            name: 'Phishing CNN',
                            type: 'Deep Learning',
                            color: AppColors.blue,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Divider(color: AppColors.border, height: 1),
                          ),
                          ModelRow(
                            name: 'Decision Tree',
                            type: 'Machine Learning',
                            color: AppColors.acidLime,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Divider(color: AppColors.border, height: 1),
                          ),
                          ModelRow(
                            name: 'Random Forest',
                            type: 'Machine Learning',
                            color: AppColors.acidLime,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Divider(color: AppColors.border, height: 1),
                          ),
                          ModelRow(
                            name: 'XGBoost',
                            type: 'Machine Learning',
                            color: AppColors.acidLime,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const CyberStaggeredEntrance(
                    index: 9,
                    child: PanelCard(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.orange,
                            size: 19,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Academic prototype: Model predictions are risk indicators and are not a replacement for professional banking security systems.',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                                height: 1.55,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Center(
                    child: Text(
                      'CYBERSHIELD AI  •  ACADEMIC PROJECT',
                      style: CyberTextStyles.microLabel,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
