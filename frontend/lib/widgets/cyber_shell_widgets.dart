import 'package:material_ui/material_ui.dart';

import '../models/health_response.dart';
import '../services/auth_service.dart';
import '../theme/cyber_theme.dart';
import 'cyber_motion.dart';

class SectionHeading extends StatelessWidget {
  final String title;
  final String? indexLabel;
  final String? meta;

  const SectionHeading({
    super.key,
    required this.title,
    this.indexLabel,
    this.meta,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBoundedWidth = constraints.hasBoundedWidth;

        return Row(
          mainAxisSize: hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (indexLabel != null) ...[
              Text(
                indexLabel!,
                style: const TextStyle(
                  color: AppColors.acidLime,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 10),
            ],
            Text(title, style: CyberTextStyles.heading),
            if (hasBoundedWidth) ...[
              const SizedBox(width: 14),
              const Expanded(
                child: Divider(color: AppColors.border, thickness: 1, height: 1),
              ),
            ],
            if (meta != null) ...[
              const SizedBox(width: 12),
              Text(
                meta!.toUpperCase(),
                style: CyberTextStyles.microLabel,
              ),
            ],
          ],
        );
      },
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
    return CyberInteractiveCard(
      padding: const EdgeInsets.all(20),
      hoverBorderColor: color.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(CyberRadii.sm),
                  border: Border.all(color: color.withValues(alpha: 0.24)),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const Spacer(),
              Text(
                value,
                style: CyberTextStyles.metric.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class SecurityModuleCard extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String tag;
  final VoidCallback? onTap;

  const SecurityModuleCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.tag,
    this.onTap,
  });

  @override
  State<SecurityModuleCard> createState() => _SecurityModuleCardState();
}

class _SecurityModuleCardState extends State<SecurityModuleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final duration = CyberMotion.effective(context, CyberMotion.fast);

    return CyberInteractiveCard(
      onTap: widget.onTap,
      onHoverChanged: (value) => setState(() => _hovered = value),
      hoverBorderColor: widget.color.withValues(alpha: 0.5),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(CyberRadii.md),
                  border: Border.all(
                    color: widget.color.withValues(alpha: 0.28),
                  ),
                ),
                child: Icon(widget.icon, color: widget.color, size: 22),
              ),
              const Spacer(),
              AnimatedSlide(
                offset: _hovered ? const Offset(0.18, 0) : Offset.zero,
                duration: duration,
                curve: CyberMotion.easeOut,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 19,
                  color: _hovered ? widget.color : AppColors.textDim,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(CyberRadii.sm),
            ),
            child: Text(
              widget.tag,
              style: TextStyle(
                color: widget.color,
                fontSize: 9.5,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            widget.title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            widget.description,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12.5,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class PanelCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;

  const PanelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(CyberRadii.lg),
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
          height: 8,
          width: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.45),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(CyberRadii.pill),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            type.toUpperCase(),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
            ),
          ),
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

    if (isChecking) {
      color = AppColors.blue;
      label = 'Checking...';
    } else if (isConnected) {
      color = AppColors.emerald;
      label = 'Connected';
    } else {
      color = AppColors.red;
      label = 'Disconnected';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: CyberMotion.effective(context, CyberMotion.fast),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(CyberRadii.pill),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isChecking)
                SizedBox(
                  height: 11,
                  width: 11,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: color,
                  ),
                )
              else
                CyberPulseDot(
                  color: color,
                  size: 7,
                  active: isConnected,
                ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Refresh backend status',
          onPressed: isChecking ? null : onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 18),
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
            ? AppColors.emerald
            : AppColors.red;
    final statusText = isChecking
        ? 'Checking...'
        : isConnected
            ? 'Connected'
            : 'Disconnected';

    return PanelCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(CyberRadii.sm),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(Icons.dns_rounded, color: statusColor, size: 15),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backend Health',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'LIVE SERVICE TELEMETRY',
                      style: TextStyle(
                        color: AppColors.textDim,
                        fontSize: 9,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (isChecking)
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: SizedBox(
                    height: 14,
                    width: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: AppColors.blue,
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: isChecking ? null : onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text(
                  'Refresh',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.acidLime,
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: AppColors.border, height: 1),
          ),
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
                      pulse: isConnected && !isChecking,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _HealthMetricTile(
                      label: 'Transaction Models',
                      value: '$transactionModelsLoaded/3',
                      color: transactionModelsLoaded == 3
                          ? AppColors.acidLime
                          : AppColors.orange,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _HealthMetricTile(
                      label: 'Phishing Model',
                      value: phishingLoaded ? 'Loaded' : 'Not Loaded',
                      color: phishingLoaded ? AppColors.acidLime : AppColors.red,
                    ),
                  ),
                ],
              );
            },
          ),
          AnimatedSize(
            duration: CyberMotion.effective(context, CyberMotion.fast),
            curve: CyberMotion.easeOut,
            alignment: Alignment.topCenter,
            child: !isChecking && errorMessage != null
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(CyberRadii.sm),
                        border: Border.all(
                          color: AppColors.red.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.red,
                            size: 15,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: const TextStyle(
                                color: AppColors.red,
                                fontSize: 11.5,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _HealthMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool pulse;

  const _HealthMetricTile({
    required this.label,
    required this.value,
    required this.color,
    this.pulse = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(CyberRadii.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: CyberTextStyles.microLabel,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (pulse)
                CyberPulseDot(color: color, size: 7, active: true)
              else
                Container(
                  height: 7,
                  width: 7,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

class AccountMenuButton extends StatelessWidget {
  final AuthService? authService;
  final VoidCallback? onOpenAuth;

  const AccountMenuButton({
    super.key,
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
        borderRadius: BorderRadius.circular(CyberRadii.md),
        side: const BorderSide(color: AppColors.borderStrong),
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
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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
                  Icon(Icons.logout_rounded, size: 17, color: AppColors.red),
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
                Icon(Icons.login_rounded, size: 17, color: AppColors.acidLime),
                SizedBox(width: 10),
                Text('Sign In / Register'),
              ],
            ),
          ),
        ];
      },
      child: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          color: AppColors.card,
          shape: BoxShape.circle,
          border: Border.all(
            color: isAuthenticated
                ? AppColors.acidLime.withValues(alpha: 0.38)
                : AppColors.borderStrong,
          ),
        ),
        child: Icon(
          isAuthenticated ? Icons.verified_user_rounded : Icons.person_outline,
          size: 17,
          color: isAuthenticated ? AppColors.acidLime : AppColors.muted,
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
                Icon(icon, size: 52, color: AppColors.acidLime),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: CyberTextStyles.body,
                ),
                const SizedBox(height: 18),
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
