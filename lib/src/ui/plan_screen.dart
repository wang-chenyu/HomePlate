import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/portion_engine.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'event_detail_screen.dart';

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  int _segment = 0; // 0 = Week / To Cook, 1 = Events

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                label: Text('Meals & To Cook'),
                icon: Icon(Icons.calendar_today_outlined),
              ),
              ButtonSegment(
                value: 1,
                label: Text('Events'),
                icon: Icon(Icons.celebration_outlined),
              ),
            ],
            selected: {_segment},
            onSelectionChanged: (s) => setState(() => _segment = s.first),
          ),
        ),
        Expanded(
          child: _segment == 0
              ? _MealsView(state: state, notifier: notifier)
              : _EventsView(state: state, notifier: notifier),
        ),
      ],
    );
  }
}

class _MealsView extends StatelessWidget {
  const _MealsView({required this.state, required this.notifier});

  final AppState state;
  final AppStateNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final planned = state.planEntries.where((e) => e.date != null).toList();
    final toCook = state.planEntries.where((e) => e.date == null).toList();
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      children: [
        Text(
          'Scheduled Meals (${planned.length})',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (planned.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No meals scheduled yet.'),
            ),
          )
        else
          for (final entry in planned)
            _PlanEntryCard(entry: entry, state: state, notifier: notifier),
        const SizedBox(height: 16),
        Text(
          'To Cook List (${toCook.length})',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (toCook.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Add dishes from Recipes to keep a quick To Cook list.'),
            ),
          )
        else
          for (final entry in toCook)
            _PlanEntryCard(entry: entry, state: state, notifier: notifier),
      ],
    );
  }
}

class _PlanEntryCard extends StatelessWidget {
  const _PlanEntryCard({
    required this.entry,
    required this.state,
    required this.notifier,
  });

  final PlanEntry entry;
  final AppState state;
  final AppStateNotifier notifier;

  String _formatPlanDate(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final dish = state.dishesById[entry.dishId];
    if (dish == null) return const SizedBox.shrink();

    final subtitle = [
      if (entry.date != null) _formatPlanDate(entry.date!),
      if (entry.mealSlot != null) entry.mealSlot!,
      entry.course.label,
      '${entry.servings.toStringAsFixed(entry.servings == entry.servings.roundToDouble() ? 0 : 1)} srv',
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Checkbox(
          value: entry.isDone,
          onChanged: (_) => notifier.togglePlanDone(entry.id),
        ),
        title: Text(
          dish.name,
          style: TextStyle(
            decoration: entry.isDone ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => notifier.removePlanEntry(entry.id),
        ),
      ),
    );
  }
}

class _EventsView extends StatelessWidget {
  const _EventsView({required this.state, required this.notifier});

  final AppState state;
  final AppStateNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final upcoming = state.events
        .where((e) => !e.serveAt.isBefore(now))
        .toList()
      ..sort((a, b) => a.serveAt.compareTo(b.serveAt));
    final past = state.events
        .where((e) => e.serveAt.isBefore(now))
        .toList()
      ..sort((a, b) => b.serveAt.compareTo(a.serveAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      children: [
        FilledButton.icon(
          onPressed: () => _showNewEventSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('New Event'),
        ),
        const SizedBox(height: 16),
        Text(
          'Upcoming Events (${upcoming.length})',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No upcoming events. Create one or reuse a past event below.',
              ),
            ),
          )
        else
          for (final ev in upcoming)
            _EventSummaryCard(
              event: ev,
              isPast: false,
              notifier: notifier,
            ),
        const SizedBox(height: 16),
        Text(
          'Past Events (${past.length})',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (past.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Your past hosted events will appear here.'),
            ),
          )
        else
          for (final ev in past)
            _EventSummaryCard(
              event: ev,
              isPast: true,
              notifier: notifier,
            ),
      ],
    );
  }

  void _showNewEventSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _NewEventSheet(),
    );
  }
}

class _EventSummaryCard extends StatelessWidget {
  const _EventSummaryCard({
    required this.event,
    required this.isPast,
    required this.notifier,
  });

  final CookingEvent event;
  final bool isPast;
  final AppStateNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = PortionEngine.courseSummary(event.dishes);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => EventDetailScreen(eventId: event.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatEventDateTime(event.serveAt)} · ${event.guestCount} people · ${event.dishes.length} dishes',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'reuse') {
                        notifier.duplicateEvent(event.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Reused "${event.name}" as a new upcoming event.',
                            ),
                          ),
                        );
                      } else if (value == 'delete') {
                        notifier.deleteEvent(event.id);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'reuse',
                        child: Text('Reuse as new event'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete event'),
                      ),
                    ],
                  ),
                ],
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final entry in summary.entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${entry.value} ${entry.key.label}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (isPast &&
                  event.postEventNotes != null &&
                  event.postEventNotes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  event.postEventNotes!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NewEventSheet extends ConsumerStatefulWidget {
  const _NewEventSheet();

  @override
  ConsumerState<_NewEventSheet> createState() => _NewEventSheetState();
}

class _NewEventSheetState extends ConsumerState<_NewEventSheet> {
  final _nameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  late int _guestCount;
  late Appetite _appetite;
  DateTime _serveAt = DateTime.now().add(const Duration(days: 7));

  @override
  void initState() {
    super.initState();
    final settings = ref.read(appStateProvider).settings;
    _guestCount = settings.householdSize;
    _appetite = settings.defaultAppetite;
    _serveAt = DateTime(
      _serveAt.year,
      _serveAt.month,
      _serveAt.day,
      18,
      0,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    ref.read(appStateProvider.notifier).addEvent(
      name: name,
      serveAt: _serveAt,
      guestCount: _guestCount,
      appetite: _appetite,
      notes: _notesCtrl.text,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New Hosted Event', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Event name (required)',
                hintText: 'e.g., Birthday Dinner',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('People:'),
                IconButton(
                  onPressed: _guestCount > 1
                      ? () => setState(() => _guestCount--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$_guestCount', style: theme.textTheme.titleMedium),
                IconButton(
                  onPressed: () => setState(() => _guestCount++),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _serveAt,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setState(() {
                        _serveAt = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          _serveAt.hour,
                          _serveAt.minute,
                        );
                      });
                    }
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(
                    '${_serveAt.year}-${_serveAt.month.toString().padLeft(2, '0')}-${_serveAt.day.toString().padLeft(2, '0')}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final a in Appetite.values)
                  ChoiceChip(
                    label: Text(a.label),
                    selected: _appetite == a,
                    onSelected: (_) => setState(() => _appetite = a),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: const Text('Create Event'),
            ),
          ],
        ),
      ),
    );
  }
}
