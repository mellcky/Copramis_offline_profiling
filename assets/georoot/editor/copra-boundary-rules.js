/* COPRA single-farm boundary rules. GeoRoots adaptation, GPLv3 or later. */
(function (root, factory) {
    const rules = factory();
    if (typeof module === 'object' && module.exports) module.exports = rules;
    else root.CopraBoundaryRules = rules;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
    'use strict';

    function same(left, right) {
        return left[0] === right[0] && left[1] === right[1];
    }

    // Loading is deliberately permissive: captured repeats must remain editable.
    // Geometric validity belongs to Check/Apply, after capture has finished.
    function capturedPoints(coordinates) {
        if (!Array.isArray(coordinates) || coordinates.length < 3) {
            throw new Error('A farm boundary needs at least three corners.');
        }
        return coordinates.map(function (point) {
            if (!Array.isArray(point) || point.length < 2 ||
                !Number.isFinite(point[0]) || !Number.isFinite(point[1]) ||
                Math.abs(point[0]) > 180 || Math.abs(point[1]) > 90) {
                throw new Error('Each corner needs a valid longitude and latitude.');
            }
            return [point[0], point[1]];
        });
    }

    function openRing(coordinates) {
        const points = capturedPoints(coordinates);
        if (same(points[0], points[points.length - 1])) points.pop();
        if (new Set(points.map(function (point) { return point.join(','); })).size < 3) {
            throw new Error('A farm boundary needs at least three distinct corners.');
        }
        return points;
    }

    function closedRing(coordinates) {
        const points = openRing(coordinates);
        return points.concat([[points[0][0], points[0][1]]]);
    }

    function validate(coordinates, turf) {
        try {
            const points = openRing(coordinates);
            const ring = closedRing(points);
            const issues = [];
            // Preserve GeoRoots' duplicate-vertex check at six decimal places.
            if (new Set(points.map(function (point) {
                return point.map(function (value) { return Math.round(value * 1e6) / 1e6; }).join(',');
            })).size !== points.length) {
                issues.push('Remove duplicate boundary corners.');
            }
            const feature = turf.polygon([ring]);
            if (!turf.booleanValid(feature) || !(turf.area(feature) > 0)) {
                issues.push('The boundary is invalid or has no area. Correct the captured points.');
            }
            if (turf.kinks(feature).features.length > 0) {
                issues.push('The boundary crosses itself. Correct the crossed lines.');
            }
            return { type: 'validation', valid: issues.length === 0, issues: issues, signature: JSON.stringify(ring) };
        } catch (error) {
            return { type: 'validation', valid: false, issues: [error.message || 'Unable to check the boundary.'] };
        }
    }

    return { capturedPoints: capturedPoints, openRing: openRing, closedRing: closedRing, validate: validate };
});
