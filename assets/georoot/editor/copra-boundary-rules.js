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
        const distinctCount = new Set(points.map(function (point) { return point.join(','); })).size;
        if (distinctCount < 3) {
            throw new Error('Repeated boundary positions: ' + coordinates.length +
                ' captured points represent only ' + distinctCount + ' distinct location' +
                (distinctCount === 1 ? '.' : 's.'));
        }
        return points;
    }

    function closedRing(coordinates) {
        const points = openRing(coordinates);
        return points.concat([[points[0][0], points[0][1]]]);
    }

    function validate(coordinates, turf) {
        try {
            const points = capturedPoints(coordinates);
            const capturedPointCount = points.length;
            // An explicit closing coordinate is not a duplicate corner on a
            // genuine ring. Do not discard repeated captures on collapsed rings.
            if (points.length > 3 &&
                new Set(points.map(function (point) { return point.join(','); })).size >= 3 &&
                same(points[0], points[points.length - 1])) points.pop();
            const ring = points.concat([[points[0][0], points[0][1]]]);
            const issues = [];
            // Match GeoRoots' duplicate-vertex precision, and retain the actual
            // capture indexes so diagnostics identify the offending points.
            const locations = new Map();
            points.forEach(function (point, index) {
                const key = point.map(function (value) { return Math.round(value * 1e6) / 1e6; }).join(',');
                if (!locations.has(key)) locations.set(key, []);
                locations.get(key).push(index + 1);
            });
            const duplicatePointGroups = [...locations.values()].filter(function (indexes) { return indexes.length > 1; });
            duplicatePointGroups.forEach(function (indexes) {
                const first = points[indexes[0] - 1];
                const exact = indexes.every(function (index) { return same(first, points[index - 1]); });
                issues.push('Duplicate points detected: points ' + indexes.join(', ') +
                    ' repeat the ' + (exact ? 'same location.' : 'same or nearly identical location.'));
            });
            const distinctLocationCount = locations.size;
            if (distinctLocationCount < 3) {
                issues.push(capturedPointCount + ' points were captured, but they represent only ' + distinctLocationCount +
                    ' distinct location' + (distinctLocationCount === 1 ? '.' : 's.') +
                    ' Capture corners at different positions around the farm.');
            }
            const feature = turf.polygon([ring]);
            const areaSquareMeters = turf.area(feature);
            if (!(areaSquareMeters > 0)) {
                issues.push('The captured points enclose no farm area (0 m\u00b2).');
            } else if (distinctLocationCount >= 3 && !turf.booleanValid(feature)) {
                issues.push('The boundary geometry is invalid. Correct the captured points.');
            }
            if (distinctLocationCount >= 3 && turf.kinks(feature).features.length > 0) {
                issues.push('The boundary crosses itself. Correct the crossed lines.');
            }
            return {
                type: 'validation', valid: issues.length === 0, issues: issues, signature: JSON.stringify(ring),
                capturedPointCount: capturedPointCount, distinctLocationCount: distinctLocationCount,
                duplicatePointGroups: duplicatePointGroups, areaSquareMeters: areaSquareMeters
            };
        } catch (error) {
            return { type: 'validation', valid: false, issues: [error.message || 'Unable to check the boundary.'] };
        }
    }

    return { capturedPoints: capturedPoints, openRing: openRing, closedRing: closedRing, validate: validate };
});
