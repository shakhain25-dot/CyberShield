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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class AppColors {
  static const background = Color(0xFF081321);
  static const surface = Color(0xFF101F31);
  static const card = Color(0xFF14263A);
  static const green = Color(0xFF16C784);
  static const blue = Color(0xFF42A5F5);
  static const orange = Color(0xFFFFB74D);
  static const red = Color(0xFFEF5350);
  static const muted = Color(0xFF91A2B7);
  static const border = Color(0xFF263A50);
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
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.green,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Roboto',
      ),
      home: ListenableBuilder(
        listenable: _authService,
        builder: (context, _) {
          if (_authService.isRestoring) {
            return const _AuthLoadingScreen(key: ValueKey('auth_loading'));
          }

          // Protected workspace screens are only reachable with a valid session.
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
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
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_rounded, color: AppColors.green, size: 44),
            SizedBox(height: 18),
            SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.green,
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Restoring secure session...',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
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

  final List<String> pageTitles = const [
    'Dashboard',
    'Phishing Detection',
    'Transaction Fraud',
    'Scan History',
    'Analytics',
  ];

  final List<IconData> pageIcons = const [
    Icons.dashboard_rounded,
    Icons.link_rounded,
    Icons.account_balance_rounded,
    Icons.history_rounded,
    Icons.analytics_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        return Scaffold(
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isDesktop)
                  Container(
                    width: 250,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(
                        right: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(20, 28, 20, 25),
                          child: Row(
                            children: [
                              Icon(
                                Icons.shield_rounded,
                                color: AppColors.green,
                                size: 34,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'CyberShield AI',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'BANKING SECURITY',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: AppColors.muted,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: NavigationRail(
                            backgroundColor: AppColors.surface,
                            extended: true,
                            minExtendedWidth: 250,
                            selectedIndex: selectedIndex,
                            onDestinationSelected: (index) {
                              setState(() => selectedIndex = index);
                            },
                            indicatorColor: AppColors.green.withValues(
                              alpha: 0.15,
                            ),
                            selectedIconTheme: const IconThemeData(
                              color: AppColors.green,
                            ),
                            selectedLabelTextStyle: const TextStyle(
                              color: AppColors.green,
                              fontWeight: FontWeight.bold,
                            ),
                            unselectedIconTheme: const IconThemeData(
                              color: AppColors.muted,
                            ),
                            unselectedLabelTextStyle: const TextStyle(
                              color: AppColors.muted,
                            ),
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.dashboard_outlined),
                                selectedIcon: Icon(Icons.dashboard_rounded),
                                label: Text('Dashboard'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.link_outlined),
                                selectedIcon: Icon(Icons.link_rounded),
                                label: Text('Phishing Detection'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.account_balance_outlined),
                                selectedIcon: Icon(
                                  Icons.account_balance_rounded,
                                ),
                                label: Text('Transaction Fraud'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.history_outlined),
                                selectedIcon: Icon(Icons.history_rounded),
                                label: Text('Scan History'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.analytics_outlined),
                                selectedIcon: Icon(Icons.analytics_rounded),
                                label: Text('Analytics'),
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                            'ACADEMIC PROJECT\nAI-POWERED BANKING SECURITY',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 9,
                              height: 1.7,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 68,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            bottom: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (!isDesktop)
                              const Icon(
                                Icons.shield_rounded,
                                color: AppColors.green,
                                size: 28,
                              ),
                            if (!isDesktop) const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                pageTitles[selectedIndex],
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            BackendStatusBadge(
                              isConnected: _health != null,
                              isChecking: _isCheckingHealth,
                              onRefresh: _checkBackendHealth,
                            ),
                            const SizedBox(width: 15),
                            _AccountMenuButton(
                              authService: widget.authService,
                              onOpenAuth: widget.onOpenAuth,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: IndexedStack(
                          index: selectedIndex,
                          children: [
                            DashboardScreen(
                              health: _health,
                              isCheckingHealth: _isCheckingHealth,
                              healthError: _healthError,
                              onRefreshHealth: _checkBackendHealth,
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
              : NavigationBar(
                  backgroundColor: AppColors.surface,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => selectedIndex = index);
                  },
                  indicatorColor: AppColors.green.withValues(alpha: 0.15),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard_rounded),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.link_outlined),
                      selectedIcon: Icon(Icons.link_rounded),
                      label: 'Phishing',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.account_balance_outlined),
                      selectedIcon: Icon(Icons.account_balance_rounded),
                      label: 'Fraud',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(Icons.history_rounded),
                      label: 'History',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.analytics_outlined),
                      selectedIcon: Icon(Icons.analytics_rounded),
                      label: 'Analytics',
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class DashboardScreen extends StatelessWidget {
  final HealthResponse? health;
  final bool isCheckingHealth;
  final String? healthError;
  final VoidCallback onRefreshHealth;

  const DashboardScreen({
    super.key,
    required this.health,
    required this.isCheckingHealth,
    required this.healthError,
    required this.onRefreshHealth,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1250),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome to CyberShield AI',
                style: TextStyle(color: AppColors.muted, fontSize: 14),
              ),
              const SizedBox(height: 8),
              const Text(
                'Banking Security Intelligence',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'AI-powered detection of phishing attacks and suspicious banking transactions.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF123B3B), Color(0xFF14263A)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.green.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      color: AppColors.green,
                      size: 42,
                    ),
                    SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Intelligent Threat Protection',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 7),
                          Text(
                            'Analyze URLs and banking transactions with machine learning and deep learning models.',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              BackendHealthPanel(
                health: health,
                isChecking: isCheckingHealth,
                errorMessage: healthError,
                onRefresh: onRefreshHealth,
              ),
              const SizedBox(height: 28),
              const SectionHeading(title: 'System Overview'),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final count = constraints.maxWidth > 700 ? 3 : 1;
                  final width =
                      (constraints.maxWidth - (count - 1) * 14) / count;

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
                          color: AppColors.green,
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
              const SizedBox(height: 30),
              const SectionHeading(title: 'Security Modules'),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final count = constraints.maxWidth > 750 ? 2 : 1;
                  final width =
                      (constraints.maxWidth - (count - 1) * 16) / count;

                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: width,
                        child: const SecurityModuleCard(
                          title: 'Phishing Detection',
                          description: 'Analyze suspicious URLs and identify potential phishing websites using a CNN model.',
                          icon: Icons.link_rounded,
                          color: AppColors.blue,
                          tag: 'DEEP LEARNING',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: const SecurityModuleCard(
                          title: 'Transaction Fraud Detection',
                          description: 'Evaluate banking transactions using Decision Tree, Random Forest and XGBoost.',
                          icon: Icons.account_balance_rounded,
                          color: AppColors.orange,
                          tag: 'MACHINE LEARNING',
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 30),
              const SectionHeading(title: 'AI Model Architecture'),
              const SizedBox(height: 14),
              const PanelCard(
                child: Column(
                  children: [
                    ModelRow(
                      name: 'Phishing CNN',
                      type: 'Deep Learning',
                      color: AppColors.blue,
                    ),
                    Divider(color: AppColors.border, height: 25),
                    ModelRow(
                      name: 'Decision Tree',
                      type: 'Machine Learning',
                      color: AppColors.green,
                    ),
                    Divider(color: AppColors.border, height: 25),
                    ModelRow(
                      name: 'Random Forest',
                      type: 'Machine Learning',
                      color: AppColors.green,
                    ),
                    Divider(color: AppColors.border, height: 25),
                    ModelRow(
                      name: 'XGBoost',
                      type: 'Machine Learning',
                      color: AppColors.green,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const PanelCard(
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.orange, size: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Academic prototype: Model predictions are risk indicators and are not a replacement for professional banking security systems.',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Center(
                child: Text(
                  'CyberShield AI  •  Academic Project',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  final String title;

  const SectionHeading({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class SecurityModuleCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String tag;

  const SecurityModuleCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.tag,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_rounded, color: AppColors.muted),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            tag,
            style: TextStyle(
              color: color,
              fontSize: 9,
              letterSpacing: 1.3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class PanelCard extends StatelessWidget {
  final Widget child;

  const PanelCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class ModelRow extends StatelessWidget {
  final String name;
  final String type;
  final Color color;

  const ModelRow({
    super.key,
    required this.name,
    required this.type,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 9,
          width: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          type,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    );
  }
}

class BackendStatusBadge extends StatelessWidget {
  final bool isConnected;
  final bool isChecking;
  final VoidCallback onRefresh;

  const BackendStatusBadge({
    super.key,
    required this.isConnected,
    required this.isChecking,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    final IconData icon;

    if (isChecking) {
      color = AppColors.blue;
      label = 'Checking...';
      icon = Icons.sync_rounded;
    } else if (isConnected) {
      color = AppColors.green;
      label = 'Connected';
      icon = Icons.check_circle_outline_rounded;
    } else {
      color = AppColors.red;
      label = 'Disconnected';
      icon = Icons.error_outline_rounded;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isChecking)
                SizedBox(
                  height: 13,
                  width: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              else
                Icon(icon, color: color, size: 15),
              const SizedBox(width: 7),
              Text(label, style: TextStyle(color: color, fontSize: 11)),
            ],
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Refresh backend status',
          onPressed: isChecking ? null : onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 20),
          color: AppColors.muted,
          disabledColor: AppColors.border,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class BackendHealthPanel extends StatelessWidget {
  final HealthResponse? health;
  final bool isChecking;
  final String? errorMessage;
  final VoidCallback onRefresh;

  const BackendHealthPanel({
    super.key,
    required this.health,
    required this.isChecking,
    required this.errorMessage,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isConnected = health != null;
    final transactionModelsLoaded = health?.transactionModelsLoaded ?? 0;
    final phishingLoaded = health?.phishingModelLoaded ?? false;

    final statusColor = isChecking
        ? AppColors.blue
        : isConnected
        ? AppColors.green
        : AppColors.red;
    final statusText = isChecking
        ? 'Checking...'
        : isConnected
        ? 'Connected'
        : 'Disconnected';

    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.dns_rounded, color: statusColor, size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Backend Health',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              if (isChecking)
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.blue,
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: isChecking ? null : onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Refresh', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.green,
                  disabledForegroundColor: AppColors.muted,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth > 600 ? 3 : 1;
              final width = (constraints.maxWidth - (count - 1) * 12) / count;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _HealthMetricTile(
                      label: 'Backend Status',
                      value: statusText,
                      color: statusColor,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _HealthMetricTile(
                      label: 'Transaction Models',
                      value: '$transactionModelsLoaded/3',
                      color: transactionModelsLoaded == 3
                          ? AppColors.green
                          : AppColors.orange,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _HealthMetricTile(
                      label: 'Phishing Model',
                      value: phishingLoaded ? 'Loaded' : 'Not Loaded',
                      color: phishingLoaded ? AppColors.green : AppColors.red,
                    ),
                  ),
                ],
              );
            },
          ),
          if (!isChecking && errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              errorMessage!,
              style: const TextStyle(
                color: AppColors.red,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HealthMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HealthMetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                height: 8,
                width: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountMenuButton extends StatelessWidget {
  final AuthService? authService;
  final VoidCallback? onOpenAuth;

  const _AccountMenuButton({
    required this.authService,
    required this.onOpenAuth,
  });

  @override
  Widget build(BuildContext context) {
    final user = authService?.currentUser;
    final isAuthenticated = authService?.isAuthenticated ?? false;

    return PopupMenuButton<String>(
      tooltip: isAuthenticated ? 'Account & Logout' : 'Sign In',
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      onSelected: (value) async {
        if (value == 'logout') {
          await authService?.logout();
          onOpenAuth?.call();
        } else if (value == 'signin') {
          onOpenAuth?.call();
        }
      },
      itemBuilder: (context) {
        if (isAuthenticated && user != null) {
          return [
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem<String>(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, size: 18, color: AppColors.red),
                  SizedBox(width: 10),
                  Text('Logout', style: TextStyle(color: AppColors.red)),
                ],
              ),
            ),
          ];
        }

        return const [
          PopupMenuItem<String>(
            enabled: false,
            child: Text(
              'Not signed in (Auth Pending)',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          PopupMenuDivider(),
          PopupMenuItem<String>(
            value: 'signin',
            child: Row(
              children: [
                Icon(Icons.login_rounded, size: 18, color: AppColors.green),
                SizedBox(width: 10),
                Text('Sign In / Register'),
              ],
            ),
          ),
        ];
      },
      child: CircleAvatar(
        radius: 17,
        backgroundColor: AppColors.card,
        child: Icon(
          isAuthenticated ? Icons.verified_user_rounded : Icons.person_outline,
          size: 19,
          color: AppColors.green,
        ),
      ),
    );
  }
}

class ModulePlaceholder extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;

  const ModulePlaceholder({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: PanelCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 55, color: AppColors.green),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Module implementation is the next development step.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.orange, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
