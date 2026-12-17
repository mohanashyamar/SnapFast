import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/diet.dart';
import '../domain/local_plate.dart';
import '../domain/fast_log.dart';
import '../domain/food_match.dart';
import '../domain/meal_timing.dart';
import '../domain/portion.dart';
import '../domain/vision.dart';
import '../platform/haptics.dart';
import '../theme/tokens.dart';
import 'chrome.dart';
import 'diet_mark.dart';
import 'food_chrome.dart';
import 'snap_photo.dart';
import 'snap_scene.dart';

class MealDraft {
  MealDraft({
    required this.estimate,
    this.mealId,
    this.photo,
    this.loggedAt,
    this.note = '',
  });
  MealEstimate estimate;
  final int? mealId;
  final Uint8List? photo;
  final DateTime? loggedAt;
  final String note;
}

class MealEdit {
  const MealEdit({
    required this.estimate,
    required this.loggedAt,
    required this.note,
  });

  final MealEstimate estimate;
  final DateTime loggedAt;
  final String note;
}

class MealEditor extends StatefulWidget {
  const MealEditor({
    super.key,
    required this.draft,
    required this.gentle,
    required this.onSave,
    this.faith = false,
    this.onDelete,
    this.onRetake,
    this.onSearch,
    this.pinned = false,
    this.onPinned,
    this.suggestions = const [],
    this.onSuggestion,
    this.diet = DietKind.unset,
  });

  final MealDraft draft;
  final bool gentle;
  final bool faith;
  final ValueChanged<MealEdit> onSave;
  final VoidCallback? onDelete;
  final VoidCallback? onRetake;
  final VoidCallback? onSearch;
  final bool pinned;
  final ValueChanged<bool>? onPinned;
  final List<FoodHit> suggestions;
  final ValueChanged<FoodHit>? onSuggestion;
  final DietKind diet;

  @override
  State<MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends State<MealEditor> {
  late MealEstimate estimate;
  late bool pinned;
  late DateTime loggedAt;
  final name = TextEditingController();
  final note = TextEditingController();
  FatAnswer? oil;
  var _saving = false;
  final open = <int>{};
  Timer? _hold;
  MealItem? _removed;
  int? _removedAt;
  String? _removedName;

  @override
  void initState() {
    super.initState();
    estimate = widget.draft.estimate;
    pinned = widget.pinned;
    loggedAt = widget.draft.loggedAt ?? DateTime.now();
    name.text = estimate.name;
    note.text = widget.draft.note;
    oil = estimate.fatAnswered
        ? (estimate.addedFatG <= 0 ? FatAnswer.none : FatAnswer.lot)
        : null;
    itemNames.addAll(
      estimate.items.map((item) => TextEditingController(text: item.name)),
    );
  }

  final itemNames = <TextEditingController>[];
  final gramInputs = <int, TextEditingController>{};

  TextEditingController _gramInput(int index, int grams) {
    return gramInputs.putIfAbsent(index, () {
      final controller = TextEditingController(text: '$grams');
      controller.addListener(() {
        final next = int.tryParse(controller.text);
        if (next == null || !mounted || index >= estimate.items.length) return;
        if (estimate.items[index].grams == next) return;
        setState(() => estimate = estimate.withGrams(index, next));
      });
      return controller;
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    name.dispose();
    note.dispose();
    for (final controller in itemNames) {
      controller.dispose();
    }
    for (final controller in gramInputs.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _applyNames() {
    if (itemNames.length != estimate.items.length) return;
    estimate = estimate.copy(
      items: [
        for (var i = 0; i < estimate.items.length; i++)
          MealItem(
            name: itemNames[i].text.trim().isEmpty
                ? estimate.items[i].name
                : itemNames[i].text.trim(),
            grams: estimate.items[i].grams,
            kcal: estimate.items[i].kcal,
            p: estimate.items[i].p,
            c: estimate.items[i].c,
            f: estimate.items[i].f,
            macrosKnown: estimate.items[i].macrosKnown,
          ),
      ],
    );
  }

  void _useSuggestion(FoodHit hit) {
    final item = MealItem(
      name: hit.dish.english,
      grams: hit.dish.grams,
      kcal: hit.dish.kcal,
      p: hit.dish.p,
      c: hit.dish.c,
      f: hit.dish.f,
    );
    final next = [...estimate.items];
    if (next.isEmpty) {
      next.add(item);
      itemNames.add(TextEditingController(text: item.name));
    } else {
      next[0] = item;
      itemNames[0].text = item.name;
      gramInputs[0]?.text = '${item.grams}';
    }
    final label = next.map((row) => row.name).join(' + ');
    name.text = label;
    setState(() {
      estimate = estimate.copy(
        items: next,
        nameOverride: label,
        confidence: 1,
        source: 'choice',
        needsUserReview: false,
      );
    });
    widget.onSuggestion?.call(hit);
  }

  void _applyPortion(PlatePortion portion) {
    if (portion.share != null) {
      setState(
        () => estimate = estimate.copy(
          portion: portion.share!,
          addedFatG: oil == null
              ? 0
              : AddedFat.grams(estimate.name, oil!, portion.share!),
        ),
      );
      return;
    }
    if (estimate.items.isEmpty) return;
    var index = 0;
    if (portion.id.startsWith('roti')) {
      final found = estimate.items.indexWhere(
        (item) =>
            FoodMatch.nonvegName(item.name) == false &&
            (item.name.toLowerCase().contains('roti') ||
                item.name.toLowerCase().contains('chapati')),
      );
      if (found >= 0) index = found;
    } else if (portion.id.startsWith('idli') ||
        portion.id.startsWith('dosa') ||
        portion.id == 'katori') {
      final needle = portion.id.startsWith('idli')
          ? 'idli'
          : portion.id.startsWith('dosa')
          ? 'dosa'
          : '';
      if (needle.isNotEmpty) {
        final found = estimate.items.indexWhere(
          (item) => item.name.toLowerCase().contains(needle),
        );
        if (found >= 0) index = found;
      }
    }
    setState(() => estimate = estimate.withGrams(index, portion.grams));
    final field = gramInputs[index];
    if (field != null && field.text != '${portion.grams}') {
      field.text = '${portion.grams}';
    }
  }

  void _oil(FatAnswer answer) {
    setState(() {
      oil = answer;
      estimate = estimate.copy(
        fatAnswered: true,
        addedFatG: AddedFat.grams(estimate.name, answer, estimate.portion),
      );
    });
  }

  bool get _calm => widget.gentle || widget.faith;

  void _shift(int minutes) =>
      setState(() => loggedAt = MealTiming.shift(loggedAt, minutes));

  @override
  Widget build(BuildContext context) {
    final status = estimate.status;
    final blocked = !estimate.canLog;
    final range = CalorieRange.of(
      estimate.calories,
      estimate.confidence,
      estimate.fatAnswered,
    );
    final reject = status == MealVisionStatus.reject;
    final ink = SnapColors.of(context).text;
    return FoodChrome(
      diet: widget.diet,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              physics: SnapScroll.physics,
              scrollCacheExtent: const ScrollCacheExtent.pixels(640),
              padding: const EdgeInsets.fromLTRB(
                SnapSpace.s4,
                SnapSpace.s2,
                SnapSpace.s4,
                SnapSpace.s4,
              ),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.draft.photo != null)
                      SnapPhoto(
                        bytes: widget.draft.photo,
                        size: 72,
                        radius: SnapRadius.recess,
                      )
                    else if (widget.diet == DietKind.unset)
                      const MealMark(size: 44)
                    else
                      DietMark(
                        nonveg: DietKindCodec.warm(widget.diet),
                        size: 44,
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reject
                                ? 'Not a meal'
                                : name.text.isEmpty
                                ? 'Meal'
                                : name.text,
                            style: SnapType.sectionTitle.copyWith(color: ink),
                          ),
                          const SizedBox(height: 6),
                          if (!reject)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: status == MealVisionStatus.review
                                    ? SnapTokens.fat.withValues(alpha: 0.16)
                                    : SnapTokens.fasting.withValues(
                                        alpha: 0.16,
                                      ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                status == MealVisionStatus.review
                                    ? 'Check this'
                                    : 'Ready',
                                style: TextStyle(
                                  color: status == MealVisionStatus.review
                                      ? SnapTokens.fat
                                      : SnapTokens.fasting,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (widget.onPinned != null)
                      Semantics(
                        button: true,
                        selected: pinned,
                        label: pinned ? 'Unpin meal' : 'Pin meal',
                        child: TapTarget(
                          key: const Key('meal-pin'),
                          onTap: () {
                            setState(() => pinned = !pinned);
                            widget.onPinned!(pinned);
                          },
                          child: Text(
                            pinned ? 'Pinned' : 'Pin',
                            style: SnapType.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (reject)
                  HairlineCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const MicroLabel('Not food', color: SnapTokens.error),
                        const SizedBox(height: 8),
                        Text(
                          estimate.rejectReason ?? 'This photo does not look like a meal. Add stays off, and this does not use a free scan.',
                          style: const TextStyle(height: 1.35),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (widget.onRetake != null)
                              FButton(
                                variant: .outline,
                                onPress: widget.onRetake,
                                child: const Text('Retake'),
                              ),
                            if (widget.onSearch != null)
                              FButton(
                                variant: .outline,
                                onPress: widget.onSearch,
                                child: const Text('Search'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (!_calm)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _pill('${range.low}–${range.high}', SnapTokens.meal),
                        _pill(
                          'P ${estimate.proteinG.round()}',
                          SnapTokens.meal,
                        ),
                        _pill(
                          'C ${estimate.carbsG.round()}',
                          SnapColors.of(context).text,
                        ),
                        _pill('F ${estimate.fatG.round()}', SnapTokens.fat),
                      ],
                    ),
                  const SizedBox(height: 12),
                  FTextField(
                    control: .managed(controller: name),
                    label: const Text('Name'),
                  ),
                  if (widget.suggestions.isNotEmpty) ...[
                    const SizedBox(height: SnapSpace.s3),
                    Text(
                      _calm ? 'Other names that fit.' : 'Other names that fit. The percent is a name match.',
                      style: SnapType.caption.copyWith(
                        color: SnapColors.of(context).label,
                      ),
                    ),
                    const SizedBox(height: SnapSpace.s2),
                    Wrap(
                      key: const Key('food-suggestions'),
                      spacing: SnapSpace.s2,
                      runSpacing: SnapSpace.s2,
                      children: [
                        for (final hit in widget.suggestions)
                          PillButton(
                            label: _calm
                                ? hit.dish.english
                                : '${hit.dish.english} · ${(hit.nameMatch * 100).round()}%',
                            selected: false,
                            onPress: () => _useSuggestion(hit),
                          ),
                      ],
                    ),
                  ],
                  if (MealOrigin.label(estimate.source) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: SnapSpace.s2),
                      child: Text(
                        MealOrigin.label(estimate.source)!,
                        key: const Key('meal-origin'),
                        style: SnapType.caption.copyWith(
                          color: SnapColors.of(context).label,
                        ),
                      ),
                    ),
                  if (!_calm &&
                      estimate.source == 'grok' &&
                      estimate.confidence > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: SnapSpace.s2),
                      child: Text(
                        '${(estimate.confidence * 100).round()}% from the photo',
                        style: SnapType.caption.copyWith(
                          color: SnapColors.of(context).label,
                        ),
                      ),
                    ),
                  const SizedBox(height: SnapSpace.s4),
                  const MicroLabel('Portion'),
                  const SizedBox(height: SnapSpace.s2),
                  Wrap(
                    spacing: SnapSpace.s2,
                    runSpacing: SnapSpace.s2,
                    children: [
                      for (final portion in PortionScale.steps)
                        PillButton(
                          label: _calm
                              ? PortionScale.calmLabel(portion)
                              : PortionScale.label(portion),
                          selected: PortionScale.selected(
                            estimate.portion,
                            portion,
                          ),
                          onPress: () {
                            unawaited(
                              HapticsService.play(
                                context,
                                SnapHaptic.selection,
                                enabled: true,
                              ),
                            );
                            setState(
                              () => estimate = estimate.copy(
                                portion: portion,
                                addedFatG: oil == null
                                    ? 0
                                    : AddedFat.grams(
                                        estimate.name,
                                        oil!,
                                        portion,
                                      ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: SnapSpace.s2),
                  Text(
                    _calm
                        ? 'Scales the plate.'
                        : 'Scales the plate. Grams stay editable on each item.',
                    style: SnapType.caption.copyWith(
                      color: SnapColors.of(context).label,
                    ),
                  ),
                  const SizedBox(height: SnapSpace.s3),
                  for (var i = 0; i < estimate.items.length; i++) _item(i),
                  if (estimate.items.length < MealItems.max)
                    FButton(
                      variant: .outline,
                      onPress: () => setState(() {
                        estimate = estimate.copy(
                          items: [
                            ...estimate.items,
                            const MealItem(
                              name: 'Food',
                              grams: 100,
                              kcal: 0,
                              p: 0,
                              c: 0,
                              f: 0,
                              macrosKnown: false,
                            ),
                          ],
                        );
                        itemNames.add(TextEditingController(text: 'Food'));
                      }),
                      child: const Text('Add item'),
                    ),
                  const SizedBox(height: SnapSpace.s4),
                  const MicroLabel('Added oil'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final answer in FatAnswer.values)
                        PillButton(
                          label: switch (answer) {
                            FatAnswer.none => 'None',
                            FatAnswer.little => 'Little',
                            FatAnswer.lot => 'A lot',
                          },
                          selected: oil == answer,
                          onPress: () => _oil(answer),
                        ),
                    ],
                  ),
                  if (oil == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Oil stays at none until you choose.',
                        style: TextStyle(
                          color: SnapColors.of(context).label,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: SnapSpace.s4),
                  const MicroLabel('When'),
                  const SizedBox(height: SnapSpace.s2),
                  Wrap(
                    spacing: SnapSpace.s2,
                    runSpacing: SnapSpace.s2,
                    children: [
                      for (final slot in MealSlot.values)
                        PillButton(
                          key: Key('meal-slot-${slot.name}'),
                          label: MealTiming.slotLabel(slot, calm: _calm),
                          selected: MealTiming.slotOf(loggedAt) == slot,
                          onPress: () => setState(
                            () => loggedAt = MealTiming.onSlot(loggedAt, slot),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: SnapSpace.s2),
                  Wrap(
                    spacing: SnapSpace.s2,
                    runSpacing: SnapSpace.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FButton(
                        key: const Key('meal-time-earlier'),
                        variant: .outline,
                        mainAxisSize: .min,
                        onPress: () => _shift(_calm ? -30 : -15),
                        child: const Text('Earlier'),
                      ),
                      Text(
                        MealTiming.whenLabel(loggedAt, calm: _calm),
                        key: const Key('meal-when'),
                        style: _calm
                            ? SnapType.body
                            : SnapType.figures(SnapType.body),
                      ),
                      FButton(
                        key: const Key('meal-time-later'),
                        variant: .outline,
                        mainAxisSize: .min,
                        onPress: () => _shift(_calm ? 30 : 15),
                        child: const Text('Later'),
                      ),
                    ],
                  ),
                  const SizedBox(height: SnapSpace.s3),
                  FTextField(
                    key: const Key('meal-note'),
                    control: .managed(controller: note),
                    label: Text(
                      FastTone.noteLabel(
                        gentle: widget.gentle,
                        faith: widget.faith,
                      ),
                    ),
                  ),
                  const SizedBox(height: SnapSpace.s4),
                  const MicroLabel('Usual amounts'),
                  const SizedBox(height: SnapSpace.s2),
                  Wrap(
                    key: const Key('quick-portions'),
                    spacing: SnapSpace.s2,
                    runSpacing: SnapSpace.s2,
                    children: [
                      for (final portion in PlatePortion.forMeal(estimate.name))
                        PillButton(
                          label: _calm ? portion.calmLabel : portion.label,
                          selected:
                              portion.share != null &&
                              (estimate.portion - portion.share!).abs() < 0.05,
                          onPress: () => _applyPortion(portion),
                        ),
                    ],
                  ),
                  if (!_calm)
                    Padding(
                      padding: const EdgeInsets.only(top: SnapSpace.s2),
                      child: Text(
                        HouseholdMeasures.caption,
                        maxLines: 3,
                        style: SnapType.caption.copyWith(
                          color: SnapColors.of(context).label,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              12 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Row(
              children: [
                if (!_calm)
                  Expanded(
                    child: Text(
                      '${estimate.calories} kcal',
                      style: SnapType.figures(SnapType.body)
                          .copyWith(color: ink),
                    ),
                  ),
                SnapButton(
                  key: const Key('meal-add'),
                  label: _saving ? 'Saving' : 'Add',
                  onPress: blocked || _saving
                      ? null
                      : () {
                          setState(() => _saving = true);
                          _applyNames();
                          final named = estimate.copy(
                            nameOverride: name.text.trim().isEmpty
                                ? estimate.name
                                : name.text.trim(),
                          );
                          widget.onSave(
                            MealEdit(
                              estimate: named.copy(
                                addedFatG: oil == null ? 0 : named.addedFatG,
                                fatAnswered: oil != null,
                              ),
                              loggedAt: loggedAt,
                              note: note.text.trim(),
                            ),
                          );
                          if (mounted) setState(() => _saving = false);
                        },
                ),
              ],
            ),
          ),
          if (widget.onDelete != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SnapButton(
                variant: .destructive,
                onPress: widget.onDelete,
                label: 'Delete meal',
              ),
            ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: SnapColors.of(context).sheet,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: SnapColors.of(context).hairline),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  String _gramsLabel(int grams) {
    if ((estimate.portion - 1).abs() < 0.05) return '$grams g';
    return '$grams g · ${(grams * estimate.portion).round()} g';
  }

  void _nudge(int index, int delta) {
    final item = estimate.items[index];
    final next = item.grams + delta;
    setState(() => estimate = estimate.withGrams(index, next));
    final field = gramInputs[index];
    if (field != null && field.text != '$next') field.text = '$next';
  }

  Widget _step(int index, int delta, String glyph) {
    return GestureDetector(
      onTap: () => _nudge(index, delta),
      onLongPressStart: (_) {
        _hold?.cancel();
        _hold = holdRepeat(() => _nudge(index, delta));
      },
      onLongPressEnd: (_) => _hold?.cancel(),
      onLongPressCancel: () => _hold?.cancel(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Text(glyph, style: SnapType.sectionTitle),
      ),
    );
  }

  Widget _item(int index) {
    final item = estimate.items[index];
    final expanded = open.contains(index);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('item-$index-${item.name}-${item.grams}'),
        background: ColoredBox(
          color: SnapTokens.pause.withValues(alpha: 0.25),
          child: const Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: EdgeInsets.only(right: 12),
              child: Text('Remove'),
            ),
          ),
        ),
        onDismissed: (_) {
          final removed = estimate.items[index];
          final label = itemNames[index].text;
          setState(() {
            _removed = removed;
            _removedAt = index;
            _removedName = label;
            final next = [...estimate.items]..removeAt(index);
            itemNames.removeAt(index).dispose();
            open.remove(index);
            estimate = estimate.copy(items: next);
          });
        },
        child: HairlineCard(
          soft: true,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => setState(
                  () => expanded ? open.remove(index) : open.add(index),
                ),
                child: Row(
                  children: [
                    DietMark(
                      nonveg: DietMarks.ofName(
                        itemNames[index].text.isEmpty
                            ? item.name
                            : itemNames[index].text,
                      ),
                    ),
                    const SizedBox(width: SnapSpace.s2),
                    Expanded(
                      child: Text(
                        itemNames[index].text.isEmpty
                            ? item.name
                            : itemNames[index].text,
                        style: SnapType.body.copyWith(
                          color: SnapColors.of(context).text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  _step(index, -10, '−'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      _calm ? 'Portion' : _gramsLabel(item.grams),
                      style:
                          (_calm
                                  ? SnapType.body
                                  : SnapType.figures(SnapType.body))
                              .copyWith(color: SnapColors.of(context).text),
                    ),
                  ),
                  _step(index, 10, '+'),
                ],
              ),
              if (expanded) ...[
                FTextField(
                  control: .managed(controller: itemNames[index]),
                  label: const Text('Item'),
                ),
                if (!_calm) ...[
                  const SizedBox(height: 8),
                  FTextField(
                    control: .managed(
                      controller: _gramInput(index, item.grams),
                    ),
                    label: const Text('Grams'),
                    keyboardType: TextInputType.number,
                  ),
                  if (_gramInput(index, item.grams).text.isNotEmpty &&
                      int.tryParse(_gramInput(index, item.grams).text) == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Enter grams as a whole number.',
                        style: TextStyle(color: SnapTokens.fat, fontSize: 12),
                      ),
                    ),
                ],
                if (!_calm && item.macrosKnown)
                  Text(
                    'Protein ${item.p.toStringAsFixed(0)} g   Carbs ${item.c.toStringAsFixed(0)} g   Fat ${item.f.toStringAsFixed(0)} g',
                    style: SnapType.figures(
                      SnapType.caption.copyWith(
                        color: SnapColors.of(context).label,
                      ),
                    ),
                  ),
                if (!item.macrosKnown)
                  const Text(
                    'Enter macros before adding.',
                    style: TextStyle(color: SnapTokens.fat, fontSize: 12),
                  ),
              ],
              if (_removed != null)
                Row(
                  children: [
                    const Expanded(child: Text('Item removed')),
                    GestureDetector(
                      onTap: () {
                        final item = _removed;
                        final at = _removedAt;
                        final label = _removedName;
                        if (item == null || at == null || label == null) return;
                        setState(() {
                          final next = [...estimate.items]
                            ..insert(at.clamp(0, estimate.items.length), item);
                          itemNames.insert(
                            at.clamp(0, itemNames.length),
                            TextEditingController(text: label),
                          );
                          estimate = estimate.copy(items: next);
                          _removed = null;
                        });
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Undo'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
