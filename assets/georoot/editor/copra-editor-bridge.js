/* COPRA single-farm GeoRoots adaptation, 2026-12-05. GPLv3 or later. */
(function installCopraFarmBoundaryEditorBridge() {
    'use strict';
    const rules = window.CopraBoundaryRules;
    const controls = {};
    ['view', 'edit', 'undo', 'check', 'apply', 'boundary-status', 'corner-actions',
        'selected-corner', 'remove-corner', 'map-background', 'map-notice', 'boundary-summary'].forEach(function (id) {
        controls[id] = document.getElementById(id);
    });
    let points = [];
    let history = [];
    let editing = false;
    let selected = null;
    let checkedSignature = null;
    let dragging = false;
    const map = L.map('map', { zoomControl: true, doubleClickZoom: false, maxZoom: 22 }).setView([0, 0], 2);
    const polygon = L.polygon([], { color: '#a67100', weight: 3, fillColor: '#cc8900', fillOpacity: 0.15 }).addTo(map);
    const handles = L.layerGroup().addTo(map);
    const backgrounds = {
        street: L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
            maxNativeZoom: 19, maxZoom: 22, attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
        }),
        satellite: L.tileLayer('https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}', {
            maxNativeZoom: 19, maxZoom: 22, attribution: 'Tiles &copy; Esri'
        })
    };
    let background = backgrounds.street.addTo(map);
    Object.values(backgrounds).forEach(function (layer) {
        layer.on('tileerror', function () { if (layer === background) controls['map-notice'].hidden = false; });
    });

    function send(message) {
        const channel = window.CopraFarmBoundaryEditorChannel;
        if (channel && typeof channel.postMessage === 'function') channel.postMessage(JSON.stringify(message));
    }
    function status(message, state) {
        controls['boundary-status'].textContent = message;
        controls['boundary-status'].dataset.state = state || '';
    }
    function hint() {
        const overlaps = new Set(points.map(function (point) { return point.join(','); })).size < points.length;
        const instruction = editing ? 'Drag a numbered corner to move it. Tap + to add; tap a corner to remove.' : 'Inspect the numbered points, or tap Edit points to adjust them.';
        return overlaps ? 'Some captured points share a location, so they overlap on the map. ' + instruction : instruction;
    }
    function updateButtons() {
        controls.view.setAttribute('aria-pressed', String(!editing));
        controls.edit.setAttribute('aria-pressed', String(editing));
        controls.undo.disabled = !history.length;
        controls.check.disabled = points.length < 3 || dragging;
        controls.apply.disabled = !checkedSignature || dragging;
        controls['corner-actions'].hidden = !editing || selected === null;
        controls['selected-corner'].textContent = selected === null ? '' : 'Corner ' + (selected + 1);
        controls['remove-corner'].disabled = points.length <= 3;
    }
    function dirty() {
        checkedSignature = null;
        status(hint());
        send({ type: 'dirty' });
        updateButtons();
    }
    function snapshot() {
        history.push(points.map(function (point) { return point.slice(); }));
        if (history.length > 100) history.shift();
        dirty();
    }
    function latLngs() { return points.map(function (point) { return [point[1], point[0]]; }); }
    function markerIcon(kind, active, label) {
        return L.divIcon({ className: 'corner-handle', iconSize: [44, 44], iconAnchor: [22, 22],
            html: '<div class="' + kind + (active ? ' selected' : '') + '">' + (label || (kind === 'midpoint-dot' ? '+' : '')) + '</div>' });
    }
    function fitBoundary() {
        if (!points.length || !map.getSize().x || !map.getSize().y) return;
        const bounds = L.latLngBounds(latLngs());
        map.fitBounds(bounds, {
            padding: [44, 44],
            maxZoom: bounds.getNorthEast().equals(bounds.getSouthWest()) ? 19 : 22,
            animate: false
        });
    }
    function render() {
        polygon.setLatLngs(latLngs());
        handles.clearLayers();
        controls['boundary-summary'].textContent = points.length + ' captured points';
        if (!editing) {
            const locations = new Map();
            points.forEach(function (point, index) {
                const key = point.join(',');
                if (!locations.has(key)) locations.set(key, { point: point, corners: [] });
                locations.get(key).corners.push(index + 1);
            });
            locations.forEach(function (location) {
                const count = location.corners.length;
                const label = count > 1 ? '\u00d7' + count : String(location.corners[0]);
                const title = count > 1 ? 'Captured points ' + location.corners.join(', ') + ' overlap here' : 'Captured point ' + label;
                L.marker([location.point[1], location.point[0]], {
                    icon: markerIcon('review-point' + (count > 1 ? ' overlapping' : ''), false, label),
                    title: title
                }).addTo(handles).bindPopup(title + '. Tap Edit points to adjust corners.');
            });
        }
        if (editing) points.forEach(function (point, index) {
            const marker = L.marker([point[1], point[0]], {
                draggable: true, autoPan: true, icon: markerIcon('corner-dot', selected === index, String(index + 1)),
                title: 'Corner ' + (index + 1) + ': drag to move, tap to select'
            }).addTo(handles);
            marker.on('click', function () { selected = index; render(); });
            marker.on('dragstart', function () { dragging = true; snapshot(); selected = index; updateButtons(); });
            marker.on('drag', function () {
                const location = marker.getLatLng().wrap();
                points[index] = [location.lng, Math.max(-90, Math.min(90, location.lat))];
                polygon.setLatLngs(latLngs());
            });
            marker.on('dragend', function () { dragging = false; dirty(); render(); });
            const next = points[(index + 1) % points.length];
            const middle = map.layerPointToLatLng(map.latLngToLayerPoint([point[1], point[0]])
                .add(map.latLngToLayerPoint([next[1], next[0]])).divideBy(2));
            L.marker(middle, { icon: markerIcon('midpoint-dot'), title: 'Add corner on this edge' })
                .addTo(handles).on('click', function () {
                    snapshot();
                    points.splice(index + 1, 0, [middle.lng, middle.lat]);
                    selected = index + 1;
                    render();
                });
        });
        updateButtons();
    }
    function setMode(value) {
        editing = value;
        selected = null;
        render();
        if (!checkedSignature) status(hint());
    }
    function check() {
        const report = rules.validate(points, turf);
        checkedSignature = report.valid ? report.signature : null;
        status(report.valid ? 'Boundary check passed. Ready to apply.' : report.issues.join('\n'), report.valid ? 'success' : 'error');
        updateButtons();
        send(report);
        return report;
    }
    controls.view.addEventListener('click', function () { setMode(false); });
    document.getElementById('show-license').addEventListener('click', function () {
        document.getElementById('license-dialog').showModal();
    });
    controls.edit.addEventListener('click', function () { setMode(true); });
    controls.undo.addEventListener('click', function () {
        if (!history.length) return;
        points = history.pop();
        selected = null;
        dirty();
        render();
    });
    controls['remove-corner'].addEventListener('click', function () {
        if (selected === null || points.length <= 3) return;
        snapshot();
        points.splice(selected, 1);
        selected = null;
        render();
    });
    controls.check.addEventListener('click', check);
    controls.apply.addEventListener('click', function () {
        if (dragging || !checkedSignature || JSON.stringify(rules.closedRing(points)) !== checkedSignature) return;
        const report = check();
        if (report.valid) send({ type: 'apply', coordinates: rules.closedRing(points), signature: report.signature });
    });
    controls['map-background'].addEventListener('change', function () {
        map.removeLayer(background);
        background = backgrounds[controls['map-background'].value];
        controls['map-notice'].hidden = true;
        background.addTo(map);
    });
    // Only boundary mutations invalidate validation; panning and map-layer changes do not.
    map.on('zoomend', function () { if (editing && !dragging) render(); });
    const observer = new ResizeObserver(function () {
        map.invalidateSize({ pan: false });
        fitBoundary();
    });
    observer.observe(document.getElementById('map'));
    window.addEventListener('pagehide', function () { observer.disconnect(); }, { once: true });

    window.CopraFarmBoundaryEditor = {
        loadExisting: function (coordinates) {
            points = rules.capturedPoints(coordinates);
            history = [];
            checkedSignature = null;
            editing = false;
            selected = null;
            render();
            status(hint());
            send({ type: 'dirty' });
            requestAnimationFrame(function () {
                map.invalidateSize({ pan: false });
                fitBoundary();
            });
        },
        check: check
    };
    updateButtons();
})();
