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

  const TravelHistorySection({
    super.key,
    required this.repository,
    required this.onOpenTicket,
  });

  @override
  State<TravelHistorySection> createState() => _TravelHistorySectionState();
}

class _TravelHistorySectionState extends State<TravelHistorySection> {
  bool _expanded = false;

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
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _metric(context, l10n.statsDistance, '${km.round()} km'),
                    _metric(context, l10n.statsHours,
                        '${minutes ~/ 60}h ${minutes % 60}m'),
                    _metric(context, l10n.statsStations, '${stations.length}'),
                  ],
                ),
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
