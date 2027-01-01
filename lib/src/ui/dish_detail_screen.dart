import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/unit_engine.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'dish_editor_screen.dart';
import 'recipes_screen.dart';

class DishDetailScreen extends ConsumerStatefulWidget {
  const DishDetailScreen({super.key, required this.dishId});

  final String dishId;

  @override
  ConsumerState<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends ConsumerState<DishDetailScreen> {
  int? _servings;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final dish = state.dishesById[widget.dishId];
    if (dish == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Dish not found.')),
      );
    }

    final currentServings = _servings ?? dish.servings;
    final scale = dish.servings > 0 ? currentServings / dish.servings : 1.0;
    final notifier = ref.read(appStateProvider.notifier);
    final dishLogs = state.cookLogs
        .where((l) => l.dishId == dish.id)
        .toList()
      ..sort((a, b) => b.cookedAt.compareTo(a.cookedAt));
    final ratedLogs = dishLogs.where((l) => l.rating != null).toList();
    final avgRating = ratedLogs.isEmpty
        ? null
        : ratedLogs.fold<int>(0, (s, l) => s + l.rating!) / ratedLogs.length;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(dish.name),
        actions: [
          IconButton(
            tooltip: 'Edit dish',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditDishSheet(context, dish),
          ),
          IconButton(
            icon: Icon(
              dish.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: dish.isFavorite ? theme.colorScheme.error : null,
            ),
            onPressed: () => notifier.toggleFavorite(dish.id),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'schedule') {
                _showScheduleSheet(context, dish);
              } else if (value == 'event') {
                _showAddToEventSheet(context, dish);
              } else if (value == 'plan') {
                notifier.addToPlan(dish.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added "${dish.name}" to To Cook.')),
                );
              } else if (value == 'duplicate') {
                notifier.duplicateDish(dish.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Dish duplicated.')),
                );
              } else if (value == 'delete') {
                notifier.deleteDish(dish.id);
                Navigator.of(context).pop();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'schedule', child: Text('Schedule Meal')),
              PopupMenuItem(value: 'event', child: Text('Add to Event')),
              PopupMenuItem(value: 'plan', child: Text('Add to To Cook')),
              PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Large cover photo hero with quick camera/gallery button
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DishHeroMedia(dish: dish),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.55),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _showPhotoSourceSheet(context, dish),
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: Text(
                        dish.photoUrls.isEmpty ? 'Add Photo' : 'Change',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Header summary card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Chip(
                        avatar: const Icon(Icons.restaurant_menu, size: 16),
                        label: Text(dish.defaultCourse.label),
                      ),
                      if (dish.totalMinutes != null)
                        Chip(
                          avatar: const Icon(Icons.schedule, size: 16),
                          label: Text('${dish.totalMinutes} min'),
                        ),
                      if (avgRating != null)
                        Chip(
                          avatar: const Icon(
                            Icons.star,
                            size: 16,
                            color: Color(0xFFD98E32),
                          ),
                          label: Text(
                            '${avgRating.toStringAsFixed(1)} (${ratedLogs.length})',
                          ),
                        ),
                      for (final tag in dish.tags) Chip(label: Text('#$tag')),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 16),
                        label: const Text('Tag'),
                        onPressed: () => _showManageDishTagsSheet(context, dish),
                      ),
                    ],
                  ),
                  if (dish.notes != null && dish.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(dish.notes!, style: theme.textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Servings stepper
          Row(
            children: [
              Text('Ingredients', style: theme.textTheme.titleMedium),
              const Spacer(),
              IconButton(
                onPressed: currentServings > 1
                    ? () => setState(() => _servings = currentServings - 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$currentServings servings',
                style: theme.textTheme.titleSmall,
              ),
              IconButton(
                onPressed: () =>
                    setState(() => _servings = currentServings + 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          if (dish.ingredients.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No ingredients added yet (draft dish).'),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final ing in dish.ingredients)
                    ListTile(
                      dense: true,
                      title: Text(ing.name),
                      subtitle: ing.note != null ? Text(ing.note!) : null,
                      trailing: Text(
                        _formatIngredientQty(ing, scale),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Steps
          Text('Steps', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (dish.steps.isEmpty)
            const Text('No steps recorded yet.')
          else
            Card(
              child: Column(
                children: [
                  for (final step in dish.steps)
                    ListTile(
                      leading: CircleAvatar(
                        radius: 14,
                        child: Text(
                          '${step.order}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      title: Text(step.text),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Cook History & Ratings
          Row(
            children: [
              Text(
                'Cook History (${dishLogs.length})',
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showAddLogSheet(context, dish),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add rating'),
              ),
            ],
          ),
          if (dishLogs.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text('No ratings or history yet.'),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < dishLogs.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      dense: true,
                      title: Row(
                        children: [
                          Text(
                            '${dishLogs[i].cookedAt.year}-${dishLogs[i].cookedAt.month.toString().padLeft(2, '0')}-${dishLogs[i].cookedAt.day.toString().padLeft(2, '0')}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (dishLogs[i].rating != null) ...[
                            const SizedBox(width: 8),
                            for (var s = 0; s < dishLogs[i].rating!; s++)
                              const Icon(
                                Icons.star,
                                size: 14,
                                color: Color(0xFFD98E32),
                              ),
                          ],
                        ],
                      ),
                      subtitle: dishLogs[i].notes != null
                          ? Text(dishLogs[i].notes!)
                          : null,
                      trailing: IconButton(
                        tooltip: 'Delete entry',
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () =>
                            notifier.deleteCookLog(dishLogs[i].id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _showScheduleSheet(context, dish),
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text('Schedule'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _showAddToEventSheet(context, dish),
                  icon: const Icon(Icons.celebration_outlined, size: 18),
                  label: const Text('To Event'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              notifier.addToPlan(dish.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Added "${dish.name}" to To Cook.')),
              );
            },
            icon: const Icon(Icons.playlist_add),
            label: const Text('Add to To Cook'),
          ),
        ],
      ),
    );
  }

  void _showScheduleSheet(BuildContext context, Dish dish) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _ScheduleDishSheet(dish: dish),
    );
  }

  void _showAddToEventSheet(BuildContext context, Dish dish) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _AddToEventSheet(dish: dish),
    );
  }

  void _showManageDishTagsSheet(BuildContext context, Dish dish) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ManageDishTagsSheet(dishId: dish.id),
    );
  }

  void _showAddLogSheet(BuildContext context, Dish dish) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AddCookLogSheet(dishId: dish.id, dishName: dish.name),
    );
  }

  void _showEditDishSheet(BuildContext context, Dish dish) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DishEditorScreen(existingDish: dish),
      ),
    );
  }

  void _showPhotoSourceSheet(BuildContext context, Dish dish) {
    final notifier = ref.read(appStateProvider.notifier);
    final picker = ImagePicker();

    Future<void> pick(ImageSource source) async {
      Navigator.of(context).pop();
      try {
        final file = await picker.pickImage(
          source: source,
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (file != null) {
          notifier.setDishCoverPhoto(dish.id, file.path);
        }
      } catch (_) {
        if (!context.mounted) return;
        final label = source == ImageSource.camera ? 'Camera' : 'Photo library';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label is not available on this device.')),
        );
      }
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => pick(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from library'),
              onTap: () => pick(ImageSource.gallery),
            ),
            if (dish.photoUrls.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remove photo'),
                onTap: () {
                  notifier.setDishCoverPhoto(dish.id, null);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  String _formatIngredientQty(DishIngredient ing, double scale) {
    if (ing.quantity == null) return 'to taste';
    final rounded = UnitEngine.roundForCooking(ing.quantity! * scale, ing.unit);
    final numStr = UnitEngine.formatQuantity(rounded, unit: ing.unit);
    final unit = UnitEngine.normalizeUnit(ing.unit);
    return unit == null ? numStr : '$numStr $unit';
  }
}

class _ScheduleDishSheet extends ConsumerStatefulWidget {
  const _ScheduleDishSheet({required this.dish});

  final Dish dish;

  @override
  ConsumerState<_ScheduleDishSheet> createState() => _ScheduleDishSheetState();
}

class _ScheduleDishSheetState extends ConsumerState<_ScheduleDishSheet> {
  DateTime _selectedDate = DateTime.now();
  String _selectedSlot = MealSlot.dinner.label;

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String _dateLabel(DateTime d) {
    final today = _dayOnly(DateTime.now());
    final target = _dayOnly(d);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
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
    final today = _dayOnly(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final isToday = _dayOnly(_selectedDate) == today;
    final isTomorrow = _dayOnly(_selectedDate) == tomorrow;
    final slots = ref.watch(appStateProvider).settings.mealSlots;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Schedule "${widget.dish.name}"',
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Text('Day', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Today'),
                selected: isToday,
                onSelected: (_) => setState(() => _selectedDate = today),
              ),
              ChoiceChip(
                label: const Text('Tomorrow'),
                selected: isTomorrow,
                onSelected: (_) => setState(() => _selectedDate = tomorrow),
              ),
              ActionChip(
                avatar: const Icon(Icons.calendar_today, size: 16),
                label: Text(
                  (!isToday && !isTomorrow)
                      ? _dateLabel(_selectedDate)
                      : 'Pick date',
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: today,
                    lastDate: today.add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Meal slot', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final slot in slots)
                ChoiceChip(
                  label: Text(slot),
                  selected: _selectedSlot == slot,
                  onSelected: (_) => setState(() => _selectedSlot = slot),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              ref.read(appStateProvider.notifier).addToPlan(
                widget.dish.id,
                date: _dayOnly(_selectedDate),
                mealSlot: _selectedSlot,
              );
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Scheduled "${widget.dish.name}" for ${_dateLabel(_selectedDate)} $_selectedSlot.',
                  ),
                ),
              );
            },
            child: const Text('Add to Scheduled Meals'),
          ),
        ],
      ),
    );
  }
}

class _AddToEventSheet extends ConsumerWidget {
  const _AddToEventSheet({required this.dish});

  final Dish dish;

  String _formatDate(DateTime dt) {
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
    return '${months[dt.month - 1]} ${dt.day}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final now = DateTime.now();
    final upcoming = state.events
        .where((e) => !e.serveAt.isBefore(now))
        .toList()
      ..sort((a, b) => a.serveAt.compareTo(b.serveAt));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add "${dish.name}" to Event',
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          if (upcoming.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No upcoming events yet. Create one from Plan → Events.',
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final ev in upcoming)
              ListTile(
                leading: const Icon(Icons.celebration_outlined),
                title: Text(ev.name),
                subtitle: Text(
                  '${_formatDate(ev.serveAt)} · ${ev.guestCount} people · ${ev.dishes.length} dishes',
                ),
                trailing: const Icon(Icons.add_circle_outline),
                onTap: () {
                  notifier.addDishToEvent(ev.id, dish.id);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added "${dish.name}" to "${ev.name}".'),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}

class _AddCookLogSheet extends ConsumerStatefulWidget {
  const _AddCookLogSheet({required this.dishId, required this.dishName});

  final String dishId;
  final String dishName;

  @override
  ConsumerState<_AddCookLogSheet> createState() => _AddCookLogSheetState();
}

class _AddCookLogSheetState extends ConsumerState<_AddCookLogSheet> {
  final _notesCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  int _rating = 5;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Rate "${widget.dishName}"',
            style: theme.textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Rating:'),
              const SizedBox(width: 8),
              for (var i = 1; i <= 5; i++)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  onPressed: () => setState(() => _rating = i),
                  icon: Icon(
                    i <= _rating ? Icons.star : Icons.star_border,
                    color: const Color(0xFFD98E32),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              avatar: const Icon(Icons.calendar_today, size: 16),
              label: Text(
                '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              hintText: 'e.g., less salt next time',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              ref.read(appStateProvider.notifier).addCookLog(
                dishId: widget.dishId,
                cookedAt: _date,
                rating: _rating,
                notes: _notesCtrl.text,
              );
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _ManageDishTagsSheet extends ConsumerStatefulWidget {
  const _ManageDishTagsSheet({required this.dishId});

  final String dishId;

  @override
  ConsumerState<_ManageDishTagsSheet> createState() =>
      _ManageDishTagsSheetState();
}

class _ManageDishTagsSheetState extends ConsumerState<_ManageDishTagsSheet> {
  final _newTagCtrl = TextEditingController();

  @override
  void dispose() {
    _newTagCtrl.dispose();
    super.dispose();
  }

  void _createAndAdd() {
    final tag = _newTagCtrl.text.trim();
    if (tag.isEmpty) return;
    ref.read(appStateProvider.notifier).toggleDishTag(widget.dishId, tag);
    _newTagCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final dish = state.dishesById[widget.dishId];
    if (dish == null) return const SizedBox.shrink();

    final notifier = ref.read(appStateProvider.notifier);
    final allTags = state.allTags.toList()..sort();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tags for "${dish.name}"',
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    controller: _newTagCtrl,
                    onSubmitted: (_) => _createAndAdd(),
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      hintText: 'New tag...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 44,
                child: FilledButton(
                  onPressed: _createAndAdd,
                  child: const Text('Add'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (allTags.isEmpty)
            const Text('No tags yet. Type one above to add it.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final tag in allTags)
                  FilterChip(
                    label: Text('#$tag'),
                    selected: dish.tags.contains(tag),
                    onSelected: (_) => notifier.toggleDishTag(dish.id, tag),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Quick-add / edit modal for recording or updating a dish.
class AddDishSheet extends ConsumerStatefulWidget {
  const AddDishSheet({super.key, this.existingDish});

  final Dish? existingDish;

  @override
  ConsumerState<AddDishSheet> createState() => _AddDishSheetState();
}

class _AddDishSheetState extends ConsumerState<AddDishSheet> {
  final _nameCtrl = TextEditingController();
  final _prepCtrl = TextEditingController();
  final _cookCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  final _ingredientsCtrl = TextEditingController();
  final _stepsCtrl = TextEditingController();
  int _servings = 3;
  Course _course = Course.main;

  bool get _isEditing => widget.existingDish != null;

  @override
  void initState() {
    super.initState();
    final d = widget.existingDish;
    if (d != null) {
      _nameCtrl.text = d.name;
      _servings = d.servings;
      _course = d.defaultCourse;
      if (d.prepMinutes != null) _prepCtrl.text = '${d.prepMinutes}';
      if (d.cookMinutes != null) _cookCtrl.text = '${d.cookMinutes}';
      _notesCtrl.text = d.notes ?? '';
      _tagsCtrl.text = d.tags.join(', ');
      _ingredientsCtrl.text = d.ingredients
          .map((i) {
            if (i.quantity == null) return i.name;
            final q = UnitEngine.formatQuantity(i.quantity!, unit: i.unit);
            final u = i.unit?.trim() ?? '';
            return u.isEmpty ? '$q ${i.name}' : '$q $u ${i.name}';
          })
          .join('\n');
      _stepsCtrl.text = d.steps.map((s) => s.text).join('\n');
    } else {
      _servings = ref.read(appStateProvider).settings.householdSize;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _prepCtrl.dispose();
    _cookCtrl.dispose();
    _notesCtrl.dispose();
    _tagsCtrl.dispose();
    _ingredientsCtrl.dispose();
    _stepsCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final prepMinutes = int.tryParse(_prepCtrl.text.trim());
    final cookMinutes = int.tryParse(_cookCtrl.text.trim());

    final tags = _tagsCtrl.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final ingredients = _ingredientsCtrl.text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList()
        .asMap()
        .entries
        .map((e) => _parseIngredientLine(e.key, e.value))
        .toList();

    final steps = _stepsCtrl.text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList()
        .asMap()
        .entries
        .map((e) => RecipeStep(id: 's_${e.key}', order: e.key + 1, text: e.value))
        .toList();

    final notifier = ref.read(appStateProvider.notifier);
    if (_isEditing) {
      notifier.updateDish(
        dishId: widget.existingDish!.id,
        name: name,
        servings: _servings,
        defaultCourse: _course,
        prepMinutes: prepMinutes,
        cookMinutes: cookMinutes,
        notes: _notesCtrl.text,
        tags: tags,
        ingredients: ingredients,
        steps: steps,
      );
    } else {
      notifier.addDish(
        name: name,
        servings: _servings,
        defaultCourse: _course,
        prepMinutes: prepMinutes,
        cookMinutes: cookMinutes,
        notes: _notesCtrl.text,
        tags: tags,
        ingredients: ingredients,
        steps: steps,
      );
    }
    Navigator.of(context).pop();
  }

  DishIngredient _parseIngredientLine(int index, String line) {
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length >= 3) {
      final qty = UnitEngine.parseQuantity(parts[0]);
      if (qty != null) {
        return DishIngredient(
          id: 'i_$index',
          ingredientId: '',
          name: parts.sublist(2).join(' '),
          quantity: qty,
          unit: parts[1],
          sortOrder: index,
        );
      }
    }
    if (parts.length >= 2) {
      final qty = UnitEngine.parseQuantity(parts[0]);
      if (qty != null) {
        return DishIngredient(
          id: 'i_$index',
          ingredientId: '',
          name: parts.sublist(1).join(' '),
          quantity: qty,
          unit: 'pcs',
          sortOrder: index,
        );
      }
    }
    return DishIngredient(
      id: 'i_$index',
      ingredientId: '',
      name: line,
      sortOrder: index,
    );
  }

  @override
  Widget build(BuildContext context) {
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
            Text(
              _isEditing ? 'Edit Dish' : 'Quick Add Dish',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              autofocus: !_isEditing,
              decoration: const InputDecoration(
                labelText: 'Dish name (required)',
                hintText: 'e.g., 番茄炒蛋 or Garlic Noodles',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<Course>(
                    initialValue: _course,
                    decoration: const InputDecoration(
                      labelText: 'Course',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final c in Course.values)
                        DropdownMenuItem(value: c, child: Text(c.label)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _course = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Row(
                  children: [
                    IconButton(
                      onPressed: _servings > 1
                          ? () => setState(() => _servings--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$_servings srv'),
                    IconButton(
                      onPressed: () => setState(() => _servings++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _prepCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Prep time (min)',
                      hintText: 'e.g., 10',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _cookCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cook time (min)',
                      hintText: 'e.g., 15',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ingredientsCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Ingredients (optional, one per line)',
                hintText: '400 g Tofu\n2 tbsp Soy Sauce\nSalt',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _stepsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Steps (optional, one per line)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tagsCtrl,
              decoration: const InputDecoration(
                labelText: 'Tags (comma separated)',
                hintText: 'quick, spicy, vegetarian',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: Text(_isEditing ? 'Save Changes' : 'Save Dish'),
            ),
          ],
        ),
      ),
    );
  }
}
