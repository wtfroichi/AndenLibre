import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/station_coordinates.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_container.dart';
import '../../l10n/app_localizations.dart';
import '../../models/ticket_model.dart';
import '../../services/ticket_repository.dart';

class TravelHistorySection extends StatefulWidget {
  final TicketRepository repository;
  final ValueChanged<TicketModel> onOpenTicket;
  final VoidCallback? onOpenPastTrips;
  final bool compact;
  final bool initialExpanded;

  const TravelHistorySection({
    super.key,
    required this.repository,
    required this.onOpenTicket,
    this.onOpenPastTrips,
    this.compact = false,
    this.initialExpanded = false,
  });

  @override
  State<TravelHistorySection> createState() => _TravelHistorySectionState();
}

class _TravelHistorySectionState extends State<TravelHistorySection> {
  late bool _expanded = widget.initialExpanded;
  int _recapTab = 0;

  double _distance(TicketModel ticket) {
    final from = stationCoordinatesByCode[ticket.originCode];
    final to = stationCoordinatesByCode[ticket.destinationCode];
    if (from == null || to == null) return 0;
    const radius = 6371.0;
    final dLat = (to.latitude - from.latitude) * math.pi / 180;
    final dLon = (to.longitude - from.longitude) * math.pi / 180;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(from.latitude * math.pi / 180) *
            math.cos(to.latitude * math.pi / 180) *
            math.pow(math.sin(dLon / 2), 2);
    return radius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;

    return ValueListenableBuilder<List<TicketModel>>(
      valueListenable: widget.repository.ticketsListenable,
      builder: (context, allTickets, _) {
        final now = DateTime.now();
        final past = allTickets
            .where((ticket) => ticket.arrivalTime.isBefore(now))
            .toList()
          ..sort((a, b) => b.departureTime.compareTo(a.departureTime));
        final km =
            past.fold<double>(0, (sum, ticket) => sum + _distance(ticket));
        final minutes = past.fold<int>(
            0, (sum, ticket) => sum + ticket.travelDuration.inMinutes);
        final stations = past
            .expand((ticket) => [ticket.originCode, ticket.destinationCode])
            .where((code) => code.isNotEmpty)
            .toSet();

        if (widget.compact) {
          return InkWell(
            onTap: widget.onOpenPastTrips,
            borderRadius: BorderRadius.circular(20),
            child: GlassContainer(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              borderRadius: 20,
              child: Row(
                children: [
                  const Icon(Icons.history, color: AppTheme.adifTeal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.statsTitle,
                            style: textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text('${past.length} · ${l10n.statsTrips}',
                            style: textTheme.bodySmall
                                ?.copyWith(color: secondary)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded),
                ],
              ),
            ),
          );
        }

        return GlassContainer(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          borderRadius: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.history, color: AppTheme.adifTeal),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.statsTitle,
                                style: textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            Text('${past.length} · ${l10n.statsTrips}',
                                style: textTheme.bodySmall
                                    ?.copyWith(color: secondary)),
                          ],
                        ),
                      ),
                      Icon(
                        _expanded ? Icons.expand_less : Icons.expand_more,
                        color: secondary,
                      ),
                    ],
                  ),
                ),
              ),
              if (_expanded) ...[
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Resumo')),
                    ButtonSegment(value: 1, label: Text('Rutas')),
                    ButtonSegment(value: 2, label: Text('Trens')),
                  ],
                  selected: {_recapTab},
                  onSelectionChanged: (value) =>
                      setState(() => _recapTab = value.first),
                ),
                const SizedBox(height: 10),
                if (_recapTab == 0)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _metric(context, l10n.statsDistance, '${km.round()} km'),
                      _metric(context, l10n.statsHours,
                          '${minutes ~/ 60}h ${minutes % 60}m'),
                      _metric(
                          context, l10n.statsStations, '${stations.length}'),
                      _metric(context, l10n.statsTrips, '${past.length}'),
                    ],
                  ),
                if (_recapTab == 1) _stationAndCorridorBreakdown(context, past),
                if (_recapTab == 2) _operatorAndSeriesBreakdown(context, past),
                const SizedBox(height: 8),
                if (past.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(l10n.historyEmpty,
                        style:
                            textTheme.bodyMedium?.copyWith(color: secondary)),
                  )
                else
                  for (final ticket in past.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text('${ticket.origin} → ${ticket.destination}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: onSurface)),
                      subtitle: Text(_dateLabel(ticket.departureTime),
                          style: TextStyle(color: secondary)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => widget.onOpenTicket(ticket),
                    ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _stationAndCorridorBreakdown(
    BuildContext context,
    List<TicketModel> past,
  ) {
    final stationCounts = <String, int>{};
    final corridorCounts = <String, int>{};
    for (final ticket in past) {
      for (final station in [
        ticket.origin,
        ticket.destination,
      ]) {
        stationCounts[station] = (stationCounts[station] ?? 0) + 1;
      }
      final corridor = '${ticket.origin} → ${ticket.destination}';
      corridorCounts[corridor] = (corridorCounts[corridor] ?? 0) + 1;
    }
    final stations = stationCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final corridors = corridorCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Estacións máis visitadas',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        for (final entry in stations.take(5))
          Text('${entry.key} · ${entry.value}',
              style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 10),
        Text('Corredores principais',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        for (final entry in corridors.take(5))
          Text('${entry.key} · ${entry.value}',
              style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _operatorAndSeriesBreakdown(
    BuildContext context,
    List<TicketModel> past,
  ) {
    final operatorCounts = <String, int>{};
    final seriesCounts = <String, int>{};
    for (final ticket in past) {
      final operatorName = ticket.operator.name.toUpperCase();
      operatorCounts[operatorName] = (operatorCounts[operatorName] ?? 0) + 1;
      final series = ticket.trainSeries?.trim();
      if (series != null && series.isNotEmpty) {
        seriesCounts[series] = (seriesCounts[series] ?? 0) + 1;
      }
    }
    final operators = operatorCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final series = seriesCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Operadores', style: Theme.of(context).textTheme.titleSmall),
        for (final entry in operators.take(5))
          Text('${entry.key} · ${entry.value}',
              style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 10),
        Text('Series', style: Theme.of(context).textTheme.titleSmall),
        for (final entry in series.take(5))
          Text('${entry.key} · ${entry.value}',
              style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _metric(BuildContext context, String label, String value) => Container(
        constraints: const BoxConstraints(minWidth: 82),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: Theme.of(context).textTheme.titleSmall),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ]),
      );

  String _dateLabel(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}
