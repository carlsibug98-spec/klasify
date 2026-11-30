# Klasify - Exhaustive Codebase Index

Generated from the current `main` tree. This is a file-and-route reference, not a narrative: for guided paths, use the three `.tours/*.tour` files (architecture, feature flows, API/database integration); for the long-form story, use `docs/APP_WALKTHROUGH.md`.

## Counts

| Area | Count |
|---|---:|
| `lib/**/*.dart` | 164 |
| `php-backend/**/*.php` | 19 |
| `test/**/*_test.dart` | 109 |
| Localization ARB files | 0 |
| Backend routes | 19 |

## Top-level map

| Path | Purpose |
|---|---|
| `lib/` | Flutter application: UI, services, data, feature slices, theme and utils |
| `php-backend/` | Optional self-hosted PHP/MySQL sync and admin backend |
| `test/` | Flutter unit, widget, golden and architecture tests |
| `docs/` | Specs, ADRs, walkthrough, governance, API contract, release docs |
| `tool/` | OCR benchmark and validation harnesses |
| `.tours/` | CodeTour walkthroughs anchored to real files |
| `.github/workflows/ci.yml` | Analyze, test, build profile APK and release artifact |
| `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` | Platform runner configuration |
| `pubspec.yaml`, `analysis_options.yaml` | Dependencies, SDK constraints and lint rules |

## Backend API routes

Source: `php-backend/index.php`. Method + regex + handler, verbatim.

| Method | Path pattern | Handler |
|---|---|---|
| POST | `#^/auth/register$#` | auth_register |
| POST | `#^/auth/login$#` | auth_login |
| POST | `#^/auth/google$#` | auth_google |
| POST | `#^/auth/refresh$#` | auth_refresh |
| PATCH | `#^/auth/me$#` | auth_update_me |
| POST | `#^/auth/change-password$#` | auth_change_password |
| POST | `#^/auth/forgot-password$#` | auth_forgot_password |
| POST | `#^/auth/reset-password$#` | auth_reset_password |
| DELETE | `#^/auth/account$#` | auth_delete_account |
| POST | `#^/sync/push$#` | sync_push |
| GET | `#^/sync/pull$#` | sync_pull |
| GET | `#^/admin/users$#` | admin_list_users |
| PATCH | `#^/admin/users/([^/]+)/role$#` | admin_set_role |
| PATCH | `#^/admin/users/([^/]+)/department$#` | admin_set_department |
| GET | `#^/admin/office-statuses$#` | admin_list_offices |
| PATCH | `#^/admin/office-statuses/([^/]+)$#` | admin_update_office |
| POST | `#^/admin/offices$#` | admin_add_office |
| PATCH | `#^/admin/offices/([^/]+)$#` | admin_rename_office |
| DELETE | `#^/admin/offices/([^/]+)$#` | admin_retire_office |

## Flutter source index (`lib/`)

| File | Purpose |
|---|---|
| `lib/data/app_database.dart` | Owns the SQLite connection, schema, and migrations. |
| `lib/data/database_helper.dart` | Change-notifying facade over the Klasify data layer. |
| `lib/data/db_timestamps.dart` | UTC timestamp for every local sync mutation. |
| `lib/data/local_scope.dart` | Which SQLite file is active right now. |
| `lib/data/repositories/class_repository.dart` | Persistence for saved classes.  Status rows are tombstoned here as part of the class lifecycle: deleting, replacing, or restoring a class must keep... |
| `lib/data/repositories/event_repository.dart` | Persistence for school and personal events. |
| `lib/data/repositories/office_repository.dart` | The last-known office availability cache. |
| `lib/data/repositories/status_repository.dart` | Persistence for per-class status ranges (finished, not attending, cancelled), including their server mappings and tombstones. |
| `lib/data/repositories/sync_repository.dart` | Cross-aggregate cleanup and the per-file sync identity. |
| `lib/data/validation/class_rules.dart` | Validates one class row before it reaches SQLite. |
| `lib/data/validation/event_rules.dart` | Validates one event row before it reaches SQLite. |
| `lib/features/auth/application/change_password.dart` | Changes the password, then drops the session the server just revoked. |
| `lib/features/auth/application/delete_account.dart` | Deletes the server account and clears the local session. |
| `lib/features/auth/application/refresh_session.dart` | What happened to a silent refresh attempt. |
| `lib/features/auth/application/sign_in.dart` | A local scope switch failed after the server accepted the credentials. |
| `lib/features/auth/application/update_profile.dart` | PATCH /auth/me followed by a local user refresh. |
| `lib/features/auth/data/admin_api.dart` | Admin endpoints: users, roles, departments, and office availability. |
| `lib/features/auth/data/auth_api.dart` | HTTP client for the auth endpoints: register, login, Google, refresh, profile, password reset/change and account deletion. |
| `lib/features/auth/data/local_account_scope.dart` | Adapts the app-wide scope service to the auth port. |
| `lib/features/auth/data/session_store.dart` | Owns the persisted session: secure-storage keys, the in-memory user map, and the JWT expiry. |
| `lib/features/auth/domain/entities/auth_policy.dart` | Whether a stored session should be refreshed before its next use. |
| `lib/features/auth/domain/entities/auth_types.dart` | Typed auth API error: the backend message plus its semantic code, so screens can branch on codes (EMAIL_EXISTS, INVALID_CREDENTIALS, ...) without p... |
| `lib/features/auth/domain/repositories/auth_ports.dart` | Auth endpoints the sign-in and session use cases need. |
| `lib/features/schedule_import/import_route_cache.dart` | Keeps an in-progress import route mounted while the user visits Today. |
| `lib/features/schedule_import/import_schedule_screen.dart` | The reason the import review raised its warnings. |
| `lib/features/schedule_import/models/import_draft.dart` | One parsed class row awaiting review before it is saved. |
| `lib/features/schedule_import/models/import_mode.dart` | How a reviewed import applies to the saved schedule. |
| `lib/features/schedule_import/services/import_save_service.dart` | What happened after the reviewed rows were committed. |
| `lib/features/schedule_import/services/ocr_image_preprocessor.dart` | Prepares a captured image for OCR: thresholding, deskew and raster sizing on an isolate. |
| `lib/features/schedule_import/services/schedule_ocr_service.dart` | Coordinates on-device OCR passes for image, PDF, and weekly-grid imports. |
| `lib/features/schedule_import/services/timetable_grid_scanner.dart` | Reads a weekly-grid timetable image: detects rules, cells and clock ticks, then emits rows. |
| `lib/features/schedule_import/utils/adaptive_grid_rules.dart` | A detected straight rule (table line) in a binarized page. |
| `lib/features/schedule_import/utils/adaptive_ocr_threshold.dart` | Adaptive binarization that turns a greyscale page into black text on white. |
| `lib/features/schedule_import/utils/cell_assignment.dart` | A text block with its bounding box, in image pixel coordinates. |
| `lib/features/schedule_import/utils/cor_schedule_parser.dart` | Reads a Certificate of Registration (COR): one enrolled subject per row, with its printed schedule in a "hh:mm AM - hh:mm PM / Day" cell, followed ... |
| `lib/features/schedule_import/utils/domain_rescoring.dart` | Domain-aware correction of OCR text using a small, timetable-specific vocabulary: course-code patterns, common room tokens, and confusable characters. |
| `lib/features/schedule_import/utils/import_reminder_notice.dart` | The reminder follow-up shown after an import save. |
| `lib/features/schedule_import/utils/import_review_analysis.dart` | Converts one reviewed draft into the row that will be saved. |
| `lib/features/schedule_import/utils/ocr_image_size.dart` | Caps the OCR raster's longest side so recognition stays fast and memory-bounded. |
| `lib/features/schedule_import/utils/ocr_resample.dart` | Production pixel resampling and rescue sharpening for the OCR scan cascade, kept free of Flutter imports so the benchmark harness can run the exact... |
| `lib/features/schedule_import/utils/parse_chain.dart` | Shared parser-chain entry point and quality chooser. |
| `lib/features/schedule_import/utils/pdf_page_image.dart` | Encodes a rendered PDF page ([pdfrx.PdfImage], BGRA8888 raw pixels) into PNG bytes and disposes the rendered raster. |
| `lib/features/schedule_import/utils/pdf_timetable_scan_result.dart` | Per-page result of scanning a PDF timetable: grid rows, fallback text and header detection. |
| `lib/features/schedule_import/utils/pdf_timetable_text.dart` | One resolved time marker on the margin rail of a PDF timetable page. |
| `lib/features/schedule_import/utils/schedule_line_preparation.dart` | Line preparation for non-timetable schedule text. |
| `lib/features/schedule_import/utils/schedule_text_parser.dart` | Splits free-form schedule text into subject, room and professor fields. |
| `lib/features/schedule_import/utils/sectioned_schedule_parser.dart` | A parsed schedule row plus the assumptions that produced it. |
| `lib/features/schedule_import/utils/skew_correction.dart` | A deskew estimate for a scanned timetable page. |
| `lib/features/schedule_import/utils/skew_profile_estimator.dart` | A fine-angle page tilt estimated from the text-line projection profile. |
| `lib/features/schedule_import/utils/timetable_clock_ticks.dart` | Parses OCR clock labels such as `8:00`, `8.00` and `1:30 PM` into minutes. |
| `lib/features/schedule_import/utils/timetable_format.dart` | The layout family a timetable source appears to use. |
| `lib/features/schedule_import/utils/timetable_grid_geometry.dart` | Infers row spacing and cell boundaries from detected grid rules and clock ticks. |
| `lib/features/schedule_import/utils/timetable_grid_pixels.dart` | Pixel-level description of a detected timetable grid: edges, rules and cell bounds. |
| `lib/features/schedule_import/utils/timetable_parser.dart` | Conservative OCR parser for line-oriented timetables. |
| `lib/features/schedule_import/widgets/import_picker_card.dart` | The empty-state card that lets the user choose a timetable file or enter classes manually. |
| `lib/features/schedule_import/widgets/import_replacement_options.dart` | Lets the user choose how the reviewed import updates the saved schedule. |
| `lib/features/schedule_import/widgets/import_review_widgets.dart` | Shared widgets for the import scan stages, review list and per-row editing. |
| `lib/features/schedule_import/widgets/import_selected_file_tile.dart` | Shows which image or PDF is currently selected for import. |
| `lib/features/schedule_import/widgets/import_source_preview_screen.dart` | Full-screen preview of the selected image or PDF page before scanning. |
| `lib/features/schedule_import/widgets/import_success_card.dart` | Confirms a completed import and offers the two follow-up actions. |
| `lib/features/sync/application/pull_sync.dart` | Pulls server changes and applies them to the pinned local scope. |
| `lib/features/sync/application/push_sync.dart` | Pushes local changes, then applies the server's id mappings and cursor. |
| `lib/features/sync/application/sync_failure_message.dart` | Keeps the controller's error strings stable while the transport moves behind a port. |
| `lib/features/sync/application/sync_now.dart` | Full sync: push then pull.  The pull is skipped when the push fails: applying server rows while unserved local changes are stuck can silently overw... |
| `lib/features/sync/data/auth_sync_session.dart` | The auth and account-scope implementation of [SyncSession]. |
| `lib/features/sync/data/http_sync_gateway.dart` | The HTTP implementation of [SyncRemoteGateway]. |
| `lib/features/sync/data/sqlite_sync_store.dart` | The SQLite implementation of [SyncLocalStore]. |
| `lib/features/sync/data/sync_wire_mapper.dart` | The one place that knows the sync wire contract. |
| `lib/features/sync/domain/entities/sync_change.dart` | Push-side sync entities.  These are values, not wire rows: the data layer owns the JSON keys and the `deleted` / timestamp encodings. |
| `lib/features/sync/domain/entities/sync_record.dart` | Pull-side sync records.  Fields are nullable where the backend row is nullable. Timestamps stay as the server's raw strings so the local repositori... |
| `lib/features/sync/domain/entities/sync_record_kind.dart` | Which pulled aggregate a conflict came from. |
| `lib/features/sync/domain/entities/sync_result.dart` | Outcome of one sync operation: success with conflict count, skipped, or failed with a message. |
| `lib/features/sync/domain/repositories/sync_ports.dart` | Local persistence the sync use cases need. |
| `lib/features/sync/presentation/sync_controller.dart` | Owns the sync cadence and the observable state screens can watch. |
| `lib/main.dart` | Boot sequence: bindings, logging, crash reporting, session restore, scope, reminders, background sync, then `KlasifyApp`. |
| `lib/models/class_item.dart` | Sentinel professor value stored when the field is left empty. |
| `lib/models/class_status.dart` | A status the user sets on one class occurrence (or a run of them). |
| `lib/models/event_item.dart` | Lead-time choices for event reminders. |
| `lib/models/office_status.dart` | One office's last-known availability, cached locally so the strip on Today still renders offline. |
| `lib/routes/app_router.dart` | The ONLY file that lists every screen. |
| `lib/routes/app_routes.dart` | String constants for every named route. |
| `lib/screens/auth/legal_sheets.dart` | Consent line under the auth forms, restored to the approved mockup wording: "By continuing you agree to the Terms of Service and Privacy Policy." B... |
| `lib/screens/auth/login_screen.dart` | Login screen. Follows the mockup design: wordmark, title, subtitle, email + password fields, forgot password link, sign-in button, social login but... |
| `lib/screens/auth/signup_screen.dart` | Signup screen. Mirrors the login screen layout with name + email + password. |
| `lib/screens/backup_screen.dart` | Offline JSON backup/restore. Restore validates the entire file and replaces the schedule atomically only after the user confirms the destructive ac... |
| `lib/screens/edit_class_screen.dart` | Screen matching edit-class-v2.html for adding or editing a class. |
| `lib/screens/home_screen.dart` | Today tab: next-class hero, today's classes and events, office strip and day status. |
| `lib/screens/main_navigation_screen.dart` | Bottom-tab shell that hosts Today, Week and Profile; owns the coach tour and swipe-hint triggers. |
| `lib/screens/onboarding_screen.dart` | The three onboarding pages, straight from the design: 1. |
| `lib/screens/profile/admin_screen.dart` | Office display name shared by the list rows and the manage toasts: underscores become spaces, first letter capitalized (matches OfficeStatus.displa... |
| `lib/screens/profile/change_password_screen.dart` | Change password (mockup v9, frame 6): the form sits one level under the security hub. |
| `lib/screens/profile/legal_screens.dart` | One legal document screen (mockup v9, frame 8 layout: meta line + h3 sections). |
| `lib/screens/profile/personal_details_screen.dart` | Personal details (mockup v9, frame 4): real editing, PATCH /auth/me, plus the delete-account entry point. |
| `lib/screens/profile/profile_screen.dart` | The Profile tab: identity surface with schedule + guide shortcuts. |
| `lib/screens/profile/profile_shared.dart` | Shared pieces for the Profile tab world (mockup v9): the segmented row groups with their tracked caps + description lines, the status pill, the sub... |
| `lib/screens/profile/profile_sheets.dart` | The bottom sheets the Profile world opens. |
| `lib/screens/profile/reset_password_screens.dart` | Step 1 of the reset flow (mockup v9, frame 10): ask for the email. |
| `lib/screens/profile/security_hub_screen.dart` | Password & security hub (mockup v9, frame 5): a hub like Meta's "Login and security", honest content only — no fake 2FA or passkeys. |
| `lib/screens/profile/settings_privacy_screen.dart` | The action row's subtitle. A zero queue is intentionally invisible; a non-zero one tells the user what a tap will send. Settings & privacy (mockup ... |
| `lib/screens/reminders_screen.dart` | Reminder settings: per-class and per-event lead times plus notification permission state. |
| `lib/screens/schedule_screen.dart` | Screen coordinating the student's weekly schedule. |
| `lib/services/app_info.dart` | The app's identity as shown in Settings → About. |
| `lib/services/app_logger.dart` | Small structured logger for diagnostics that used to be ad-hoc `debugPrint` calls. |
| `lib/services/auth_service.dart` | Configurable auth backend client and session controller. |
| `lib/services/auto_backup_service.dart` | Quietly keeps a fresh schedule backup on disk after every schedule change. |
| `lib/services/background_sync.dart` | WorkManager task name for the periodic sync. |
| `lib/services/coach_tour_store.dart` | Remembers whether the one-time coach tour has been shown, so the guided walkthrough runs once — right after the user's first class lands — and neve... |
| `lib/services/crash_reporting.dart` | Opt-in crash reporting for Klasify. |
| `lib/services/first_class_coach_store.dart` | Remembers whether the empty-schedule coach has been seen, so the "START HERE" spotlight over the Scan/Add tiles shows once for newcomers who reache... |
| `lib/services/local_scope_service.dart` | Owns which local scope is active and moves the app between them. |
| `lib/services/notification_tap_service.dart` | Opens Today for any reminder tap. |
| `lib/services/onboarding_store.dart` | Remembers whether the user has already seen the onboarding flow. |
| `lib/services/reminder_service.dart` | Whether an event's reminder ID must survive pruning on this sync. |
| `lib/services/swipe_hint_store.dart` | Remembers whether the swipe coach hint has been dismissed, so the hint shows once and never nags again. |
| `lib/services/sync_service.dart` | Configurable sync backend client. |
| `lib/services/theme_mode_service.dart` | Which theme the user picked on Profile → Preferences. |
| `lib/services/widget_data_actions.dart` | Database operations the class delete/undo surface needs. |
| `lib/theme/app_theme.dart` | Klasify theme: black and white, with one signal colour for "now". |
| `lib/theme/compose_colors.dart` | Theme-aware "compose mode" palette: the focused form surfaces used by the class editor, its time-picker sheet, and the import review widgets. |
| `lib/utils/class_text_input_rules.dart` | Character rules shared by manual class entry and import review. |
| `lib/utils/next_class.dart` | Finds the current or next class for a day and computes minutes until/remaining. |
| `lib/utils/schedule_backup_codec.dart` | Result of decoding a Klasify backup file: the classes and (optionally) the events it carried. |
| `lib/utils/schedule_rules.dart` | Returns the first class that overlaps [startMinutes]..[endMinutes]. |
| `lib/widgets/app_notification.dart` | In-app toast/snackbar with success, info, warning, error and loading kinds. |
| `lib/widgets/app_state_transition.dart` | A quiet handoff between mutually exclusive screen states such as loading, error, empty, and ready content. |
| `lib/widgets/bottom_navigation_item.dart` | Bottom tab with the 52 × 28 icon pill and an M3-style label beneath it. |
| `lib/widgets/campus_break_divider.dart` | Marker for campus study/lunch breaks between the day's segmented stacks (approved mockup C). |
| `lib/widgets/class_card.dart` | Today's class card, with live/done/upcoming state derived from the current time. |
| `lib/widgets/class_delete_undo.dart` | Deletes a single class immediately and offers a five-second undo action. |
| `lib/widgets/class_segment_row.dart` | One class rendered as a segment of the weekly schedule's segmented stacks (approved mockup C): the settings' A₂ language applied to the day list. |
| `lib/widgets/class_tags.dart` | Small labels shared by the class surfaces (the Today card and the weekly schedule's segmented rows): the live NOW tag, the hero's "Next up" tag, an... |
| `lib/widgets/coach_hint.dart` | One-time coach hint (the v36 pattern): a quiet tip banner that teaches a gesture, disappears via its close button or once the gesture is actually u... |
| `lib/widgets/coach_tour_overlay.dart` | The one-time coach tour with a refined spotlight and polished tooltip. |
| `lib/widgets/component_kit.dart` | Central barrel export for reusable component kit widgets and helpers. |
| `lib/widgets/day_chips.dart` | Single-row weekday selector (Mon … Sun) used by the add/edit form and the onboarding preview. |
| `lib/widgets/day_status_sheet.dart` | Bottom sheet for marking a class or a whole day finished, skipped or cancelled. |
| `lib/widgets/delete_confirmation_dialog.dart` | Consistent destructive confirmation used before replacing/deleting data. |
| `lib/widgets/edit_class_time_picker_sheet.dart` | Compose-style start/end time picker used by the class editor. |
| `lib/widgets/empty_state_card.dart` | The one empty-state pattern used across Today, Week and first run. |
| `lib/widgets/error_view.dart` | Centered error message with a retry button. |
| `lib/widgets/event_date_picker_sheet.dart` | Bottom-sheet date picker for the event sheet: the same compose-mode shell as [showEditClassTimePickerSheet] — grabber, Cancel on the left, the pick... |
| `lib/widgets/event_sheet.dart` | Add/edit event bottom sheet, plus the five-second undo delete. |
| `lib/widgets/event_tile.dart` | One event row of the segmented Events list on Today. |
| `lib/widgets/first_run_options.dart` | Empty-schedule choices: scan a timetable or add a class manually. |
| `lib/widgets/klasify_skeleton.dart` | Neutral loading placeholder for lists and dashboard cards. |
| `lib/widgets/live_pulse.dart` | A small "happening now" indicator: a solid dot with one soft halo that breathes in and out. |
| `lib/widgets/next_class_card.dart` | The hero block at the top of Today — a segment stack on the tier system. |
| `lib/widgets/office_name_sheet.dart` | Shared add/rename office name sheet (super-admin office management). |
| `lib/widgets/office_status_editor_sheet.dart` | Availability choices, in sheet order. |
| `lib/widgets/office_status_strip.dart` | The Today screen's campus-office strip (design C): one card, a column per office — a 4px status bar over the name, the state ("Open" / "On break" /... |
| `lib/widgets/pill.dart` | Compact rounded label for a distinct status or an illustrative example. |
| `lib/widgets/pinned_action_bar.dart` | Sticky-style bottom action row for review/confirmation flows. |
| `lib/widgets/pressable_scale.dart` | Subtle press feedback: scales its child down a touch while a pointer is down, and eases back on release. |
| `lib/widgets/quick_action_menu.dart` | Floating quick action menu offering Add Class and Import Timetable options. |
| `lib/widgets/quick_actions_button.dart` | Expandable Floating Action Button for triggering quick actions. |
| `lib/widgets/schedule_time_picker.dart` | Native schedule time picker shared by class entry and import review. |
| `lib/widgets/section_header.dart` | Section title with optional count badge and trailing action. |
| `lib/widgets/selected_day_header.dart` | Sticky header delegate displaying the selected day name, full date, and the daily workload (e.g. "3 CLASSES · 4.5H"). |
| `lib/widgets/settings_row.dart` | Reusable settings row; supports subtitles, leading icons, switches and navigation. |
| `lib/widgets/status_banner.dart` | Tone of an inline status message on a settings-style screen. |
| `lib/widgets/swipe_actions.dart` | Trailing swipe actions for a class card, mirroring the swipe-mockup behavior end to end: drag the card left and the Edit -> Delete plane stays atta... |
| `lib/widgets/time_box.dart` | Compact time field used by class create/edit forms. |
| `lib/widgets/week_agenda_view.dart` | Single-day agenda view showing the segmented day bar, sticky day header, and the day's classes as segmented stacks (approved mockup C) with campus ... |
| `lib/widgets/weekday_tile.dart` | One segment of the weekly schedule's segmented day bar (approved mockup C): abbreviation, date and class-count dots on their own mini-segment. |

## Backend source index (`php-backend/`)

| File | Purpose |
|---|---|
| `php-backend/config.php` | Klasify API settings. These defaults match XAMPP out of the box: MySQL/MariaDB on 127.0.0.1:3306, user root, empty password. Change the JWT secret ... |
| `php-backend/index.php` | Klasify sync API, PHP entry point. |
| `php-backend/src/admin.php` | src/admin.php /admin routes: user list, role and department changes, office availability, and office management (add/rename/retire). |
| `php-backend/src/auth.php` | src/auth.php /auth routes: register, login, Google sign-in, refresh, profile edit, account deletion, password change, and the forgot/reset password... |
| `php-backend/src/common.php` | src/common.php Shared helpers for the Klasify PHP API: database access, JSON in/out, JWT (HS256), rate limiting, logging, and small helpers that mi... |
| `php-backend/src/departments.php` | src/departments.php Departments are a relation: users, events, and offices store department_id, while every wire payload keeps carrying the name. |
| `php-backend/src/google_jwks.php` | src/google_jwks.php Local verification of Google ID tokens using the published JWKS (RS256), instead of a per-login round trip to tokeninfo. |
| `php-backend/src/mail.php` | Password-reset email delivery.  Three transports, chosen with KLASIFY_MAIL_TRANSPORT: smtp (default) - real SMTP over PHP streams; STARTTLS or impl... |
| `php-backend/src/sync.php` | src/sync.php /sync/push and /sync/pull. |
| `php-backend/tests/admin_test.php` | tests/admin_test.php /admin/* contract parity tests. |
| `php-backend/tests/auth_test.php` | tests/auth_test.php /auth/* contract parity tests (docs/sync_api_contract.md is the source of truth). |
| `php-backend/tests/bootstrap.php` | tests/bootstrap.php Zero-Composer parity harness for the Klasify PHP backend. |
| `php-backend/tests/google_jwks_test.php` | tests/google_jwks_test.php Offline JWKS (RS256) verification of Google ID tokens. |
| `php-backend/tests/mail_test.php` | tests/mail_test.php Password-reset delivery: message construction, transport selection, and a real SMTP round trip against tests/smtp_capture_serve... |
| `php-backend/tests/migration_test.php` | tests/migration_test.php The normalization migration is one-shot and runs against real production data, so it is tested against the real pre-normal... |
| `php-backend/tests/normalization_test.php` | tests/normalization_test.php Strict-normalization regressions: account-scoped devices, typed local-id maps, derived ownership, departments, offices... |
| `php-backend/tests/run.php` | tests/run.php Parity harness entry point. |
| `php-backend/tests/smtp_capture_server.php` | tests/smtp_capture_server.php  A real (if very small) SMTP server for the password-reset mail test. |
| `php-backend/tests/sync_test.php` | tests/sync_test.php /sync/push + /sync/pull contract parity tests. |

## Test index (`test/`)

| File | Scope |
|---|---|
| `test/account_delete_scope_test.dart` | unit / widget |
| `test/adaptive_ocr_threshold_test.dart` | unit / widget |
| `test/app_database_v13_test.dart` | database integrity |
| `test/app_info_test.dart` | unit / widget |
| `test/app_logger_test.dart` | unit / widget |
| `test/app_look_capture_test.dart` | benchmark / golden |
| `test/auth_http_test.dart` | unit / widget |
| `test/auth_legal_test.dart` | unit / widget |
| `test/auth_service_url_test.dart` | unit / widget |
| `test/auth_social_options_test.dart` | unit / widget |
| `test/auto_backup_scope_test.dart` | unit / widget |
| `test/auto_backup_test.dart` | unit / widget |
| `test/background_sync_test.dart` | unit / widget |
| `test/bench3_round_test.dart` | benchmark / golden |
| `test/bench4_round_test.dart` | benchmark / golden |
| `test/bench5_scan_speed_test.dart` | benchmark / golden |
| `test/bench6_accuracy_test.dart` | benchmark / golden |
| `test/bench7_cor_accuracy_test.dart` | benchmark / golden |
| `test/class_status_db_test.dart` | database integrity |
| `test/class_status_migration_test.dart` | database integrity |
| `test/class_status_test.dart` | unit / widget |
| `test/coach_tour_store_test.dart` | unit / widget |
| `test/coach_tour_test.dart` | unit / widget |
| `test/coach_tour_trigger_test.dart` | unit / widget |
| `test/component_kit_test.dart` | unit / widget |
| `test/cor_schedule_parser_test.dart` | unit / widget |
| `test/crash_reporting_test.dart` | unit / widget |
| `test/database_crud_test.dart` | database integrity |
| `test/database_validation_test.dart` | database integrity |
| `test/day_status_sheet_test.dart` | unit / widget |
| `test/design_capture_test.dart` | benchmark / golden |
| `test/edit_class_screen_test.dart` | unit / widget |
| `test/event_item_test.dart` | unit / widget |
| `test/event_sheet_capture_test.dart` | benchmark / golden |
| `test/event_sheet_gate_test.dart` | unit / widget |
| `test/events_db_test.dart` | database integrity |
| `test/events_home_test.dart` | unit / widget |
| `test/features/auth/auth_architecture_test.dart` | unit / widget |
| `test/features/auth/auth_policy_test.dart` | unit / widget |
| `test/features/auth/change_password_test.dart` | unit / widget |
| `test/features/auth/delete_account_test.dart` | unit / widget |
| `test/features/auth/refresh_session_test.dart` | unit / widget |
| `test/features/auth/sign_in_test.dart` | unit / widget |
| `test/features/auth/update_profile_test.dart` | unit / widget |
| `test/features/sync/http_sync_gateway_test.dart` | unit / widget |
| `test/features/sync/pull_sync_test.dart` | unit / widget |
| `test/features/sync/push_sync_test.dart` | unit / widget |
| `test/features/sync/sync_architecture_test.dart` | unit / widget |
| `test/features/sync/sync_controller_conflict_test.dart` | unit / widget |
| `test/features/sync/sync_now_test.dart` | unit / widget |
| `test/features/sync/sync_wire_mapper_test.dart` | unit / widget |
| `test/first_class_coach_store_test.dart` | unit / widget |
| `test/foreign_key_integrity_test.dart` | unit / widget |
| `test/home_first_class_coach_test.dart` | unit / widget |
| `test/home_screen_hero_test.dart` | unit / widget |
| `test/home_screen_stacks_test.dart` | unit / widget |
| `test/import_draft_test.dart` | unit / widget |
| `test/import_review_analysis_test.dart` | unit / widget |
| `test/import_review_edit_test.dart` | unit / widget |
| `test/import_timetable_cancel_test.dart` | unit / widget |
| `test/import_weak_grid_rescue_test.dart` | unit / widget |
| `test/import_widgets_test.dart` | unit / widget |
| `test/large_text_test.dart` | unit / widget |
| `test/launcher_widget_removed_test.dart` | unit / widget |
| `test/legacy_claim_test.dart` | unit / widget |
| `test/local_scope_switch_test.dart` | unit / widget |
| `test/next_class_test.dart` | unit / widget |
| `test/non_timetable_schedule_test.dart` | unit / widget |
| `test/notification_tap_test.dart` | unit / widget |
| `test/ocr_image_size_test.dart` | unit / widget |
| `test/office_cache_v12_test.dart` | unit / widget |
| `test/office_editor_manage_test.dart` | unit / widget |
| `test/office_name_sheet_test.dart` | unit / widget |
| `test/office_status_strip_test.dart` | unit / widget |
| `test/office_status_test.dart` | unit / widget |
| `test/office_statuses_db_test.dart` | database integrity |
| `test/offline_queue_test.dart` | unit / widget |
| `test/onboarding_test.dart` | unit / widget |
| `test/pdf_page_image_test.dart` | unit / widget |
| `test/pdf_timetable_scan_result_test.dart` | unit / widget |
| `test/pdf_timetable_text_test.dart` | unit / widget |
| `test/reminder_service_test.dart` | unit / widget |
| `test/scan_improvements_test.dart` | unit / widget |
| `test/schedule_backup_codec_test.dart` | unit / widget |
| `test/schedule_rules_test.dart` | unit / widget |
| `test/schedule_text_parser_test.dart` | unit / widget |
| `test/scope_identity_test.dart` | unit / widget |
| `test/scope_lifecycle_test.dart` | unit / widget |
| `test/sectioned_schedule_parser_test.dart` | unit / widget |
| `test/selected_day_header_theme_test.dart` | unit / widget |
| `test/settings_dark_mode_test.dart` | unit / widget |
| `test/settings_notifications_pill_test.dart` | unit / widget |
| `test/signup_department_test.dart` | unit / widget |
| `test/skew_profile_estimator_test.dart` | unit / widget |
| `test/status_pull_cross_device_test.dart` | unit / widget |
| `test/swipe_actions_test.dart` | unit / widget |
| `test/sync_conflict_notice_test.dart` | unit / widget |
| `test/sync_mapping_integrity_test.dart` | unit / widget |
| `test/sync_scope_test.dart` | unit / widget |
| `test/sync_status_pill_test.dart` | unit / widget |
| `test/theme_mode_service_test.dart` | unit / widget |
| `test/timetable_clock_ticks_test.dart` | unit / widget |
| `test/timetable_grid_geometry_test.dart` | unit / widget |
| `test/timetable_grid_pixels_test.dart` | unit / widget |
| `test/timetable_grid_scanner_test.dart` | unit / widget |
| `test/timetable_parser_test.dart` | unit / widget |
| `test/ui_widgets_test.dart` | unit / widget |
| `test/weekly_schedule_view_test.dart` | unit / widget |
| `test/widget_test.dart` | unit / widget |

## Repository surfaces

| Path | Purpose |
|---|---|
| `assets/` | Images and other packaged app assets |
| `plans/` | Small implementation plans outside the superpowers tree |
| `releases/` | Built APK snapshots |
| `tool/` | OCR benchmark and validation harnesses, 16 KB page checker |
| `tool/cor_harness/` | COR parser experiment scripts and debug dumps |
| `.github/workflows/ci.yml` | Analyze, test, build profile APK, publish release artifact |
| `.tours/` | Two CodeTour walkthroughs anchored to real files |
| `.superpowers/`, `.taste-skill/`, `.rnd`, `mockup_*.html`, `profile_mockup.html` | Local design and tooling artifacts; intentionally untracked |

### Root files

| File | Purpose |
|---|---|
| `README.md` | Product overview, setup, architecture snapshot and release gates |
| `CLAUDE.md` | Standing agent instructions for this repository |
| `pubspec.yaml`, `pubspec.lock` | Dependencies, SDK constraints and pinned versions |
| `analysis_options.yaml` | Lint configuration |
| `.metadata`, `.gitignore`, `.gitattributes` | Flutter metadata and repository hygiene |
| `BENCHMARK_ROUND*.md`, `full_test_v11.log` | OCR benchmark history and an archived full-suite run |
| `DESIGN_*.md`, `FULL_APP_AUDIT.md`, `SCANNER_FIX_NOTES.md`, `OCR_VALIDATION_GUIDE.md` | Design and engineering audit history |

## Documentation index (`docs/`)

| File | First heading |
|---|---|
| `docs/ADMIN.md` | Admin roles and office availability |
| `docs/adr/0001-feature-first-clean-architecture.md` | 0001 — Feature-first Clean Architecture with an enforced dependency rule |
| `docs/adr/0002-constructor-injection-composition-root.md` | 0002 — Constructor injection and one composition root; no DI package yet |
| `docs/adr/0003-sync-facade-and-scope-guard.md` | 0003 — Keep `SyncService` as a facade and guard every sync write by scope generation |
| `docs/adr/README.md` | Architecture Decision Records |
| `docs/APP_AUDIT_2026-10-31.md` | Klasify full-app audit — 2026-10-31 |
| `docs/APP_WALKTHROUGH.md` | Klasify — The Complete Walkthrough |
| `docs/campus/it-building.md` | City College — IT Building campus data |
| `docs/CODEBASE_INDEX.md` | Klasify - Exhaustive Codebase Index |
| `docs/DEPLOYMENT.md` | Klasify backend deployment (XAMPP / PHP) |
| `docs/INFORMATION_GOVERNANCE.md` | Information governance |
| `docs/RELEASE_CHECKLIST.md` | Klasify Release Checklist |
| `docs/ROADMAP.md` | Klasify Roadmap — requested feature backlog (DO NOT DROP) |
| `docs/superpowers/plans/2026-10-26-ui-improvements.md` | Klasify UI & Interaction Improvements Implementation Plan |
| `docs/superpowers/plans/2026-10-27-accuracy-speed-round.md` | Accuracy round with speed held: weak-grid rescue (2026-10-27) |
| `docs/superpowers/plans/2026-10-27-app-information-update.md` | Plan: App information update |
| `docs/superpowers/plans/2026-10-27-remove-scan-server.md` | Plan: remove the optional scan-server feature (Task 21) |
| `docs/superpowers/plans/2026-10-27-scan-speed.md` | Plan: scan-speed optimization with before/after benchmark (Task 22) |
| `docs/superpowers/plans/2026-10-27-stale-feature-info.md` | Plan: stale feature-information pass (Task 20) |
| `docs/superpowers/plans/2026-10-27-swipe-everywhere.md` | Swipe Everywhere Implementation Plan |
| `docs/superpowers/plans/2026-10-27-ui-audit-fixes.md` | UI audit fixes — all at once (2026-10-27) |
| `docs/superpowers/plans/2026-11-09-php-xampp-migration.md` | PHP/XAMPP Migration (adopted-base) Implementation Plan |
| `docs/superpowers/plans/2026-11-10-office-management.md` | Office Management (Super Admin) Implementation Plan |
| `docs/superpowers/plans/2026-11-18-normalization.md` | Normalization implementation plan |
| `docs/superpowers/plans/2026-11-18-referential-integrity.md` | Referential integrity for class marks — implementation plan |
| `docs/superpowers/plans/2026-11-20-account-scoped-cache.md` | Account-Scoped Local Cache Implementation Plan |
| `docs/superpowers/plans/2026-11-26-remove-apple-and-widget.md` | Remove Apple sign-in and the Android home-screen widget — plan |
| `docs/superpowers/plans/2026-11-28-auth-clean-architecture.md` | Auth Clean Architecture Slice — Implementation Plan |
| `docs/superpowers/plans/2026-11-28-information-governance.md` | Plan: information governance fixes |
| `docs/superpowers/plans/2026-11-28-mobile-hardening.md` | Mobile Hardening Implementation Plan |
| `docs/superpowers/plans/2026-11-28-sync-clean-architecture.md` | Sync Clean Architecture Pilot — Implementation Plan |
| `docs/superpowers/plans/2026-11-28-sync-status-integrity.md` | Plan: sync and status integrity fixes |
| `docs/superpowers/specs/2026-10-26-ui-improvements-design.md` | Design Document: Klasify UI & Interaction Improvements |
| `docs/superpowers/specs/2026-10-27-app-information-update-design.md` | App information update — design |
| `docs/superpowers/specs/2026-10-27-swipe-everywhere-design.md` | Design: Swipe behavior on every class row surface |
| `docs/superpowers/specs/2026-10-27-ui-full-audit.md` | Klasify full UI audit — 2026-10-27 |
| `docs/superpowers/specs/2026-11-09-php-xampp-migration-design.md` | Design: PHP/XAMPP backend migration |
| `docs/superpowers/specs/2026-11-09-php-xampp-sql-queries.md` | Complete SQL inventory — PHP/XAMPP migration |
| `docs/superpowers/specs/2026-11-10-office-management-design.md` | Office management (super admin) — design |
| `docs/superpowers/specs/2026-11-18-normalization-design.md` | Full normalization of the Klasify schema |
| `docs/superpowers/specs/2026-11-18-referential-integrity-design.md` | Referential integrity for class marks (P2) |
| `docs/superpowers/specs/2026-11-20-account-scoped-cache-design.md` | Account-scoped local cache — design |
| `docs/superpowers/specs/2026-11-26-remove-apple-and-widget-design.md` | Remove Apple sign-in and the Android home-screen widget — design |
| `docs/superpowers/specs/2026-11-28-auth-clean-architecture-design.md` | Auth Clean Architecture Slice — Design |
| `docs/superpowers/specs/2026-11-28-information-governance.md` | Information governance specification |
| `docs/superpowers/specs/2026-11-28-mobile-hardening-design.md` | Mobile hardening design |
| `docs/superpowers/specs/2026-11-28-sync-clean-architecture-design.md` | Sync Clean Architecture Pilot — Design |
| `docs/superpowers/specs/2026-11-28-sync-status-integrity.md` | Sync and status integrity fixes |
| `docs/sync_api_contract.md` | Klasify Sync API — Contract |

## Where to look

| I want to... | Start at |
|---|---|
| Understand boot | `lib/main.dart`, `lib/services/background_sync.dart` |
| Change a screen | `lib/screens/`, `lib/widgets/`, `lib/routes/app_router.dart` |
| Change a business rule | `lib/features/*/domain`, `lib/data/validation/` |
| Change local storage | `lib/data/app_database.dart`, `lib/data/repositories/` |
| Change sync | `lib/features/sync/`, `lib/services/sync_service.dart`, `php-backend/src/sync.php` |
| Change auth or admin | `lib/features/auth/`, `lib/services/auth_service.dart`, `php-backend/src/auth.php`, `php-backend/src/admin.php` |
| Change reminders | `lib/services/reminder_service.dart`, `lib/screens/reminders_screen.dart` |
| Change backup | `lib/services/auto_backup_service.dart`, `lib/screens/backup_screen.dart` |
| Add an endpoint | `php-backend/index.php`, matching `php-backend/src/*.php`, then `php-backend/tests/` |

Note: this index is generated from file names, leading doc comments and declarations. It is a map, not a substitute for reading the code; ambiguous one-liners are deliberately short rather than guessed.
