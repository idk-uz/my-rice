const { test } = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");
const code = fs.readFileSync(require("node:path").join(__dirname, "../plasma/panels.js"), "utf8");
const task = "org.kde.plasma.icontasks";
const pager = "org.kde.plasma.pager";
const launch = "org.kde.plasma.kickoff";
const clock = "org.kde.plasma.digitalclock";
function fixture() {
    const ps = [], output = [];
    class Panel {
        constructor() { this.location = "top"; this.items = []; this.config = {}; ps.push(this); }
        addWidget(entry) {
            const w = typeof entry === "string"
                ? {type: entry, owner: null, remove() { this.owner.items.splice(this.owner.items.indexOf(this), 1); }}
                : entry;
            if (w.owner) w.remove();
            w.owner = this;
            this.items.push(w);
            return w;
        }
        widgets(type) { return this.items.filter(w => w.type === type); }
        writeConfig(k, v) { this.config[k] = v; }
        readConfig(k, fallback) { return this.config[k] ?? fallback; }
        remove() { ps.splice(ps.indexOf(this), 1); }
    }
    const ctx = { Panel, panels: () => ps.slice(), print: (x) => output.push(x),
        knownWidgetTypes: [task, pager, launch, clock, "org.kde.plasma.systemtray", "org.kde.plasma.panelspacer"] };
    return {ps, ctx, output, run: () => vm.runInNewContext(code, ctx)};
}
test("moves the dock without losing pinned apps, the launcher, or the clock", () => {
    const f = fixture();
    const panel = new f.ctx.Panel();
    panel.location = "bottom";
    panel.addWidget(launch);
    const w = panel.addWidget(task);
    w.pins = ["Dolphin"];
    panel.addWidget(clock);
    panel.addWidget(pager);
    f.run();
    assert.equal(f.output[0], "my-rice:ok");
    assert.equal(panel.location, "top");
    assert.deepEqual(panel.items.map(x => x.type), [launch, clock]);
    const dock = f.ps[1];
    assert.equal(dock.location, "bottom");
    assert.equal(dock.lengthMode, "fit");
    assert.equal(dock.items[0], w);
    assert.deepEqual(w.pins, ["Dolphin"]);
    f.run();
    assert.equal(f.output[1], "my-rice:already");
    assert.equal(f.ps.length, 2);
});
test("sets up a top bar and dock on an empty desktop", () => {
    const f = fixture();
    f.run();
    assert.equal(f.ps.length, 2);
    assert.equal(f.ps.find(p => p.location === "bottom").widgets(task).length, 1);
    assert.equal(f.ps.find(p => p.location === "top").widgets(clock).length, 1);
});
test("doesn't touch a custom panel layout", () => {
    const f = fixture();
    const p = new f.ctx.Panel();
    p.location = "top";
    assert.throws(f.run, /default panel layout/);
    assert.equal(f.ps.length, 1);
    assert.equal(p.location, "top");
});
test("stops before changing anything if a required widget is missing", () => {
    const f = fixture();
    f.ctx.knownWidgetTypes = [task];
    assert.throws(f.run, /missing this widget/);
    assert.equal(f.ps.length, 0);
});
