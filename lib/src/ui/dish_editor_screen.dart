import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/unit_engine.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';

/// Full-screen, structured editor for creating or editing a dish.
class DishEditorScreen extends ConsumerStatefulWidget {
  const DishEditorScreen({super.key, this.existingDish});

  final Dish? existingDish;

  @override
  ConsumerState<DishEditorScreen> createState() => _DishEditorScreenState();
}

class _IngredientDraft {
  _IngredientDraft({
    this.id = '',
    this.ingredientId = '',
    String quantity = '',
    this.unit = 'g',
    String name = '',
  }) : qtyCtrl = TextEditingController(text: quantity),
       nameCtrl = TextEditingController(text: name);

  final String id;
  final String ingredientId;
  final TextEditingController qtyCtrl;
  String? unit;
  final TextEditingController nameCtrl;

  void dispose() {
    qtyCtrl.dispose();
    nameCtrl.dispose();
  }
}

class _StepDraft {
  _StepDraft({this.id = '', String text = ''})
    : ctrl = TextEditingController(text: text);

  final String id;
  final TextEditingController ctrl;

  void dispose() => ctrl.dispose();
}

class _DishEditorScreenState extends ConsumerState<DishEditorScreen> {
  final _nameCtrl = TextEditingController();
  final _prepCtrl = TextEditingController();
  final _cookCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _newTagCtrl = TextEditingController();

  late int _servings;
  Course _course = Course.main;
  final _selectedTags = <String>{};
  final _ingredients = <_IngredientDraft>[];
  final _steps = <_StepDraft>[];
  final _picker = ImagePicker();
  String? _photoPath;
  bool _showNameError = false;

  bool get _isEditing => widget.existingDish != null;

  static const List<String> _unitOptions = [
    '',
    'g',
    'kg',
    'ml',
    'L',
    'tsp',
    'tbsp',
    'cup',
    'oz',
    'lb',
    'pcs',
    'clove',
    'bunch',
    'can',
    '勺',
    '片',
  ];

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
      _photoPath = d.photoUrls.isNotEmpty ? d.photoUrls.first : null;
      _selectedTags.addAll(d.tags);
      for (final ing in d.ingredients) {
        _ingredients.add(
          _IngredientDraft(
            id: ing.id,
            ingredientId: ing.ingredientId,
            quantity: ing.quantity == null
                ? ''
                : UnitEngine.formatQuantity(ing.quantity!, unit: ing.unit),
            unit: ing.unit ?? '',
            name: ing.name,
          ),
        );
      }
      for (final step in d.steps) {
        _steps.add(_StepDraft(id: step.id, text: step.text));
      }
    } else {
      _servings = ref.read(appStateProvider).settings.householdSize;
      _ingredients.add(_IngredientDraft(unit: 'g'));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _prepCtrl.dispose();
    _cookCtrl.dispose();
    _notesCtrl.dispose();
    _newTagCtrl.dispose();
    for (final ing in _ingredients) {
      ing.dispose();
    }
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file != null && mounted) {
        setState(() => _photoPath = file.path);
      }
    } catch (e) {
      if (!mounted) return;
      final label = source == ImageSource.camera ? 'Camera' : 'Photo library';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label is not available on this device.')),
      );
    }
  }

  void _addNewTag() {
    final tag = _newTagCtrl.text.trim();
    if (tag.isEmpty) return;
    ref.read(appStateProvider.notifier).addTag(tag);
    setState(() {
      _selectedTags.add(tag);
      _newTagCtrl.clear();
    });
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _showNameError = true);
      return;
    }

    final prepMinutes = int.tryParse(_prepCtrl.text.trim());
    final cookMinutes = int.tryParse(_cookCtrl.text.trim());

    final ingredients = <DishIngredient>[];
    for (var i = 0; i < _ingredients.length; i++) {
      final draft = _ingredients[i];
      final ingName = draft.nameCtrl.text.trim();
      if (ingName.isEmpty) continue;
      final qty = UnitEngine.parseQuantity(draft.qtyCtrl.text);
      final unit = (draft.unit == null || draft.unit!.isEmpty)
          ? null
          : draft.unit;
      ingredients.add(
        DishIngredient(
          id: draft.id.isEmpty ? 'ing_$i' : draft.id,
          ingredientId: draft.ingredientId,
          name: ingName,
          quantity: qty,
          unit: unit,
          sortOrder: ingredients.length,
        ),
      );
    }

    final steps = <RecipeStep>[];
    for (var i = 0; i < _steps.length; i++) {
      final text = _steps[i].ctrl.text.trim();
      if (text.isEmpty) continue;
      steps.add(
        RecipeStep(
          id: _steps[i].id.isEmpty ? 'step_$i' : _steps[i].id,
          order: steps.length + 1,
          text: text,
        ),
      );
    }

    final photoUrls = _photoPath == null ? const <String>[] : [_photoPath!];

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
        photoUrls: photoUrls,
        tags: _selectedTags.toList(),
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
        photoUrls: photoUrls,
        tags: _selectedTags.toList(),
        ingredients: ingredients,
        steps: steps,
      );
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final allTags = <String>{...state.allTags, ..._selectedTags}.toList()
      ..sort();
    final knownIngredientNames = state.ingredients.values
        .map((i) => i.name)
        .toList();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Dish' : 'New Dish'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _save,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 0. Cover photo
          _SectionCard(
            title: 'Photo',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_photoPath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: _photoPath!.startsWith('http')
                          ? Image.network(_photoPath!, fit: BoxFit.cover)
                          : Image.file(File(_photoPath!), fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('Take Photo'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Choose Photo'),
                      ),
                    ),
                  ],
                ),
                if (_photoPath != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _photoPath = null),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Remove photo'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 1. Basics
          _SectionCard(
            title: 'Basics',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameCtrl,
                  autofocus: !_isEditing,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_showNameError) setState(() => _showNameError = false);
                  },
                  decoration: InputDecoration(
                    labelText: 'Dish name',
                    hintText: 'e.g., 番茄炒蛋 or Garlic Noodles',
                    errorText: _showNameError ? 'Please enter a name' : null,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Course', style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in Course.values)
                      ChoiceChip(
                        label: Text(c.label),
                        selected: _course == c,
                        onSelected: (_) => setState(() => _course = c),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text('Servings', style: theme.textTheme.labelLarge),
                    const Spacer(),
                    IconButton(
                      onPressed: _servings > 1
                          ? () => setState(() => _servings--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$_servings',
                      style: theme.textTheme.titleMedium,
                    ),
                    IconButton(
                      onPressed: () => setState(() => _servings++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _prepCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prep (optional)',
                          suffixText: 'min',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _cookCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cook (optional)',
                          suffixText: 'min',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Ingredients
          _SectionCard(
            title: 'Ingredients',
            subtitle: 'Leave qty blank for "to taste"',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _ingredients.length; i++) ...[
                  _IngredientRow(
                    key: ObjectKey(_ingredients[i]),
                    draft: _ingredients[i],
                    unitOptions: _unitOptions,
                    suggestions: knownIngredientNames,
                    onRemove: () {
                      setState(() {
                        final removed = _ingredients.removeAt(i);
                        removed.dispose();
                      });
                    },
                  ),
                  if (i < _ingredients.length - 1) const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => setState(
                    () => _ingredients.add(_IngredientDraft(unit: 'g')),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add ingredient'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Steps
          _SectionCard(
            title: 'Steps',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_steps.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Optional — add cooking steps anytime.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (var i = 0; i < _steps.length; i++) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 12, right: 8),
                        child: CircleAvatar(
                          radius: 12,
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _steps[i].ctrl,
                          maxLines: null,
                          decoration: InputDecoration(
                            hintText: 'Describe step ${i + 1}...',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove step',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          setState(() {
                            final removed = _steps.removeAt(i);
                            removed.dispose();
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: () => setState(() => _steps.add(_StepDraft())),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add step'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 4. Tags
          _SectionCard(
            title: 'Tags',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: TextField(
                          controller: _newTagCtrl,
                          onSubmitted: (_) => _addNewTag(),
                          textAlignVertical: TextAlignVertical.center,
                          decoration: InputDecoration(
                            hintText: 'New tag (e.g., spicy)',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 40,
                      child: FilledButton.tonal(
                        onPressed: _addNewTag,
                        child: const Text('Add'),
                      ),
                    ),
                  ],
                ),
                if (allTags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in allTags)
                        FilterChip(
                          label: Text('#$tag'),
                          selected: _selectedTags.contains(tag),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedTags.add(tag);
                              } else {
                                _selectedTags.remove(tag);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 5. Notes
          _SectionCard(
            title: 'Notes',
            child: TextField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Tips, source, or tweaks for next time...',
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _IngredientRow extends StatefulWidget {
  const _IngredientRow({
    super.key,
    required this.draft,
    required this.unitOptions,
    required this.suggestions,
    required this.onRemove,
  });

  final _IngredientDraft draft;
  final List<String> unitOptions;
  final List<String> suggestions;
  final VoidCallback onRemove;

  @override
  State<_IngredientRow> createState() => _IngredientRowState();
}

class _IngredientRowState extends State<_IngredientRow> {
  @override
  Widget build(BuildContext context) {
    final currentUnit = widget.unitOptions.contains(widget.draft.unit)
        ? widget.draft.unit!
        : '';

    return Row(
      children: [
        SizedBox(
          width: 60,
          child: TextField(
            controller: widget.draft.qtyCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              hintText: 'Qty',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 78,
          child: DropdownButtonFormField<String>(
            initialValue: currentUnit,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 9,
              ),
            ),
            items: [
              for (final u in widget.unitOptions)
                DropdownMenuItem(
                  value: u,
                  child: Text(
                    u.isEmpty ? '—' : u,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
            onChanged: (v) => setState(() => widget.draft.unit = v),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: TextField(
            controller: widget.draft.nameCtrl,
            decoration: const InputDecoration(
              hintText: 'Ingredient',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Remove ingredient',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          icon: const Icon(Icons.close, size: 18),
          onPressed: widget.onRemove,
        ),
      ],
    );
  }
}
