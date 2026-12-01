# Auth back buttons and compose light theme — plan

Spec: `docs/superpowers/specs/2026-12-02-auth-back-and-compose-light-design.md`

## Steps

1. **Palette** — add `onSurface` to `ComposePalette` and `ComposeColors`; tests.
2. **Editor** — replace the six hardcoded white foregrounds in
   `edit_class_screen.dart` with the token; light-theme widget test.
3. **Auth headers** — add keyed back buttons to `login_screen.dart` and
   `signup_screen.dart`; widget tests for navigation and button size.
4. **Import card** — make the two follow-up buttons stretch across the card;
   assert both button widths in `import_widgets_test.dart`.
5. **Pinned header** — make `SelectedDayHeaderDelegate.shouldRebuild` always
   return true; add the failing-then-passing delegate test in
   `selected_day_header_theme_test.dart`.
5. **Verify** — `flutter analyze`; full suite; push so CI publishes a release;
   install on the TECNO LJ6 and capture both themes on all four screens.

## Acceptance

- A visible 48 dp back button on both auth screens pops to the previous route.
- In light mode the editor header, fields, selected day chip, and time values
  are readable; dark mode is unchanged.
- No golden files need updating.
