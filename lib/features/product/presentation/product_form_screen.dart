import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/models/product.dart';
import '../../../core/photos/photo_store.dart';
import '../../../core/strings.dart';
import '../../../core/widgets/photo_field.dart';
import '../../label_ocr/presentation/scan_label.dart';
import '../domain/product_draft.dart';
import 'product_providers.dart';

/// Creates a user product, or edits one (also a correction of an Open Food
/// Facts product, saved as the user's own version). Pops with the saved
/// [Product], with [deleted] when the product was deleted, or with null
/// when the user went back.
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.initial, this.barcode});

  static const deleted = #deleted;

  /// Product to edit; null creates a new one.
  final Product? initial;

  /// Barcode to pre-fill for a new product (e.g. after a failed scan).
  final String? barcode;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  late final ProductDraft _start = widget.initial == null
      ? ProductDraft(barcode: widget.barcode ?? '')
      : ProductDraft.fromProduct(widget.initial!);

  late final _name = TextEditingController(text: _start.name);
  late final _brand = TextEditingController(text: _start.brand);
  late final _barcode = TextEditingController(text: _start.barcode);
  late final _kcal = TextEditingController(text: _start.kcal);
  late final _protein = TextEditingController(text: _start.protein);
  late final _fat = TextEditingController(text: _start.fat);
  late final _carbs = TextEditingController(text: _start.carbs);
  late final _serving = TextEditingController(text: _start.servingQuantity);
  late final _package = TextEditingController(text: _start.packageQuantity);
  late NutritionUnit _unit = _start.unit;
  late String? _photoPath = widget.initial?.photoPath;

  bool _submitted = false;
  bool _saving = false;

  /// Fields filled from a label photo and not edited since.
  final _fromLabel = <ProductField>{};

  bool get _editing => widget.initial != null;

  List<TextEditingController> get _controllers => [
    _name,
    _brand,
    _barcode,
    _kcal,
    _protein,
    _fat,
    _carbs,
    _serving,
    _package,
  ];

  ProductDraft get _draft => ProductDraft(
    name: _name.text,
    brand: _brand.text,
    barcode: _barcode.text,
    unit: _unit,
    kcal: _kcal.text,
    protein: _protein.text,
    fat: _fat.text,
    carbs: _carbs.text,
    servingQuantity: _serving.text,
    packageQuantity: _package.text,
  );

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final draft = _draft;
    if (!draft.isValid || _saving) return;
    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(userProductControllerProvider)
          .save(
            draft
                .toProduct(id: widget.initial?.barcode)
                .copyWith(
                  photoPath: _photoPath,
                  clearPhoto: _photoPath == null,
                ),
          );
      final oldPhoto = widget.initial?.photoPath;
      if (oldPhoto != _photoPath) {
        await ref.read(photoStoreProvider).delete(oldPhoto);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.productSaved)));
      Navigator.of(context).pop(saved);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(S.genericError)));
      }
    }
  }

  Future<void> _scanLabel() async {
    final result = await scanNutritionLabel(context, ref);
    if (result == null || !mounted) return;
    final n = result.nutriments;
    setState(() {
      for (final (field, controller, value) in [
        (ProductField.kcal, _kcal, n.kcal),
        (ProductField.protein, _protein, n.protein),
        (ProductField.fat, _fat, n.fat),
        (ProductField.carbs, _carbs, n.carbs),
      ]) {
        if (value == null) continue;
        controller.text = formatNumber(value);
        _fromLabel.add(field);
      }
    });
  }

  Future<void> _delete() async {
    final product = widget.initial!;
    final confirmed = await confirmDeleteProduct(context, product);
    if (!confirmed || !mounted) return;
    await ref.read(userProductControllerProvider).delete(product.barcode);
    await ref.read(photoStoreProvider).delete(product.photoPath);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(S.productDeleted)));
    Navigator.of(context).pop(ProductFormScreen.deleted);
  }

  String? _error(
    Map<ProductField, ProductFieldError> errors,
    ProductField field,
    TextEditingController controller, {
    num? max,
  }) {
    final error = errors[field];
    if (error == null) return null;
    // Before the first save attempt, only flag what the user typed wrong.
    if (!_submitted &&
        (error == ProductFieldError.required || controller.text.isEmpty)) {
      return null;
    }
    return S.fieldError(error, max: max);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errors = _draft.validate();
    final isUserProduct = widget.initial?.isUserProduct ?? false;

    Widget number(
      TextEditingController controller,
      String label,
      ProductField field, {
      required num max,
      String? suffix,
    }) => TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        helperText: _fromLabel.contains(field) ? S.fromLabel : null,
        errorText: _error(errors, field, controller, max: max),
      ),
      onChanged: (_) => setState(() => _fromLabel.remove(field)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? S.editProduct : S.newProduct),
        actions: [
          if (isUserProduct)
            IconButton(
              tooltip: S.deleteProduct,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      // A short form: build it whole (a lazy ListView would drop fields).
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_editing && !isUserProduct)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  S.correctionNote,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            _FormCard(
              children: [
                PhotoField(
                  path: _photoPath,
                  onChanged: (path) => setState(() => _photoPath = path),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: S.productNameField,
                    errorText: _error(errors, ProductField.name, _name),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                TextField(
                  controller: _brand,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: S.brandField),
                ),
                TextField(
                  controller: _barcode,
                  enabled: !_editing,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: S.barcodeField,
                    errorText: _error(errors, ProductField.barcode, _barcode),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                Text(S.unitField, style: theme.textTheme.titleSmall),
                SegmentedButton<NutritionUnit>(
                  segments: [
                    for (final unit in NutritionUnit.values)
                      ButtonSegment(value: unit, label: Text(S.unitName(unit))),
                  ],
                  selected: {_unit},
                  onSelectionChanged: (s) => setState(() => _unit = s.single),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _FormCard(
              title: S.per100(_unit),
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : _scanLabel,
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: const Text(S.scanLabel),
                ),
                number(
                  _kcal,
                  S.kcalField,
                  ProductField.kcal,
                  max: ProductLimits.kcal,
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: number(
                        _protein,
                        S.proteinField,
                        ProductField.protein,
                        max: ProductLimits.macro,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: number(
                        _fat,
                        S.fatField,
                        ProductField.fat,
                        max: ProductLimits.macro,
                      ),
                    ),
                  ],
                ),
                number(
                  _carbs,
                  S.carbsField,
                  ProductField.carbs,
                  max: ProductLimits.macro,
                ),
                Text(
                  S.emptyMeansNoData,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _FormCard(
              title: S.portionsSection,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: number(
                        _serving,
                        S.servingField(_unit),
                        ProductField.servingQuantity,
                        max: ProductLimits.quantity,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: number(
                        _package,
                        S.packageField(_unit),
                        ProductField.packageQuantity,
                        max: ProductLimits.quantity,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check_rounded),
              label: const Text(S.save),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks before deleting a user product.
Future<bool> confirmDeleteProduct(BuildContext context, Product product) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(S.deleteProduct),
      content: Text(S.deleteProductConfirm(product.name ?? S.unnamedProduct)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(S.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(S.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}

class _FormCard extends StatelessWidget {
  const _FormCard({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(title!, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
