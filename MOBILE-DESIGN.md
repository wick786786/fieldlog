# Fieldlog on mobile

## App read

A field agent needs a short, one-handed workflow in changing light and unreliable coverage. iOS and Android share a Flutter interface. The design uses the mobile-design-system and mobile-taste principles with Flutter controls and native platform transitions.

Expression 5 pairs an editorial serif heading with Lucide line icons and a two-tone storefront illustration on empty days. Motion 3 keeps transitions brief. Density 5 lets a shop name, result, note and upload state stay together. Rows grow with the content.

## Navigation

Today → Log visit is one tap. The full-screen form has a close button. Closing or using system back with an edited draft asks for confirmation. Save returns to Today after the local write. The system camera or gallery opens on demand. Tap a saved photo to zoom or close the full-screen preview. No tabs or deep links. Pull to refresh or tap the sync control to check the queue.

## Design System

[Theme source](lib/theme.dart)

| Role | Light | Dark |
| --- | --- | --- |
| Background | #FAFAF6 | #101918 |
| Raised surface | #FFFFFF | #192523 |
| Primary text | #132F29 | #EEF6F4 |
| Muted text | #536762 | #AEC1BC |
| Accent | #145E50 | #77DACA |
| Selected and offline fill | #E1EFE6 | #193E38 |
| Border | #D6E1DE | #354643 |
| Error | #AC3229 | #FFB4AC |

### Safe choices

- System serif at 42 for display, system sans at 22 for a short heading, 17 for field labels, 16 for body and 14 for captions. Body follows the OS scale. The primary action caps scaling at 1.4.
- Spacing uses 4, 8, 12, 16, 20, 24 and 32 logical pixels with 20 at the screen edges. Underlined fields, stadium-shaped actions and a 20 radius for photos and notices. Full circles mark timeline events.
- Flat content on both systems with platform dialog elevation. Lucide regular line icons accompany action labels. Controls use built-in press feedback, selection haptics on outcomes and a light impact after local save.
- The outcome choices wrap to fit their labels. Selected options gain a check and a solid fill. The primary action stays above the keyboard. No decorative motion.

### Risks

1. Teal gives Fieldlog a recognizable signal, but color alone can be hard to read outdoors. Each state has text and an icon. The dark theme uses a lighter accent.
2. A timeline helps agents scan visits in order but takes horizontal space. Long names wrap. The time stays beside the name and notes can occupy multiple lines.
3. A large photo preview adds scrolling. Photos load on demand and have a fixed preview height. Tap to inspect the full frame.

The app reads SQLite before rendering Today. A database error offers retry. An offline banner explains deferred sync. Neither a failed upload nor a disconnected network blocks a new visit.
