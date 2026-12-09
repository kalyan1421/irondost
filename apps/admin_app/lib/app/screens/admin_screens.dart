import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/section_header.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../env.dart';
import '../router.dart';

/// Today tab (`/today`) placeholder screen.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabToday)),
      body: EmptyState(
        icon: Icons.today_outlined,
        title: l10n.todayEmptyTitle,
        body: l10n.todayEmptyBody,
      ),
    );
  }
}

/// Orders tab (`/orders`) placeholder screen.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabOrders)),
      body: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: l10n.ordersEmptyTitle,
        body: l10n.ordersEmptyBody,
      ),
    );
  }
}

/// New order tab (`/new`) placeholder screen.
class NewOrderScreen extends StatelessWidget {
  const NewOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabNewOrder)),
      body: EmptyState(
        icon: Icons.add_circle_outline,
        title: l10n.newOrderEmptyTitle,
        body: l10n.newOrderEmptyBody,
      ),
    );
  }
}

/// More tab (`/more`) listing the 16 admin sections grouped by domain.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMore)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s6,
        ),
        children: [
          for (final group in MoreGroup.values) ...[
            SectionHeader(title: group.label(l10n)),
            IdListGroup(
              children: [
                for (final section in MoreSection.forGroup(group))
                  IdListRow(
                    key: ValueKey<String>('more-${section.slug}'),
                    icon: section.icon,
                    label: section.label(l10n),
                    onTap: () => context.go(section.path),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Placeholder screen for each of the 16 sections opened from More.
class MoreSectionScreen extends StatelessWidget {
  const MoreSectionScreen({super.key, required this.section});

  final MoreSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = section.label(l10n);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyState(
        icon: section.icon,
        title: l10n.placeholderEmptyTitle,
        body: l10n.placeholderEmptyBody(title),
      ),
    );
  }
}

/// Me tab (`/me`): account placeholder and current build flavor.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMe)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s6,
        ),
        children: [
          EmptyState(
            icon: Icons.person_outline,
            title: l10n.meEmptyTitle,
            body: l10n.meEmptyBody,
          ),
          SectionHeader(
            title: l10n.environmentSectionTitle,
            trailing: StatusChip(
              label: AppEnv.flavor,
              tone: AppEnv.isProd ? StatusTone.success : StatusTone.info,
            ),
          ),
        ],
      ),
    );
  }
}

/// Unwired `/sign-in` placeholder screen (G32 adds authentication and router redirects).
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInTitle)),
      body: EmptyState(
        icon: Icons.lock_outline,
        title: l10n.signInEmptyTitle,
        body: l10n.signInEmptyBody,
      ),
    );
  }
}
