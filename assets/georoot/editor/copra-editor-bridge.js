(function installCopraFarmBoundaryEditorBridge() {
    'use strict';

    function send(message) {
        if (window.CopraFarmBoundaryEditorChannel &&
            typeof window.CopraFarmBoundaryEditorChannel.postMessage === 'function') {
            window.CopraFarmBoundaryEditorChannel.postMessage(JSON.stringify(message));
        }
    }

    function isCoordinate(pair) {
        return Array.isArray(pair) && pair.length >= 2 &&
            typeof pair[0] === 'number' && Number.isFinite(pair[0]) &&
            typeof pair[1] === 'number' && Number.isFinite(pair[1]);
    }

    function sameCoordinate(left, right) {
        return left && right && left[0] === right[0] && left[1] === right[1];
    }

    function closedRing(coordinates) {
        if (!Array.isArray(coordinates) || coordinates.length < 3 ||
            !coordinates.every(isCoordinate)) return null;
        const ring = coordinates.map(function (point) { return [point[0], point[1]]; });
        if (!sameCoordinate(ring[0], ring[ring.length - 1])) ring.push([...ring[0]]);
        return ring.length >= 4 ? ring : null;
    }

    function mobileFeatureCollection(coordinates) {
        const ring = closedRing(coordinates);
        if (!ring) throw new Error('The farm boundary needs at least three valid corners.');
        return {
            type: 'FeatureCollection',
            features: [{
                type: 'Feature',
                properties: { ProducerName: 'Current farm boundary', FeatureType: 'Polygon' },
                geometry: { type: 'Polygon', coordinates: [ring] }
            }]
        };
    }

    function currentBoundary() {
        const features = typeof currentGeoJSON !== 'undefined' && currentGeoJSON.features;
        if (!Array.isArray(features) || features.length !== 1) {
            throw new Error('Keep exactly one farm polygon in this review.');
        }
        const geometry = features[0] && features[0].geometry;
        if (!geometry || geometry.type !== 'Polygon' || !Array.isArray(geometry.coordinates) ||
            geometry.coordinates.length !== 1) {
            throw new Error('The farm boundary must be one Polygon without holes.');
        }
        const ring = closedRing(geometry.coordinates[0]);
        if (!ring) throw new Error('The farm boundary needs at least three valid corners.');
        const points = ring.slice(0, -1);
        if (points.some(function (p) { return Math.abs(p[0]) > 180 || Math.abs(p[1]) > 90; }))
            throw new Error('A coordinate is outside the valid longitude or latitude range.');
        if (new Set(points.map(function (p) { return p[0] + ',' + p[1]; })).size < 3)
            throw new Error('Capture at least three distinct corners before review.');
        return ring;
    }

    function issueMessages(results) {
        const issues = [];
        const groups = results && results.issues ? results.issues : {};
        Object.keys(groups).forEach(function (name) {
            const group = groups[name];
            if (!group) return;
            const items = [
                group.invalidFeatures,
                group.selfIntersectingFeatures,
                group.featuresWithSharpAngles,
                group.featuresWithHoles
            ].filter(Array.isArray).flat();
            items.forEach(function (item) {
                issues.push(item.reason || item.message || name);
            });
        });
        return [...new Set(issues)];
    }

    async function runChecks() {
        const boundary = currentBoundary();
        const signature = JSON.stringify(boundary);
        if (typeof runValidationPipeline !== 'function' || typeof turf === 'undefined' ||
            typeof turf.booleanValid !== 'function' || typeof turf.kinks !== 'function' ||
            typeof turf.area !== 'function' || typeof window.findDuplicateVertices !== 'function' ||
            typeof window.findSelfIntersections !== 'function' || typeof window.findGeometricallyInvalidFeatures !== 'function') {
            throw new Error('GeoRoots validation is not ready yet.');
        }
        const feature = mobileFeatureCollection(boundary).features[0];
        if (!turf.booleanValid(feature) || turf.area(feature) <= 0)
            throw new Error('The boundary is invalid or has no area. Correct the captured points.');
        if (turf.kinks(feature).features.length > 0)
            throw new Error('The boundary crosses itself. Correct the crossed lines.');
        const results = await runValidationPipeline(mobileFeatureCollection(boundary), {
            stages: ['geometricValidity', 'duplicateVertices', 'selfIntersections'],
            fix: false
        });
        if (JSON.stringify(currentBoundary()) !== signature)
            throw new Error('The boundary changed during checking. Please check it again.');
        if (!results.issues || !results.issues.geometricValidity || !results.issues.duplicateVertices || !results.issues.selfIntersections)
            throw new Error('The boundary check did not complete. Please try again.');
        const issues = issueMessages(results);
        const report = { type: 'validation', valid: issues.length === 0, issues: issues, signature: signature };
        send(report);
        return report;
    }

    function addMobileActions() {
        const actions = document.createElement('div');
        actions.id = 'copra-farm-editor-actions';
        actions.style.cssText = [
            'position:fixed', 'left:8px', 'right:8px', 'bottom:8px', 'z-index:10000',
            'display:flex', 'flex-wrap:wrap', 'justify-content:center', 'gap:6px'
        ].join(';');

        function button(label, callback) {
            const element = document.createElement('button');
            element.type = 'button';
            element.textContent = label;
            element.style.cssText = 'border:1px solid #0b7a3d;border-radius:10px;padding:10px;background:#fff;color:#0b7a3d;font-weight:700;';
            element.addEventListener('click', callback);
            return element;
        }
        actions.append(button('Edit points', function () {
            send({ type: 'dirty' });
            document.getElementById('btn-edit-mode').click();
            document.getElementById('btn-vertex-tool').click();
        }));
        actions.append(button('Undo', function () {
            send({ type: 'dirty' });
            if (typeof undoLastChange === 'function') undoLastChange();
        }));

        const check = document.createElement('button');
        check.type = 'button';
        check.textContent = 'Check boundary';
        check.style.cssText = 'border:1px solid #0b7a3d;border-radius:12px;padding:12px 14px;background:#fff;color:#0b7a3d;font-weight:700;';
        check.addEventListener('click', async function () {
            try {
                const report = await runChecks();
                if (typeof showErrorNotification === 'function') {
                    showErrorNotification(
                        report.valid ? 'Boundary check passed.' : 'Review the reported boundary issues.',
                        report.valid ? 'green' : 'amber'
                    );
                }
            } catch (error) {
                send({ type: 'validation', valid: false, issues: [error.message || 'Unable to check the boundary.'] });
            }
        });

        const apply = document.createElement('button');
        apply.type = 'button';
        apply.textContent = 'Apply boundary';
        apply.style.cssText = 'border:0;border-radius:12px;padding:12px 14px;background:#0b7a3d;color:#fff;font-weight:700;';
        apply.addEventListener('click', async function () {
            try {
                const report = await runChecks();
                if (!report.valid) return;
                const coordinates = currentBoundary();
                if (JSON.stringify(coordinates) !== report.signature) throw new Error('The boundary changed. Please check again.');
                send({ type: 'apply', coordinates: coordinates, signature: report.signature });
            } catch (error) {
                send({ type: 'validation', valid: false, issues: [error.message || 'Unable to apply the boundary.'] });
            }
        });
        actions.append(check, apply);
        document.body.appendChild(actions);
        document.addEventListener('pointerdown', function (event) {
            if (!actions.contains(event.target)) send({ type: 'dirty' });
        });
    }

    window.CopraFarmBoundaryEditor = {
        loadExisting: function (coordinates) {
            const featureCollection = mobileFeatureCollection(coordinates);
            if (typeof hideWelcomeOverlay === 'function') hideWelcomeOverlay();
            if (!map && typeof initializeMap === 'function') initializeMap();
            if (typeof processGeoJSON !== 'function') {
                throw new Error('GeoRoots Editor is not ready yet.');
            }
            processGeoJSON(featureCollection);
            setTimeout(function () {
                try {
                    const bounds = L.polygon(featureCollection.features[0].geometry.coordinates[0]
                        .map(function (point) { return [point[1], point[0]]; })).getBounds();
                    if (map) map.fitBounds(bounds, { padding: [24, 24] });
                } catch (_) {}
            }, 100);
        },
        check: runChecks
    };

    addMobileActions();
})();
