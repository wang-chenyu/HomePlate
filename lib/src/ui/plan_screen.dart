import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/portion_engine.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';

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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('Scheduled Meals', style: theme.textTheme.titleMedium),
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
        Text('To Cook List', style: theme.textTheme.titleMedium),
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        FilledButton.icon(
          onPressed: () => _showNewEventSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('New Event'),
        ),
        const SizedBox(height: 16),
        Text('Upcoming Events', style: theme.textTheme.titleMedium),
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
            _EventCard(
              event: ev,
              isPast: false,
              state: state,
              notifier: notifier,
            ),
        const SizedBox(height: 16),
        Text('Past Events (History)', style: theme.textTheme.titleMedium),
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
            _EventCard(
              event: ev,
              isPast: true,
              state: state,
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

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.isPast,
    required this.state,
    required this.notifier,
  });

  final CookingEvent event;
  final bool isPast;
  final AppState state;
  final AppStateNotifier notifier;

  String _formatDateTime(DateTime dt) {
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
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final portions = PortionEngine.calculateEventPortions(
      people: event.guestCount,
      appetite: event.appetite,
      eventDishes: event.dishes,
      dishesById: state.dishesById,
    );
    final summary = PortionEngine.courseSummary(event.dishes);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                      Text(event.name, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        _formatDateTime(event.serveAt),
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
                    } else if (value == 'notes') {
                      _showPostNotesDialog(context);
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
                      value: 'notes',
                      child: Text('Post-event notes'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete event'),
                    ),
                  ],
                ),
              ],
            ),
            if (event.notes != null && event.notes!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(event.notes!, style: theme.textTheme.bodyMedium),
            ],
            if (event.postEventNotes != null &&
                event.postEventNotes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Notes: ${event.postEventNotes!}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.group_outlined, size: 18),
                const SizedBox(width: 6),
                const Text('People:'),
                if (isPast)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      '${event.guestCount} (${event.appetite.label})',
                      style: theme.textTheme.titleSmall,
                    ),
                  )
                else ...[
                  IconButton(
                    onPressed: event.guestCount > 1
                        ? () => notifier.updateEventGuestCount(
                            event.id,
                            event.guestCount - 1,
                          )
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '${event.guestCount}',
                    style: theme.textTheme.titleMedium,
                  ),
                  IconButton(
                    onPressed: () => notifier.updateEventGuestCount(
                      event.id,
                      event.guestCount + 1,
                    ),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ],
            ),
            if (!isPast)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final a in Appetite.values)
                    ChoiceChip(
                      label: Text(a.label),
                      selected: event.appetite == a,
                      onSelected: (_) =>
                          notifier.updateEventAppetite(event.id, a),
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
                    Chip(
                      label: Text('${entry.value} ${entry.key.label}'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            const Divider(height: 20),
            if (portions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No dishes on this menu yet.'),
              )
            else
              for (final p in portions)
                _EventDishRow(
                  eventId: event.id,
                  portion: p,
                  dishName: state.dishesById[p.dishId]?.name ?? p.dishId,
                  readOnly: isPast,
                  notifier: notifier,
                ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!isPast)
                  OutlinedButton.icon(
                    onPressed: () => _showPickDishDialog(context, event.id),
                    icon: const Icon(Icons.add),
                    label: const Text('Add dish'),
                  ),
                OutlinedButton.icon(
                  onPressed: () {
                    notifier.duplicateEvent(event.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Reused "${event.name}" as a new upcoming event.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Reuse Event'),
                ),
                TextButton.icon(
                  onPressed: () => _showPostNotesDialog(context),
                  icon: const Icon(Icons.edit_note),
                  label: Text(isPast ? 'Edit notes' : 'Add notes'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showPickDishDialog(BuildContext context, String eventId) {
    showDialog<void>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Add dish to event'),
        children: [
          for (final dish in state.dishes)
            SimpleDialogOption(
              onPressed: () {
                notifier.addDishToEvent(eventId, dish.id);
                Navigator.of(context).pop();
              },
              child: Text('${dish.name} (${dish.defaultCourse.label})'),
            ),
        ],
      ),
    );
  }

  void _showPostNotesDialog(BuildContext context) {
    final ctrl = TextEditingController(text: event.postEventNotes ?? '');
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Post-Event Notes'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'What worked? Anything to make more/less next time?',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              notifier.updateEventPostNotes(event.id, ctrl.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _EventDishRow extends StatelessWidget {
  const _EventDishRow({
    required this.eventId,
    required this.portion,
    required this.dishName,
    required this.readOnly,
    required this.notifier,
  });

  final String eventId;
  final DishPortion portion;
  final String dishName;
  final bool readOnly;
  final AppStateNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final srvText = portion.effectiveServings.toStringAsFixed(1);
    final scaleText = '×${portion.scaleFactor.toStringAsFixed(2)}';

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(dishName),
      subtitle: Text(
        '${portion.course.label} · $srvText srv ($scaleText)'
        '${portion.isLocked ? ' · Locked' : ''}',
      ),
      trailing: readOnly
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 18),
                  onPressed: () => notifier.setEventDishOverride(
                    eventId,
                    portion.eventDishId,
                    (portion.effectiveServings - 0.5).clamp(0.5, 100),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () => notifier.setEventDishOverride(
                    eventId,
                    portion.eventDishId,
                    portion.effectiveServings + 0.5,
                  ),
                ),
                if (portion.isLocked)
                  IconButton(
                    tooltip: 'Reset to suggested',
                    icon: Icon(
                      Icons.lock_reset,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    onPressed: () => notifier.setEventDishOverride(
                      eventId,
                      portion.eventDishId,
                      null,
                    ),
                  ),
                IconButton(
                  tooltip: 'Remove dish',
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () => notifier.removeDishFromEvent(
                    eventId,
                    portion.eventDishId,
                  ),
                ),
              ],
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
