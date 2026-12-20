// Start with Plasma's default panel or a clean slate. Leave custom layouts alone.
print(function () {
    var taskType = "org.kde.plasma.icontasks";
    var marker = "MyRiceSetup";
    function styleDock(dock) {
        dock.height = 44;
        dock.alignment = "center";
        dock.lengthMode = "fit";
        dock.hiding = "dodgewindows";
        dock.floating = true;
        dock.opacity = "translucent";
    }
    var panelList = panels();
    for (var i = 0; i < panelList.length; i++) {
        panelList[i].currentConfigGroup = [marker];
        if (panelList[i].readConfig("role", "") === "dock") {
            styleDock(panelList[i]);
            return "my-rice:already";
        }
    }
    if (panelList.length > 1 || (panelList.length === 1 && panelList[0].location !== "bottom")) {
        throw new Error("This isn't the default panel layout. See the README for manual setup.");
    }
    var top = panelList[0] || null;
    var task = null;
    if (top) {
        var apps = top.widgets(taskType);
        if (apps.length !== 1) throw new Error("The bottom panel needs exactly one Icons-only Task Manager.");
        task = apps[0];
    }
    var launch = "org.kde.plasma.kickoff";
    var clock = "org.kde.plasma.digitalclock";
    var tray = "org.kde.plasma.systemtray";
    var spacer = "org.kde.plasma.panelspacer";
    var required = top ? [taskType] : [taskType, launch, clock, tray, spacer];
    for (var j = 0; j < required.length; j++) {
        if (knownWidgetTypes.indexOf(required[j]) < 0) throw new Error("Plasma is missing this widget: " + required[j]);
    }

    var dock = new Panel();
    dock.location = "bottom";
    styleDock(dock);
    // Move the existing task manager so it keeps its pinned apps.
    if (task) dock.addWidget(task);
    else dock.addWidget(taskType);
    if (dock.widgets(taskType).length !== 1) {
        dock.remove();
        throw new Error("Couldn't add the Icons-only Task Manager to the dock.");
    }

    if (!top) {
        top = new Panel();
        top.addWidget(launch);
        top.addWidget(spacer);
        top.addWidget(tray);
        top.addWidget(clock);
    }
    top.location = "top";
    top.height = 28;
    top.lengthMode = "fill";
    top.hiding = "none";
    top.floating = false;
    top.opacity = "translucent";
    // Remove the pager from the bar. The virtual desktops stay as they are.
    var pagers = top.widgets("org.kde.plasma.pager");
    for (var k = 0; k < pagers.length; k++) pagers[k].remove();
    dock.currentConfigGroup = [marker];
    dock.writeConfig("role", "dock");
    return "my-rice:ok";
}());
