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

`copra-boundary-rules.js` contains COPRA's boundary rules: at least three distinct
corners, finite coordinates within longitude/latitude bounds, duplicate-vertex
detection at six decimal places, positive area, geometric validity, and no
self-intersections. The editor owns exactly one outer ring; holes and additional
features cannot be created. Edits and Undo clear the checked signature. Apply
rechecks geometry; Flutter also verifies the returned ring against that signature.

`copra-editor-bridge.js` owns transient edit state and the Flutter bridge;
`copra-editor.css` controls the map-first layout. No editor state is persisted in
the browser. Geometry checks and editing work offline; background tiles require
connectivity. A tile failure does not prevent checking or applying a boundary.

Leaflet 1.9.4, Turf, and Leaflet's CSS were extracted from the previously bundled
GeoRoots HTML without downloading new dependencies. See LICENSE and
THIRD_PARTY_NOTICES.txt. The in-editor About section opens these notices without
navigating away from the boundary.

Run the rules tests with `node --test test/georoot_editor_test.cjs` from the project
root. Browser coverage runs when `playwright` is available; set GEOROOT_BROWSER to
a system Chrome/Chromium path if needed. It checks offline phone/landscape layouts,
corner manipulation, validation invalidation, Undo, and Apply. Flutter sheet tests
run with `flutter test test/georoot_review_sheet_test.dart`.
