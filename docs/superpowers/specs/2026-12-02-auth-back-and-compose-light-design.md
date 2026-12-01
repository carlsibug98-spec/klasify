# Auth back buttons and compose light theme — design

Date: 2026-12-02
Status: implementing

## Context

The sign-in and sign-up screens are pushed routes (from Profile, and sign-up
from sign-in) but show no visible back affordance; Android's system Back works,
yet a first-time user has no on-screen escape. The class editor
(`EditClassScreen`, used for both Add class and Edit class) was converted to a
theme-aware `ComposeColors` palette, but several foreground colors were left as
`Colors.white`. On a light system theme the header title, back arrow, typed
field text, selected day chip, and time values disappear into the light
surface. The rendered phone screen shows a blank header and empty time tiles.

## Requirements

- Both auth screens get a 48 dp Material back button that pops the route.
- Every foreground on a compose surface remains legible in both themes.
- Dark mode keeps its current look; dialogs and action buttons are unchanged.

## Approach

1. Add a header row to each auth screen: a keyed `IconButton` with
   `Icons.arrow_back_rounded`, tooltip/semantics "Go back", then the existing
   "Klasify" wordmark. Reduce the following gap so the headline keeps its
   current position.
2. Add an `onSurface` token to `ComposePalette` (dark `0xFFFFFFFF`, light
   `0xFF1A1A1A`) and use it for the editor header, text fields, selected day
   chip background, and time values. The selected chip keeps inverted text, so
   it reads black-on-white in dark mode and white-on-black in light mode.
3. Leave the white save buttons, red delete button, and white discard dialog
   alone: they already carry their own contrasting foregrounds.
4. On the import-success card, stack the two follow-ups full width instead of
   a left-aligned `Wrap`; the screenshot showed most of the card empty on the
   right. Both actions keep their order, labels, and callbacks.
5. The pinned week header is a `SliverPersistentHeaderDelegate` whose
   `shouldRebuild` compared only day data. A theme switch therefore left its
   `Material` painted with the previous scheme's white surface — a white strip
   across the dark Week screen. Always rebuild this one-row delegate so its
   surface and ink come from the current `ColorScheme`.

## Verification

- Widget tests: back button pops each auth screen; light-theme editor renders
  the new token instead of `Colors.white`.
- On-device screenshots in light mode for Add class, Edit class, sign-in and
  sign-up; restore the original night setting afterward.
- `flutter analyze`, full suite, CI release.
