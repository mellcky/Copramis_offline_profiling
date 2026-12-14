/* COPRA single-farm GeoRoots adaptation, 2026-12-05. GPLv3 or later. */
(function installCopraFarmBoundaryEditorBridge() {
    'use strict';
    const rules = window.CopraBoundaryRules;
    const controls = {};
    ['view', 'edit', 'undo', 'check', 'apply', 'boundary-status', 'corner-actions',
        'selected-corner', 'remove-corner', 'map-background', 'map-notice'].forEach(function (id) {
        controls[id] = document.getElementById(id);
    });
    let points = [];
    let history = [];
    let editing = false;
    let selected = null;
    let checkedSignature = null;
    let dragging = false;
    const map = L.map('map', { zoomControl: true, doubleClickZoom: false }).setView([0, 0], 2);
    const polygon = L.polygon([], { color: '#a67100', weight: 3, fillColor: '#cc8900', fillOpacity: 0.15 }).addTo(map);
    const handles = L.layerGroup().addTo(map);
    const backgrounds = {
        street: L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
            maxZoom: 19, attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
        }),
        satellite: L.tileLayer('https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}', {
            maxZoom: 19, attribution: 'Tiles &copy; Esri'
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
        return editing ? 'Drag a corner to move it. Tap + to add; tap a corner to remove.' : 'Inspect the boundary, or tap Edit points to adjust it.';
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
    function markerIcon(kind, active) {
        return L.divIcon({ className: 'corner-handle', iconSize: [44, 44], iconAnchor: [22, 22],
            html: '<div class="' + kind + (active ? ' selected' : '') + '">' + (kind === 'midpoint-dot' ? '+' : '') + '</div>' });
    }
    function render() {
        polygon.setLatLngs(latLngs());
        handles.clearLayers();
        if (editing) points.forEach(function (point, index) {
            const marker = L.marker([point[1], point[0]], {
                draggable: true, autoPan: true, icon: markerIcon('corner-dot', selected === index),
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
    const observer = new ResizeObserver(function () { map.invalidateSize({ pan: false }); });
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
                map.fitBounds(polygon.getBounds(), { padding: [36, 36], maxZoom: 18, animate: false });
            });
        },
        check: check
    };
    updateButtons();
})();
