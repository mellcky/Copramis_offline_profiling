// Run: node --test test/georoot_editor_test.cjs
// Browser coverage also runs when Playwright is installed. Set GEOROOT_BROWSER
// to a local Chrome/Chromium executable when using a system browser.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { pathToFileURL } = require('node:url');
const root = path.resolve(__dirname, '../assets/georoot/editor');
const rules = require(path.join(root, 'copra-boundary-rules.js'));
const context = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(root, 'turf.min.js'), 'utf8'), context);
const turf = context.turf;
const square = [[35, -6], [35.002, -6], [35.002, -6.002], [35, -6.002]];

test('valid farm rings are closed once, without modifying input coordinates', () => {
    const input = structuredClone(square);
    const report = rules.validate(input, turf);
    assert.equal(report.valid, true);
    assert.deepEqual(JSON.parse(report.signature), [...square, square[0]]);
    assert.deepEqual(input, square);
    assert.equal(rules.validate([...square, square[0]], turf).signature, report.signature);
});

test('rejects invalid coordinates, too few distinct corners, duplicates, zero area, and crossed edges', () => {
    const invalid = [
        [], [[0, 0], [1, 1]], [[0, 0], [1, 1], [0, 0]],
        [[181, 0], [1, 1], [1, 0]], [[0, 91], [1, 1], [1, 0]],
        [[NaN, 0], [1, 1], [1, 0]], [[Infinity, 0], [1, 1], [1, 0]],
        [['35', -6], ...square.slice(1)],
        [square[0], square[1], square[1], square[2], square[3]],
        [square[0], [35.0000001, -6], ...square.slice(1)],
        [[0, 0], [1, 0], [2, 0]],
        [[0, 0], [1, 1], [0, 1], [1, 0]],
    ];
    invalid.forEach((points) => {
        const result = rules.validate(points, turf);
        assert.equal(result.valid, false, JSON.stringify(points));
        assert.ok(result.issues.length > 0);
    });
});

test('captured repeats load unchanged for review but fail boundary validation', () => {
    const repeated = [square[0], square[0], square[0]];
    assert.deepEqual(rules.capturedPoints(repeated), repeated);
    assert.equal(rules.validate(repeated, turf).valid, false);
    assert.throws(() => rules.closedRing(repeated), /3 captured points represent only 1 distinct location/);
});

test('stationary capture reports duplicates, captured count, distinct locations, and zero area', () => {
    const report = rules.validate(Array.from({ length: 5 }, () => square[0].slice()), turf);
    assert.equal(report.valid, false);
    assert.equal(report.capturedPointCount, 5);
    assert.equal(report.distinctLocationCount, 1);
    assert.equal(report.areaSquareMeters, 0);
    assert.deepEqual(report.duplicatePointGroups, [[1, 2, 3, 4, 5]]);
    assert.match(report.issues[0], /Duplicate points detected: points 1, 2, 3, 4, 5 repeat the same location/);
    assert.match(report.issues.join('\n'), /5 points were captured.*only 1 distinct location/);
    assert.match(report.issues.join('\n'), /no farm area/);
    assert.doesNotMatch(report.issues.join('\n'), /needs at least three/);
});

test('identifies separate duplicate groups and preserves legitimate closing coordinates', () => {
    const report = rules.validate([square[0], square[0], square[1], square[1], square[0]], turf);
    assert.equal(report.valid, false);
    assert.equal(report.capturedPointCount, 5);
    assert.equal(report.distinctLocationCount, 2);
    assert.deepEqual(report.duplicatePointGroups, [[1, 2, 5], [3, 4]]);
    assert.equal(rules.validate([...square, square[0]], turf).valid, true);
    assert.equal(rules.validate([square[0], ...square], turf).valid, false);
});

let chromium;
try { ({ chromium } = require('playwright')); } catch (_) { /* Optional browser dependency. */ }

test('mobile editor: offline layout, edit/add/remove/drag, validation, undo, apply, reload', { skip: !chromium }, async (t) => {
    const browser = await chromium.launch({ headless: true, executablePath: process.env.GEOROOT_BROWSER || undefined });
    t.after(() => browser.close());
    const page = await browser.newPage({ viewport: { width: 390, height: 650 }, isMobile: true, hasTouch: true });
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    await page.route('**/*', (route) => route.request().url().startsWith('file:') ? route.continue() : route.abort());
    await page.addInitScript(() => {
        window.messages = [];
        window.CopraFarmBoundaryEditorChannel = { postMessage: (value) => window.messages.push(JSON.parse(value)) };
    });
    await page.goto(pathToFileURL(path.join(root, 'georoots-editor.html')).href);
    await page.evaluate((points) => window.CopraFarmBoundaryEditor.loadExisting(points), square);
    await page.waitForSelector('.leaflet-interactive');
    assert.equal(await page.locator('.review-point').count(), 4, 'captured corners are visible immediately in View mode');
    assert.equal(await page.locator('#boundary-summary').textContent(), '4 captured points');
    assert.equal(await page.locator('#apply').isDisabled(), true);
    assert.equal(await page.locator('input[type=file], #btn-export, #propertiesModal, #btn-add-polygon, #autoCleanModal').count(), 0);
    await page.locator('#check').click();
    assert.equal(await page.locator('#apply').isEnabled(), true);
    await page.locator('#map-background').selectOption('satellite');
    assert.equal(await page.locator('#apply').isEnabled(), true, 'map background is not a boundary mutation');
    await page.locator('.credits summary').click();
    await page.locator('#show-license').click();
    assert.equal(await page.locator('#license-dialog').isVisible(), true);
    await page.getByRole('button', { name: 'Close license' }).click();
    await page.locator('.credits summary').click();
    assert.equal(await page.locator('#apply').isEnabled(), true, 'license display preserves the reviewed boundary');

    for (const [width, height] of [[320, 568], [390, 650], [740, 300]]) {
        await page.setViewportSize({ width, height });
        await page.waitForTimeout(100);
        const layout = await page.evaluate(() => ({
            map: document.querySelector('#map').getBoundingClientRect().height,
            overflow: document.body.scrollWidth > window.innerWidth,
            controls: [...document.querySelectorAll('.toolbar button')].map((button) => {
                const rect = button.getBoundingClientRect();
                return rect.height >= 44 && rect.right <= innerWidth && rect.bottom <= innerHeight;
            }),
        }));
        assert.equal(layout.overflow, false);
        assert.ok(layout.map > height * .55, `${width}x${height}: map height ${layout.map}`);
        assert.ok(layout.controls.every(Boolean));
    }
    await page.setViewportSize({ width: 390, height: 650 });
    await page.locator('#edit').click();
    await page.locator('.midpoint-dot').first().click();
    assert.equal(await page.locator('.corner-dot').count(), 5);
    assert.equal(await page.locator('#apply').isDisabled(), true);
    await page.locator('#undo').click();
    assert.equal(await page.locator('.corner-dot').count(), 4);
    await page.locator('.corner-dot').first().click();
    await page.locator('#remove-corner').click();
    assert.equal(await page.locator('.corner-dot').count(), 3);
    await page.locator('.corner-dot').first().click();
    assert.equal(await page.locator('#remove-corner').isDisabled(), true);
    await page.locator('#undo').click();

    await page.locator('#check').click();
    const handle = await page.locator('.corner-dot').first().boundingBox();
    await page.mouse.move(handle.x + handle.width / 2, handle.y + handle.height / 2);
    await page.mouse.down();
    await page.mouse.move(handle.x + 20, handle.y + 20, { steps: 8 });
    await page.mouse.up();
    assert.equal(await page.locator('#apply').isDisabled(), true, 'drag invalidates validation');
    await page.locator('#undo').click();
    await page.locator('#check').click();
    await page.locator('#apply').click();
    const applied = await page.evaluate(() => window.messages.filter((message) => message.type === 'apply').at(-1));
    assert.deepEqual(applied.coordinates, [...square, square[0]]);
    assert.deepEqual(JSON.parse(applied.signature), applied.coordinates);

    await page.evaluate(() => window.CopraFarmBoundaryEditor.loadExisting([[0, 0], [1, 1], [0, 1], [1, 0]]));
    await page.locator('#check').click();
    assert.equal(await page.locator('#apply').isDisabled(), true);
    assert.match(await page.locator('#boundary-status').textContent(), /crosses itself/);
    await page.evaluate(() => window.CopraFarmBoundaryEditor.loadExisting([[35, -6], [35, -6], [35, -6]]));
    assert.equal(await page.locator('.review-point.overlapping').textContent(), '\u00d73', 'coincident points show a visible overlap count in View mode');
    assert.match(await page.locator('#boundary-status').textContent(), /overlap on the map/);
    const visiblePoint = await page.locator('.review-point.overlapping').boundingBox();
    const mapBox = await page.locator('#map').boundingBox();
    assert.ok(visiblePoint && visiblePoint.x >= mapBox.x && visiblePoint.y >= mapBox.y && visiblePoint.x + visiblePoint.width <= mapBox.x + mapBox.width && visiblePoint.y + visiblePoint.height <= mapBox.y + mapBox.height, 'coincident captured points are centered inside the map');
    assert.equal(await page.locator('#check').isEnabled(), true, 'captured repeats can reach review');
    await page.locator('#check').click();
    assert.equal(await page.locator('#apply').isDisabled(), true);
    assert.match(await page.locator('#boundary-status').textContent(), /Duplicate points detected: points 1, 2, 3 repeat the same location/);
    assert.match(await page.locator('#boundary-status').textContent(), /3 points were captured.*only 1 distinct location/);
    await page.locator('#edit').click();
    assert.equal(await page.locator('.corner-dot').count(), 3, 'invalid captured corners remain editable');
    await page.evaluate(() => window.CopraFarmBoundaryEditor.loadExisting([[35, -6], [35.00002, -6], [35.00002, -6.00002]]));
    await page.waitForFunction(() => document.querySelector('path.leaflet-interactive').getBoundingClientRect().width > 40);
    assert.equal(await page.locator('.review-point').count(), 3, 'nearby distinct corners remain visible at a closer zoom');

    // A modal WebView can receive coordinates before its final size is known.
    await page.evaluate(() => {
        document.querySelector('#editor').style.height = '0px';
        window.CopraFarmBoundaryEditor.loadExisting([[40, -10], [40.002, -10], [40.002, -10.002]]);
    });
    await page.waitForTimeout(50);
    await page.evaluate(() => { document.querySelector('#editor').style.height = '100%'; });
    await page.waitForFunction(() => {
        const map = document.querySelector('#map').getBoundingClientRect();
        return [...document.querySelectorAll('.review-point')].every(point => {
            const rect = point.getBoundingClientRect();
            return rect.left >= map.left && rect.right <= map.right && rect.top >= map.top && rect.bottom <= map.bottom;
        });
    });
    await page.evaluate((points) => window.CopraFarmBoundaryEditor.loadExisting(points), square);
    assert.equal(await page.locator('#undo').isDisabled(), true);
    assert.equal(await page.locator('#apply').isDisabled(), true);
    assert.deepEqual(errors, []);
    if (process.env.GEOROOT_SCREENSHOT) await page.screenshot({ path: process.env.GEOROOT_SCREENSHOT });
});
