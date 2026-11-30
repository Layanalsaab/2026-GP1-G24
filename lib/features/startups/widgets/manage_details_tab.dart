import 'package:flutter/material.dart';

import '../../../app_constants/founder_tools_strings.dart';
import '../../../helpers/app_session.dart';
import '../../profiles/screens/account_screen.dart';
import '../../startup_profile/screens/team_member_profile_screen.dart';
import '../../../helpers/formatters.dart';
import '../../../models/startup.dart';
import '../../../models/team_member.dart';
import '../../../shared_ui/widgets/cards/box_grid.dart';
import 'founder_ui.dart';
import 'role_tag.dart';
import 'startup_ask.dart';
import '../../../helpers/startup_finance.dart';

/// The read-only sections of a startup, in the order of the form's steps.
class ManageDetailsTab {
  ManageDetailsTab._();

  static const _notAdded = 'Not added yet';

  static String _money(int? v) =>
      v == null || v <= 0 ? '' : Formatters.sarShort(v);

  /// An amount where 0 is a real answer (revenue, burn rate, valuation).
  static String _amount(int? v) => v == null ? '' : Formatters.sarShort(v);

  static const titles = [
    'Startup Overview',
    'Startup Description',
    'Target Market',
    'Finance and Growth',
    'Startup Team',
    'Startup Ask',
  ];

  /// The read-only content of section i (0-based, the form's steps).
  static Widget sectionBody(Startup s, int i, {bool mine = true}) {
    switch (i) {
      case 0:
        return _Overview(s);
      case 1:
        return _Description(s);
      case 2:
        return _Market(s, mine: mine);
      case 3:
        return _Finance(s);
      case 4:
        return _Team(s);
      default:
        return _Ask(s);
    }
  }
}

/// A small grey label with a gold bar.
class _GoldLabel extends StatelessWidget {
  const _GoldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 12, color: AppColors.gold),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: AppText.sans(
              size: 12.5,
              weight: FontWeight.w600,
              color: AppColors.grey,
            ),
          ),
        ),
      ],
    );
  }
}

/// The answer under a [_GoldLabel], indented past its gold bar.
class _Answer extends StatelessWidget {
  const _Answer(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final empty = text.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.only(left: 11),
      child: Text(
        empty ? ManageDetailsTab._notAdded : text.trim(),
        style: AppText.sans(
          size: 14,
          height: 22,
          weight: FontWeight.w500,
          color: empty ? AppColors.hint : AppColors.ink,
        ),
      ),
    );
  }
}

/// A gold-bar label with its answer under it.
class _QA extends StatelessWidget {
  const _QA(this.label, this.answer);

  final String label;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GoldLabel(label),
          const SizedBox(height: 6),
          _Answer(answer),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview(this.s);

  final Startup s;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _QA('Startup name', s.name),
        _QA('Brief description', s.briefDescription),
        BoxGrid(
          wrap: const {'Sectors'},
          links: const {'Website'},
          items: [
            (
              s.sectorLabels.length > 1 ? 'Sectors' : 'Sector',
              s.sectorLabels.join(', '),
            ),
            ('Stage', s.stageLabel),
            ('Commerce model', s.commerceModelLabel),
            ('Headquarters', s.location.label),
            ('Founded year', s.foundedYear?.toString() ?? ''),
            ('Website', s.websiteUrl ?? ''),
          ],
        ),
      ],
    );
  }
}

class _Description extends StatelessWidget {
  const _Description(this.s);

  final Startup s;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _QA(FounderToolsStrings.problemLabel, s.problem),
        _QA(FounderToolsStrings.solutionLabel, s.solution),
        _QA(FounderToolsStrings.advantageLabel, s.advantage),
      ],
    );
  }
}

class _Market extends StatefulWidget {
  const _Market(this.s, {this.mine = true});

  final Startup s;
  final bool mine;

  @override
  State<_Market> createState() => _MarketState();
}

class _MarketState extends State<_Market> {
  bool _infoOpen = false;

  Startup get s => widget.s;
  bool get mine => widget.mine;

  @override
  Widget build(BuildContext context) {
    final size = ManageDetailsTab._money(s.marketSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _QA(FounderToolsStrings.customersLabel, s.customers),
        // The same (i) as in the add-startup form.
        Row(
          children: [
            const Flexible(child: _GoldLabel('Target market size')),
            const SizedBox(width: 2),
            InfoButton(
              open: _infoOpen,
              onTap: () => setState(() => _infoOpen = !_infoOpen),
            ),
          ],
        ),
        if (_infoOpen) ...[
          const SizedBox(height: 4),
          InfoTip(
            mine
                ? FounderToolsStrings.marketInfo
                : FounderToolsStrings.marketInfoOther,
          ),
        ],
        const SizedBox(height: 6),
        if (size.isEmpty)
          const _Answer('')
        else
          Padding(
            padding: const EdgeInsets.only(left: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  size,
                  style: AppText.sans(
                    size: 28,
                    height: 34,
                    weight: FontWeight.w700,
                    color: AppColors.greenText,
                  ),
                ),
                Text(
                  'Total yearly revenue in the target market',
                  style: AppText.sans(size: 13, color: AppColors.grey),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Finance extends StatelessWidget {
  const _Finance(this.s);

  final Startup s;

  @override
  Widget build(BuildContext context) {
    final revenue = s.expectedRevenue;
    final hasRevenue = revenue.any((v) => (v ?? 0) > 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BoxGrid(
          items: [
            (
              FounderToolsStrings.revenueNowLabel,
              ManageDetailsTab._amount(s.revenueThisYear),
            ),
            (
              FounderToolsStrings.capitalLabel,
              ManageDetailsTab._amount(s.capital),
            ),
            (
              FounderToolsStrings.burnLabel,
              ManageDetailsTab._amount(s.monthlyBurn),
            ),
            ('Runway', Runway.short(s.capital, s.monthlyBurn) ?? ''),
            (
              FounderToolsStrings.valuationLabel,
              ManageDetailsTab._amount(s.valuation),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const _GoldLabel('Expected revenue next 3 years'),
        const SizedBox(height: 6),
        if (!hasRevenue)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: _Answer(''),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: RevenueBars(
              values: [for (final v in revenue) (v ?? 0).toDouble()],
              labels: const ['Year 1', 'Year 2', 'Year 3'],
              valueLabels: [
                for (final v in revenue)
                  (v ?? 0) > 0 ? Formatters.shortMoney(v!) : '—',
              ],
            ),
          ),
        _QA(FounderToolsStrings.revenueModelTitle, s.revenueModel),
      ],
    );
  }
}

class _Ask extends StatelessWidget {
  const _Ask(this.s);

  final Startup s;

  @override
  Widget build(BuildContext context) {
    final funding = s.seeksFunding;
    final partnership = StartupAsk.partnership(s);
    final support = StartupAsk.supportSelected(s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AskRow(
          icon: AppIcons.wallet,
          title: 'Funding',
          selected: funding,
          detail: funding ? StartupAsk.fundingDetail(s) : 'Not selected',
        ),
        const SizedBox(height: 10),
        AskRow(
          icon: AppIcons.people,
          title: 'Partnership',
          selected: partnership,
          detail: partnership
              ? StartupAsk.partners(s).join(', ')
              : 'Not selected',
        ),
        const SizedBox(height: 10),
        AskRow(
          icon: AppIcons.bulb,
          title: 'Support',
          selected: support,
          detail: support ? StartupAsk.support(s).join(', ') : 'Not selected',
        ),
      ],
    );
  }
}

class _Team extends StatelessWidget {
  const _Team(this.s);

  final Startup s;

  @override
  Widget build(BuildContext context) {
    if (s.team.isEmpty) {
      return Text(
        ManageDetailsTab._notAdded,
        style: AppText.sans(size: 16, height: 24, color: AppColors.hint),
      );
    }
    final user = AppSession.instance.user;
    final me = user?.fullName.trim().toLowerCase();
    return Column(
      children: [
        for (var i = 0; i < s.team.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _MemberCard(
            member: s.team[i],
            isMe: s.team[i].uid != null
                ? s.team[i].uid == user?.uid
                : me != null && s.team[i].name.trim().toLowerCase() == me,
            startupName: s.name,
            startupId: s.id,
            ownerId: s.founderId,
          ),
        ],
      ],
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.isMe,
    this.startupName = '',
    this.startupId,
    this.ownerId,
  });

  final TeamMember member;
  final bool isMe;
  final String startupName;
  final String? startupId;

  /// The startup's owner, who gets the Founder tag.
  final String? ownerId;

  bool get _opensProfile =>
      member.isFounder || (!member.invited && member.uid != null);

  void _open(BuildContext context) {
    if (isMe) {
      OwnProfileScreen.open(context);
      return;
    }
    TeamMemberProfileScreen.open(
      context,
      member,
      startupName: startupName,
      startupId: startupId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.boxFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TileAvatar(
            initials: member.initials,
            imageData: member.photoData,
            size: 40,
            fontSize: 14,
            round: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      isMe
                          ? '${AppSession.instance.user?.fullName ?? member.name} (you)'
                          : member.name,
                      style: AppText.sans(
                        size: 16,
                        height: 20,
                        weight: FontWeight.w600,
                      ),
                    ),
                    ...teamTagsOf(member, isYou: false, ownerId: ownerId),
                  ],
                ),
                Text(
                  member.meta,
                  style: AppText.sans(
                    size: 14,
                    height: 20,
                    color: AppColors.grey,
                  ),
                ),
                if (member.contribution.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      member.contribution,
                      style: AppText.sans(
                        size: 14,
                        height: 20,
                        color: AppColors.paragraph,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!_opensProfile) return card;
    return Semantics(
      button: true,
      label: member.name,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _open(context),
        child: card,
      ),
    );
  }
}
