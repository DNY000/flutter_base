# Flutter Knowledge Index

Curated Flutter, Testing, UI/UX, and Firebase knowledge cards retained for `base_project`.

## Environment (2)
- `[G-009]` iOS build / `pod install` failure after package upgrade — `environment/G-009-ios-pod-install-fails.md`
- `[G-031]` Flutter reports CocoaPods not installed when PATH misses Homebrew — `environment/G-031-flutter-bao-cocoa-pods-not-installed-du-pod-da-cai.md`

## Platform — Firebase & Crashlytics (3)
- `[G-044]` Crashlytics iOS multi-flavor dSYM upload symbols mismatch — `platform/G-044-crashlytics-i-os-nhieu-flavor-phase-upload-symbols.md`
- `[G-045]` Firebase DebugView / Analytics missing events (`IS_ANALYTICS_ENABLED`) — `platform/G-045-firebase-debug-view-trong-analytics-khong-nhan-eve.md`
- `[G-046]` Crashlytics iOS unprocessed crashes in Debug builds (`Runner.debug.dylib`) — `platform/G-046-crashlytics-i-os-unprocessed-crashes-o-ban-debug-c.md`

## Flutter — Performance (5)
- `[G-018]` SVG `<mask>`/`clip-path` via `SvgPicture.asset` triggers `saveLayer` per frame — `flutter/performance/G-018-svg-mask-clip-path-via-svgpicture-asset-savelayer-every-frame.md`
- `[G-019]` Android default `FadeForwards` page transition offscreen passes — `flutter/performance/G-019-android-default-page-transition-fadeforwards-offscreen-passes.md`
- `[G-020]` `DecorationImage` with `colorFilter` + `ImageRepeat.repeat` per-tile cost — `flutter/performance/G-020-decoration-image-color-filter-with-repeat-per-tile-cost.md`
- `[G-041]` `audioplayers` first-play latency preload fix — `flutter/performance/G-041-audioplayers-lan-phat-dau-tre-1-2s-player-static-l.md`
- `[R-001]` Investigate jank/frame drops with DevTools in profile mode — `flutter/performance/R-001-debug-jank.md`

## Flutter — UI/UX (2)
- `[G-014]` Silent `catch` hides API errors in submit/dialog flows — `flutter/ui-ux/G-014-silent-catch-hides-api-error.md`
- `[G-017]` Nudge hint via `ScrollController.animateTo` loses child taps — `flutter/ui-ux/G-017-nudge-hint-via-scrollcontroller-animateto-loses-child-taps.md`

## Flutter — Layout (4)
- `[G-001]` `A RenderFlex overflowed by N pixels` — `flutter/layout/G-001-renderflex-overflowed.md`
- `[G-002]` `Vertical viewport was given unbounded height` — `flutter/layout/G-002-unbounded-height-viewport.md`
- `[G-003]` `An InputDecorator cannot have an unbounded width` — `flutter/layout/G-003-inputdecorator-unbounded-width.md`
- `[G-004]` `Incorrect use of ParentDataWidget` — `flutter/layout/G-004-incorrect-use-parentdatawidget.md`

## Flutter / Dart — Bugs & Lifecycle (10)
- `[G-005]` `setState()` or `markNeedsBuild()` called during build — `flutter/bug/G-005-setstate-called-during-build.md`
- `[G-006]` Using `BuildContext` across async gaps — `flutter/bug/G-006-context-across-async-gap.md`
- `[G-007]` `ChangeNotifier` used after being disposed — `flutter/bug/G-007-changenotifier-used-after-disposed.md`
- `[G-008]` `ScrollController` attached to multiple scroll views — `flutter/bug/G-008-scrollcontroller-multiple-views.md`
- `[G-016]` Dart `fromJson` null default `0` assigned into `double` field crash — `flutter/bug/G-016-dart-fromjson-null-default-0-into-double-field-crash.md`
- `[G-032]` `youtube_player_iframe` 5.2.2 hyphenated video ID bug — `flutter/bug/G-032-youtube-player-iframe-5-2-2-from-video-id-lam-vide.md`
- `[G-033]` `build_runner --delete-conflicting-outputs` non-interactive prompt hazard — `flutter/bug/G-033-build-runner-delete-conflicting-outputs-xoa-het-g.md`
- `[G-037]` Crashlytics console Keys/Logs vs Non-fatals lookup — `flutter/bug/G-037-crashlytics-console-keys-logs-nonfatal-where-to-lo.md`
- `[G-038]` `Completer.completeError` without listener triggers fake fatal Crashlytics crash — `flutter/bug/G-038-completer-completeerror-no-listener-fake-fatal-cra.md`
- `[G-040]` iOS `SystemContextMenu` framework assert in debug builds — `flutter/bug/G-040-i-os-system-context-menu-assert-attempted-to-show.md`

## Flutter — Testing (Unit, Widget, Integration, Patrol, Maestro) (22)
- `[G-015]` Maestro Flutter selectors (`Semantics(identifier)` vs `Key`) — `flutter/testing/G-015-maestro-flutter-selectors.md`
- `[G-021]` Maestro `hideKeyboard` fails on iOS Flutter `TextField` — `flutter/testing/G-021-maestro-flutter-hidekeyboard-fails-on-ios-id-text-split-node.md`
- `[G-023]` Patrol iOS `FLUTTER_TARGET` hardcoded in `project.pbxproj` — `flutter/testing/G-023-patrol-ios-flutter-target-hardcoded-in-project.md`
- `[G-024]` Patrol/`flutter_test` uncaught async errors with Crashlytics `onError` — `flutter/testing/G-024-patrol-flutter-test-uncaught-async-error-crashlytics-onerror.md`
- `[G-025]` Patrol iOS launches a new process per `patrolTest` & `/` in test names — `flutter/testing/G-025-patrol-ios-each-patroltest-is-a-new-app-process.md`
- `[G-026]` Patrol iOS Safari `getNativeViews` hides page content — `flutter/testing/G-026-patrol-ios-safari-getnativeviews-hides-page-content.md`
- `[G-027]` Mobile toast/SnackBar visibility window (~1.5s) false-pass trap — `flutter/testing/G-027-mobile-test-toast-snackbar-visible-only-1-5s.md`
- `[G-028]` Widget test `Ahem` font overflow & `Image.network` HTTP 400 — `flutter/testing/G-028-widget-test-font-ahem-lam-render-flex-overflow-ima.md`
- `[G-029]` Patrol/IT tests placed under `test/` break `flutter test` — `flutter/testing/G-029-test-patrol-it-dat-duoi-test-bi-flutter-test-quet.md`
- `[G-030]` Maestro iOS `clearState`, Keychain, `openLink`, and permission prompts — `flutter/testing/G-030-maestro-ios-clearstate-khong-xoa-keychain-openlink-hoi-thoai-launchapp-cap-quyen.md`
- `[G-034]` Maestro `takeScreenshot` rejects absolute paths — `flutter/testing/G-034-maestro-take-screenshot-duong-dan-tuyet-doi-bi-tu.md`
- `[G-035]` `--dart-define` overwritten by another `flutter run` in same workspace — `flutter/testing/G-035-ban-build-co-dart-define-bi-mot-flutter-run-khac-t.md`
- `[G-036]` Maestro `tapOn` reports COMPLETED while hitting merged Flutter bounds — `flutter/testing/G-036-maestro-tap-on-theo-chu-bao-completed-nhung-nut-kh.md`
- `[G-042]` `package:http` `MockClient` leaves `response.request == null` — `flutter/testing/G-042-package-http-mock-client-response-request-null-tru.md`
- `[G-043]` Hive `box.put` inside `testWidgets` fakeAsync hangs `tearDownAll` — `flutter/testing/G-043-hive-box-put-trong-test-widgets-fake-async-khong-b.md`
- `[G-047]` Widget test hitting real dev API (`Timer is still pending`, `Image.network`) — `flutter/testing/G-047-widget-test-goi-api-dev-that-timer-is-still-pendin.md`
- `[G-048]` Patrol negative test cases against real backend cleanup rules — `flutter/testing/G-048-patrol-case-am-tinh-chay-tren-backend-that-app-doi.md`
- `[L-002]` Official Patrol AI skill and MCP reference — `flutter/testing/L-002-skill-chinh-thuc-va-mcp-cua-patrol-cho-ai-agent-ca.md`
- `[R-004]` Diagnose Patrol failures in order (`xcresult` probe) — `flutter/testing/R-004-diagnose-patrol-failures-in-order-total-probe-xcresult.md`
- `[R-005]` Convert manual test case sheets into automated mobile tests — `flutter/testing/R-005-convert-tester-case-sheet-into-mobile-auto-test.md`
- `[R-008]` Background `flutter run` with `--dart-define` for Maestro E2E — `flutter/testing/R-008-chay-flutter-run-ngam-kem-dart-define-cho-e2-e-mae.md`
- `[R-009]` Testing Firebase Crashlytics & Analytics calls in `flutter_test` — `flutter/testing/R-009-test-goi-firebase-crashlytics-analytics-trong-flut.md`

## Workflow & Official Sources (2)
- `[R-006]` Bug-fix workflow: reproduce with failing test first, fix, then record bug card — `workflow/R-006-fix-bug-reproduce-with-test-then-record-bug-card.md`
- `[L-001]` Official Flutter + AI reference sources (architecture, testing, security, MCP) — `sources/L-001-official-flutter-ai-sources.md`
