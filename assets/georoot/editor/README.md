# COPRA farm boundary review

This is a single-farm adaptation of GeoRoots Editor, displayed with the app's
`showCustomBottomSheet`. Flutter supplies coordinates in longitude/latitude order;
the editor returns a checked, closed polygon ring over
`CopraFarmBoundaryEditorChannel`. Closing the sheet returns no result.

The map has View, Edit points, Undo, Check boundary, Apply boundary, zoom, and
street/satellite backgrounds. In Edit mode, drag corners to move them, tap an
edge's + to insert a corner, or select a corner and tap Remove corner. A triangle
cannot lose another corner. File import/export, metadata editing, additional
features, and Auto-Clean are not included.

View mode immediately displays numbered captured points along with the polygon.
Exactly overlapping points show a count badge (for example, x3), rather than
appearing to be missing when their polygon has no area. Nearby points can be
inspected above the map background's native zoom, and the map fits the capture
again when the sheet obtains its final size. Display grouping never changes the
captured coordinates or relaxes validation.

`copra-boundary-rules.js` contains COPRA's boundary rules: at least three distinct
corners, finite coordinates within longitude/latitude bounds, duplicate-vertex
detection at six decimal places, positive area, geometric validity, and no
self-intersections. The editor owns exactly one outer ring; holes and additional
features cannot be created. Edits and Undo clear the checked signature. Apply
rechecks geometry; Flutter also verifies the returned ring against that signature.

Check reports duplicate point numbers before the geometry checks, including the
total captured count, distinct locations, and zero enclosed area where applicable.
For example, five captures at one position identify points 1–5 as duplicates and
report five captures but one distinct location. An ordinary closing coordinate on
a genuine polygon ring is excluded from duplicate-corner detection. This follows
the duplicate-vertex precision in the bundled GeoRoots source; the explanatory
capture counts and numbered messages are COPRA-specific diagnostics.

`copra-editor-bridge.js` owns transient edit state and the Flutter bridge;
`copra-editor.css` controls the map-first layout. No editor state is persisted in
the browser. Geometry checks and editing work offline; background tiles require
connectivity. A tile failure does not prevent checking or applying a boundary.

The Flutter review sheet reads the HTML, CSS, and scripts through its current
asset bundle and supplies a single inline HTML document to the WebView. This
avoids mixing updated Flutter debug assets with older JavaScript embedded in the
installed Android APK. Asset strings are loaded without caching on each review.

GPS capture follows the main branch's location acquisition and fallback behavior.
There is no extra accuracy label, proximity warning, or distinct-corner gate before
GPS review. Once at least three points are captured, Review opens the editor even
for repeated or clustered corners. These can be edited there; Check/Apply still
enforce all boundary rules. Location permissions and services are still required.

Leaflet 1.9.4, Turf, and Leaflet's CSS were extracted from the previously bundled
GeoRoots HTML without downloading new dependencies. See LICENSE and
THIRD_PARTY_NOTICES.txt. The in-editor About section opens these notices without
navigating away from the boundary.

Run the rules tests with `node --test test/georoot_editor_test.cjs` from the project
root. Browser coverage runs when `playwright` is available; set GEOROOT_BROWSER to
a system Chrome/Chromium path if needed. It checks offline phone/landscape layouts,
corner manipulation, validation invalidation, Undo, and Apply. Flutter sheet tests
run with `flutter test test/georoot_review_sheet_test.dart`.
