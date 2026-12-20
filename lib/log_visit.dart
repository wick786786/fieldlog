import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'shop_photo.dart';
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
  Uint8List? photo;
  String? photoError;
  bool picking = false;
  bool saving = false, submitted = false, failed = false;

  Future<void> pick(ImageSource source) async {
    if (picking || saving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      picking = true;
      photoError = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file != null) {
        final bytes = await readPhoto(file);
        if (mounted) setState(() => photo = bytes);
      }
    } on FormatException {
      photoError = 'Choose a smaller photo or take another one.';
    } catch (_) {
      photoError = source == ImageSource.camera
          ? 'Camera unavailable. Check camera access or choose a photo from Gallery.'
          : 'Could not open this photo. Try another image or check photo access.';
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> close() async {
    if (saving || picking) return;
    if (shop.text.isNotEmpty || note.text.isNotEmpty || outcome != null || photo != null) {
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
    if (saving || picking) return;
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
        photo: photo,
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
                  absorbing: saving || picking,
                  child: Form(
                    key: form,
                    child: ListView(
                      padding: const EdgeInsets.all(gutter),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        Text('Shop name', style: t.textTheme.titleMedium),
                        TextFormField(
                          controller: shop,
                          style: t.textTheme.titleLarge,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.organizationName],
                          decoration: const InputDecoration(hintText: 'Enter shop name'),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) =>
                              value == null || value.trim().isEmpty ? 'Enter a shop name.' : null,
                        ),
                        const SizedBox(height: 24),
                        Text('Outcome', style: t.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final option in Outcome.values)
                              Semantics(
                                selected: option == outcome,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    foregroundColor: option == outcome ? c.onPrimary : c.onSurface,
                                    backgroundColor: option == outcome
                                        ? c.primary
                                        : c.onSurface.withValues(alpha: .055),
                                  ),
                                  icon: Icon(
                                    option == outcome
                                        ? LucideIcons.check
                                        : switch (option) {
                                            Outcome.order => LucideIcons.shoppingBag,
                                            Outcome.followUp => LucideIcons.calendarClock,
                                            Outcome.noOrder => LucideIcons.circleMinus,
                                            Outcome.closed => LucideIcons.doorClosed,
                                          },
                                    size: 18,
                                  ),
                                  label: Text(option.label),
                                  onPressed: () {
                                    FocusScope.of(context).unfocus();
                                    HapticFeedback.selectionClick();
                                    setState(() => outcome = option);
                                  },
                                ),
                              ),
                          ],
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
                          minLines: 2,
                          maxLines: 8,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(hintText: 'What happened during the visit?'),
                        ),
                        const SizedBox(height: 16),
                        Text.rich(
                          TextSpan(
                            text: 'Shop front',
                            style: t.textTheme.titleMedium,
                            children: [TextSpan(text: '   Optional', style: t.textTheme.bodyMedium)],
                          ),
                        ),
                        const SizedBox(height: 12),
                        PhotoEditor(
                          bytes: photo,
                          pick: pick,
                          remove: () => setState(() {
                            photo = null;
                            photoError = null;
                          }),
                        ),
                        if (picking) const LinearProgressIndicator(),
                        if (photoError != null) Text(photoError!, style: TextStyle(color: c.error)),
                      ],
                    ),
                  ),
                ),
              ),
              if (failed)
                Text('Could not save. Check phone storage and retry.', style: TextStyle(color: c.error)),
              Footer(
                FilledButton(
                  onPressed: saving || picking ? null : save,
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
