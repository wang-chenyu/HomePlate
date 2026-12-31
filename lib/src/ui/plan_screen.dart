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

  @override
  Widget build(BuildContext context) {
    final dish = state.dishesById[entry.dishId];
    if (dish == null) return const SizedBox.shrink();

    final subtitle = [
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
    if (state.events.isEmpty) {
      return const Center(child: Text('No events planned yet.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: state.events.length,
      itemBuilder: (context, index) {
        final ev = state.events[index];
        final portions = PortionEngine.calculateEventPortions(
          people: ev.guestCount,
          appetite: ev.appetite,
          eventDishes: ev.dishes,
          dishesById: state.dishesById,
        );
        final summary = PortionEngine.courseSummary(ev.dishes);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ev.name, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.group_outlined, size: 18),
                    const SizedBox(width: 6),
                    const Text('People:'),
                    IconButton(
                      onPressed: ev.guestCount > 1
                          ? () => notifier.updateEventGuestCount(
                              ev.id,
                              ev.guestCount - 1,
                            )
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${ev.guestCount}',
                      style: theme.textTheme.titleMedium,
                    ),
                    IconButton(
                      onPressed: () => notifier.updateEventGuestCount(
                        ev.id,
                        ev.guestCount + 1,
                      ),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final a in Appetite.values)
                      ChoiceChip(
                        label: Text(a.label),
                        selected: ev.appetite == a,
                        onSelected: (_) =>
                            notifier.updateEventAppetite(ev.id, a),
                      ),
                  ],
                ),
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
                const Divider(height: 20),
                for (final p in portions) ...[
                  _EventDishRow(
                    eventId: ev.id,
                    portion: p,
                    dishName: state.dishesById[p.dishId]?.name ?? p.dishId,
                    notifier: notifier,
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _showPickDishDialog(context, ev.id),
                  icon: const Icon(Icons.add),
                  label: const Text('Add dish to menu'),
                ),
              ],
            ),
          ),
        );
      },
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
}

class _EventDishRow extends StatelessWidget {
  const _EventDishRow({
    required this.eventId,
    required this.portion,
    required this.dishName,
    required this.notifier,
  });

  final String eventId;
  final DishPortion portion;
  final String dishName;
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
      trailing: Row(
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
        ],
      ),
    );
  }
}
