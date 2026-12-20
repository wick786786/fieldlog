import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'visit_controller.dart';
import 'visits.dart';

class LogVisit extends StatefulWidget {
  const LogVisit({super.key});
  @override
  State<LogVisit> createState() => _LogVisitState();
}

class _LogVisitState extends State<LogVisit> {
  final shop = TextEditingController();
  final note = TextEditingController();
  final form = GlobalKey<FormState>();
  Outcome? outcome;
  bool saving = false, submitted = false, failed = false;

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> close() async {
    if (saving) return;
    if (shop.text.isNotEmpty || note.text.isNotEmpty || outcome != null) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog.adaptive(
          title: const Text('Discard this visit?'),
          content: const Text('Your changes will be lost.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep editing')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Discard', style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> save() async {
    if (saving) return;
    setState(() {
      submitted = true;
      failed = false;
    });
    if (!form.currentState!.validate() || outcome == null) {
      FocusScope.of(context).unfocus();
      return;
    }
    setState(() => saving = true);
    try {
      await Get.find<VisitController>().save(
        Visit(shop.text.trim(), outcome!, note.text.trim(), DateTime.now()),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          failed = true;
        });
      }
      return;
    }
    HapticFeedback.lightImpact();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: CloseButton(onPressed: close),
          title: const Text('Log visit'),
          centerTitle: true,
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: AbsorbPointer(
                  absorbing: saving,
                  child: Form(
                    key: form,
                    child: ListView(
                      padding: const EdgeInsets.all(gutter),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        Text('Shop name', style: t.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: shop,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.organizationName],
                          decoration: const InputDecoration(
                            hintText: 'Enter shop name',
                            prefixIcon: Icon(Icons.storefront_outlined),
                          ),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) =>
                              value == null || value.trim().isEmpty ? 'Enter a shop name.' : null,
                        ),
                        const SizedBox(height: 24),
                        Text('Outcome', style: t.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        LayoutBuilder(
                          builder: (context, size) {
                            final wide =
                                size.maxWidth >= 330 && MediaQuery.textScalerOf(context).scale(16) <= 18;
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final option in Outcome.values)
                                  SizedBox(
                                    width: wide ? (size.maxWidth - 8) / 2 : size.maxWidth,
                                    child: Semantics(
                                      selected: option == outcome,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          alignment: Alignment.centerLeft,
                                          minimumSize: const Size(0, 56),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          shape: const RoundedRectangleBorder(borderRadius: corners),
                                          foregroundColor: option == outcome ? c.primary : c.onSurface,
                                          backgroundColor: option == outcome
                                              ? c.primaryContainer
                                              : c.surfaceContainerLowest,
                                          side: BorderSide(
                                            color: option == outcome ? c.primary : c.outlineVariant,
                                          ),
                                        ),
                                        icon: Icon(
                                          option == outcome
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_off,
                                          size: 20,
                                        ),
                                        label: Text(option.label),
                                        onPressed: () {
                                          FocusScope.of(context).unfocus();
                                          HapticFeedback.selectionClick();
                                          setState(() => outcome = option);
                                        },
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        if (submitted && outcome == null)
                          Text('Choose an outcome.', style: TextStyle(color: c.error)),
                        const SizedBox(height: 24),
                        Text.rich(
                          TextSpan(
                            text: 'Note',
                            style: t.textTheme.titleMedium,
                            children: [TextSpan(text: '   Optional', style: t.textTheme.bodyMedium)],
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: note,
                          minLines: 4,
                          maxLines: 8,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(hintText: 'What happened during the visit?'),
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Icon(Icons.phonelink_lock_outlined, size: 18),
                            SizedBox(width: 8),
                            Expanded(child: Text('Saved on this phone first. Syncs automatically.')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (failed)
                Text('Could not save. Check phone storage and retry.', style: TextStyle(color: c.error)),
              Footer(
                FilledButton(
                  onPressed: saving ? null : save,
                  child: saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save visit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
