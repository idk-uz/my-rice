const {test} = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");
const root = path.join(__dirname, "..");
const code = fs.readFileSync(path.join(root, "plasma/effects/myricemotion/contents/code/main.js"), "utf8");
const source = require("../source-rice/hyprland-animations.json");
function fixture(multiplier = 1, grabbed = false) {
    const handlers = {}, calls = [], canceled = [];
    vm.runInNewContext(code, {
        effects: {windowAdded: {connect: f => handlers.open = f}, windowClosed: {connect: f => handlers.close = f}},
        effect: {isGrabbed: () => grabbed},
        Effect: {WindowAddedGrabRole: 1, WindowClosedGrabRole: 2, Scale: "scale", Opacity: "opacity"},
        QEasingCurve: {OutCubic: "out", InCubic: "in"},
        animate: details => (calls.push(details), [calls.length]),
        cancel: id => canceled.push(id[0]),
        animationTime: n => n * multiplier,
    });
    return {handlers, calls, canceled};
}
test("keeps the original zoom and open/close timing", () => {
    const f = fixture();
    const win = {visible: true, normalWindow: true};
    f.handlers.open(win);
    f.handlers.close(win);
    const orig = name => source.items.find(x => x.leaf === name);
    assert.equal(f.calls[0].duration, orig("windowsIn").speed * 100);
    assert.equal(f.calls[0].animations[0].from, parseInt(orig("windowsIn").style.split(" ")[1], 10) / 100);
    assert.equal(f.calls[0].animations[1].duration, orig("fadeIn").speed * 100);
    assert.equal(f.calls[1].duration, orig("windowsOut").speed * 100);
    assert.equal(f.calls[1].animations[0].to, parseInt(orig("windowsOut").style.split(" ")[1], 10) / 100);
    assert.deepEqual(f.canceled, [1]);
});
test("leaves docks and pop-ups alone and respects the system animation setting", () => {
    const f = fixture();
    f.handlers.open({visible: true, normalWindow: true, dock: true});
    f.handlers.close({visible: true, dialog: true, popupWindow: true});
    assert.equal(f.calls.length, 0);
    const grabbed = fixture(1, true);
    grabbed.handlers.open({visible: true, normalWindow: true});
    assert.equal(grabbed.calls.length, 0);
    const off = fixture(0);
    off.handlers.open({visible: true, normalWindow: true});
    assert.equal(off.calls.length, 0);
});
