import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services

PluginComponent {
    id: root

    property bool hubOpen: false
    property int activeTab: 0 // 0 = Gallery, 1 = Workspaces, 2 = Settings
    property int targetWorkspace: 0 // 0 = current active workspace, 1..10 = specific workspace
    property int groupPickerWs: 0 // 0 = closed, 1..10 = picking category group for that workspace
    property string selectedCategory: "all"
    property string selectedEffect: "random"
    property string selectedDuration: "1.0"
    property string selectedFps: "144"
    property bool syncMatugen: true
    property string autoCycle: "off"
    property string randomScope: "all" // "all" or "category"
    property bool pauseOnBattery: false
    property bool pauseOnFullscreen: true
    property bool perWorkspace: false
    property string currentWallpaper: ""
    property string toastText: ""

    property var categories: []
    property int totalCount: 0
    property var allItems: []
    property var wsMap: ({})
    property var wsGroups: ({})
    property int page: 0
    readonly property int pageSize: 12
    readonly property int totalPages: Math.max(1, Math.ceil(allItems.length / pageSize))
    readonly property var pageItems: allItems.slice(page * pageSize, (page + 1) * pageSize)

    readonly property var effectsList: ["random", "grow", "wipe", "wave", "outer", "center", "fade", "left", "right", "top", "bottom", "any"]
    readonly property var durationList: ["0.4", "0.7", "1.0", "1.4", "2.0"]
    readonly property var fpsList: ["60", "120", "144"]
    readonly property var cycleList: ["off", "5m", "15m", "30m", "1h", "2h", "reboot"]
    readonly property string cfgPath: Quickshell.env("HOME") + "/.config/dms/wallpaper-hub.json"
    readonly property string helperPath: Quickshell.env("HOME") + "/.local/bin/wallpaper-hub"
    readonly property int activeWsId: Hyprland.focusedWorkspace?.id ?? 1

    function wsBadgesFor(path) {
        const res = [];
        if (!root.wsMap || !path)
            return res;
        for (const k in root.wsMap) {
            if (root.wsMap[k] === path)
                res.push(k);
        }
        res.sort((a, b) => Number(a) - Number(b));
        return res;
    }

    function showToast(msg) {
        root.toastText = msg;
        toastTimer.restart();
    }

    function saveConfig() {
        const obj = {
            category: root.selectedCategory,
            effect: root.selectedEffect,
            duration: root.selectedDuration,
            fps: root.selectedFps,
            syncMatugen: root.syncMatugen,
            autoCycle: root.autoCycle,
            randomScope: root.randomScope,
            pauseOnBattery: root.pauseOnBattery,
            pauseOnFullscreen: root.pauseOnFullscreen,
            perWorkspace: root.perWorkspace
        };
        saveProc.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1\"", "--", root.cfgPath, JSON.stringify(obj, null, 2)];
        saveProc.running = false;
        saveProc.running = true;
        updateCycleTimer();
    }

    function loadConfig() {
        loadCfgProc.command = ["sh", "-c", "cat \"$1\" 2>/dev/null || echo '{}'", "--", root.cfgPath];
        loadCfgProc.running = false;
        loadCfgProc.running = true;
    }

    function refreshCurrent() {
        curProc.command = ["sh", "-c", "cat \"$HOME/.cache/current_wallpaper\" 2>/dev/null || true"];
        curProc.running = false;
        curProc.running = true;
    }

    function refreshCategories() {
        catProc.command = [root.helperPath, "categories"];
        catProc.running = false;
        catProc.running = true;
    }

    function refreshList(catName) {
        listProc.command = [root.helperPath, "list", catName || root.selectedCategory];
        listProc.running = false;
        listProc.running = true;
    }

    function refreshWsMap() {
        wsMapProc.command = [root.helperPath, "ws-map"];
        wsMapProc.running = false;
        wsMapProc.running = true;
        wsGroupsProc.command = [root.helperPath, "ws-groups"];
        wsGroupsProc.running = false;
        wsGroupsProc.running = true;
    }

    function applyWallpaper(path) {
        if (!path)
            return;
        const targetWs = root.perWorkspace ? (root.targetWorkspace > 0 ? root.targetWorkspace : root.activeWsId) : 0;
        if (root.perWorkspace && targetWs !== root.activeWsId) {
            assignToWorkspace(targetWs, path);
            return;
        }
        root.currentWallpaper = path;
        const cmd = [root.helperPath, "apply", path, root.selectedEffect];
        if (root.perWorkspace)
            cmd.push(String(targetWs));
        actionProc.command = cmd;
        actionProc.running = false;
        actionProc.running = true;
        if (root.perWorkspace) {
            const copy = Object.assign({}, root.wsMap);
            copy[String(targetWs)] = path;
            root.wsMap = copy;
        }
        showToast(root.perWorkspace ? ("Set for Workspace " + targetWs) : ("Applied · " + root.selectedEffect));
    }

    function assignToWorkspace(wsId, path) {
        if (!path || wsId <= 0)
            return;
        const copy = Object.assign({}, root.wsMap);
        copy[String(wsId)] = path;
        root.wsMap = copy;
        const gcopy = Object.assign({}, root.wsGroups);
        delete gcopy[String(wsId)];
        root.wsGroups = gcopy;
        if (wsId === root.activeWsId && root.perWorkspace) {
            root.currentWallpaper = path;
            actionProc.command = [root.helperPath, "apply", path, root.selectedEffect, String(wsId)];
            actionProc.running = false;
            actionProc.running = true;
        } else {
            wsOpProc.command = [root.helperPath, "ws-set", String(wsId), path];
            wsOpProc.running = false;
            wsOpProc.running = true;
        }
        showToast("Assigned to Workspace " + wsId);
    }

    function assignGroupToWorkspace(wsId, catName) {
        if (wsId <= 0 || !catName)
            return;
        if (!root.perWorkspace) {
            root.perWorkspace = true;
            root.saveConfig();
        }
        const gcopy = Object.assign({}, root.wsGroups);
        gcopy[String(wsId)] = catName;
        root.wsGroups = gcopy;
        const copy = Object.assign({}, root.wsMap);
        delete copy[String(wsId)];
        root.wsMap = copy;
        wsOpProc.command = [root.helperPath, "ws-group-set", String(wsId), catName];
        wsOpProc.running = false;
        wsOpProc.running = true;
        root.groupPickerWs = 0;
        if (wsId === root.activeWsId) {
            actionProc.command = [root.helperPath, "random", catName, root.selectedEffect];
            actionProc.running = false;
            actionProc.running = true;
        }
        showToast("Workspace " + wsId + " → " + catName);
    }

    function unsetWorkspace(wsId) {
        if (wsId <= 0)
            return;
        const copy = Object.assign({}, root.wsMap);
        delete copy[String(wsId)];
        root.wsMap = copy;
        const gcopy = Object.assign({}, root.wsGroups);
        delete gcopy[String(wsId)];
        root.wsGroups = gcopy;
        wsOpProc.command = [root.helperPath, "ws-unset", String(wsId)];
        wsOpProc.running = false;
        wsOpProc.running = true;
        showToast("Cleared Workspace " + wsId);
    }

    function applyRandom() {
        const pool = root.randomScope === "all" ? "all" : root.selectedCategory;
        actionProc.command = [root.helperPath, "random", pool, root.selectedEffect];
        actionProc.running = false;
        actionProc.running = true;
        showToast("Random · " + root.selectedEffect);
    }

    function openWallpapersFolder() {
        folderProc.command = ["xdg-open", Quickshell.env("HOME") + "/Pictures/Wallpapers"];
        folderProc.running = false;
        folderProc.running = true;
    }

    function applyPrev() {
        actionProc.command = [root.helperPath, "prev"];
        actionProc.running = false;
        actionProc.running = true;
        showToast("Previous wallpaper");
    }

    function clearWsMap() {
        clearWsProc.command = [root.helperPath, "clear-ws"];
        clearWsProc.running = false;
        clearWsProc.running = true;
        root.wsMap = ({});
        root.wsGroups = ({});
        root.groupPickerWs = 0;
        showToast("Workspace map cleared");
    }

    function clearHistory() {
        clearHistProc.command = [root.helperPath, "clear-history"];
        clearHistProc.running = false;
        clearHistProc.running = true;
        showToast("History cleared");
    }

    function updateCycleTimer() {
        const map = { "5m": 300000, "15m": 900000, "30m": 1800000, "1h": 3600000, "2h": 7200000 };
        const ms = map[root.autoCycle] || 0;
        if (ms > 0) {
            autoCycleTimer.interval = ms;
            autoCycleTimer.restart();
        } else {
            autoCycleTimer.stop();
        }
    }

    function open() {
        root.hubOpen = true;
        refreshCurrent();
        refreshCategories();
        refreshWsMap();
        refreshList(root.selectedCategory);
    }

    function close() {
        root.hubOpen = false;
    }

    function toggle() {
        if (root.hubOpen)
            close();
        else
            open();
    }

    Component.onCompleted: {
        loadConfig();
        refreshCurrent();
        refreshCategories();
        refreshWsMap();
    }

    Timer {
        id: autoCycleTimer
        repeat: true
        running: false
        onTriggered: {
            actionProc.command = [root.helperPath, "ws-cycle", String(root.activeWsId)];
            actionProc.running = false;
            actionProc.running = true;
        }
    }

    Timer {
        id: toastTimer
        interval: 1800
        repeat: false
        onTriggered: root.toastText = ""
    }

    Process { id: saveProc }
    Process { id: clearWsProc }
    Process { id: clearHistProc }
    Process { id: wsOpProc }
    Process { id: folderProc }

    Process {
        id: loadCfgProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const cfg = JSON.parse((text || "{}").trim() || "{}");
                    if (cfg.category) root.selectedCategory = String(cfg.category);
                    if (cfg.effect) root.selectedEffect = String(cfg.effect);
                    if (cfg.duration) root.selectedDuration = String(cfg.duration);
                    if (cfg.fps) root.selectedFps = String(cfg.fps);
                    if (cfg.syncMatugen !== undefined) root.syncMatugen = Boolean(cfg.syncMatugen);
                    if (cfg.autoCycle) root.autoCycle = String(cfg.autoCycle);
                    if (cfg.randomScope) root.randomScope = String(cfg.randomScope);
                    if (cfg.pauseOnBattery !== undefined) root.pauseOnBattery = Boolean(cfg.pauseOnBattery);
                    if (cfg.pauseOnFullscreen !== undefined) root.pauseOnFullscreen = Boolean(cfg.pauseOnFullscreen);
                    if (cfg.perWorkspace !== undefined) root.perWorkspace = Boolean(cfg.perWorkspace);
                    root.updateCycleTimer();
                } catch (e) {}
            }
        }
    }

    Process {
        id: curProc
        stdout: StdioCollector {
            onStreamFinished: {
                const s = (text || "").trim();
                if (s) root.currentWallpaper = s;
            }
        }
    }

    Process {
        id: catProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse((text || "{}").trim() || "{}");
                    root.totalCount = data.total || 0;
                    root.categories = Array.isArray(data.categories) ? data.categories : [];
                } catch (e) {}
            }
        }
    }

    Process {
        id: wsMapProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const m = JSON.parse((text || "{}").trim() || "{}");
                    if (m && typeof m === "object")
                        root.wsMap = m;
                } catch (e) {
                    root.wsMap = ({});
                }
            }
        }
    }

    Process {
        id: wsGroupsProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const g = JSON.parse((text || "{}").trim() || "{}");
                    if (g && typeof g === "object")
                        root.wsGroups = g;
                } catch (e) {
                    root.wsGroups = ({});
                }
            }
        }
    }

    Process {
        id: listProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse((text || "[]").trim() || "[]");
                    root.allItems = Array.isArray(arr) ? arr : [];
                    root.page = 0;
                } catch (e) {
                    root.allItems = [];
                }
            }
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: {
                const s = (text || "").trim();
                if (s) root.currentWallpaper = s;
            }
        }
    }

    IpcHandler {
        target: "wallpaperHub"

        function toggle(): string {
            root.toggle();
            return root.hubOpen ? "open" : "closed";
        }
        function open(): string {
            root.open();
            return "open";
        }
        function close(): string {
            root.close();
            return "closed";
        }
        function random(): string {
            root.applyRandom();
            return "randomized";
        }
        function prev(): string {
            root.applyPrev();
            return "previous";
        }
        function status(): string {
            return (root.hubOpen ? "open" : "closed") + ":" + root.selectedCategory + ":" + root.selectedEffect + ":" + root.selectedDuration + "s:" + root.selectedFps + "fps:" + root.autoCycle + ":ws=" + root.perWorkspace + ":matugen=" + root.syncMatugen;
        }
    }

    component PillChip: Rectangle {
        id: chip
        property string label: ""
        property bool active: false
        property bool tonal: false
        property string iconName: ""
        property bool showBorder: true
        signal clicked()

        height: 30
        width: chipRow.implicitWidth + 20
        radius: active ? 10 : 15
        color: active ? (tonal ? Theme.primaryContainer : Theme.primary) : (chipArea.containsMouse ? Theme.surfaceHover : Theme.surfaceContainerHighest)
        border.width: (!active && showBorder) ? 1 : 0
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.35)
        scale: chipArea.pressed ? 0.95 : 1.0

        Behavior on radius {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
        Behavior on color {
            ColorAnimation { duration: 140 }
        }
        Behavior on scale {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }

        RowLayout {
            id: chipRow
            anchors.centerIn: parent
            spacing: 5

            DIcon {
                visible: chip.iconName !== ""
                name: chip.iconName
                size: 14
                color: chip.active ? (chip.tonal ? Theme.onPrimaryContainer : Theme.primaryText) : Theme.surfaceVariantText
            }

            StyledText {
                text: chip.label
                font.pixelSize: Theme.fontSizeSmall
                font.weight: chip.active ? Theme.fontWeightBold : Theme.fontWeightMedium
                color: chip.active ? (chip.tonal ? Theme.onPrimaryContainer : Theme.primaryText) : Theme.surfaceText
            }
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component M3Switch: Rectangle {
        id: sw
        property bool checked: false
        signal toggled()

        width: 50
        height: 28
        radius: 14
        color: checked ? Theme.primary : Theme.surfaceContainerHighest
        border.width: checked ? 0 : 1.5
        border.color: Theme.withAlpha(Theme.outline, 0.7)

        Behavior on color { ColorAnimation { duration: 160 } }

        Rectangle {
            id: thumb
            width: swArea.pressed ? 24 : (sw.checked ? 22 : 16)
            height: swArea.pressed ? 24 : (sw.checked ? 22 : 16)
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            x: sw.checked ? (sw.width - width - 3) : 6
            color: sw.checked ? Theme.primaryText : Theme.surfaceVariantText

            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 140 } }

            DIcon {
                anchors.centerIn: parent
                name: sw.checked ? "check" : "close"
                size: 13
                visible: sw.checked
                color: Theme.primary
            }
        }

        MouseArea {
            id: swArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: sw.toggled()
        }
    }

    component SegmentedGroup: Rectangle {
        id: seg
        property var items: []
        property string currentValue: ""
        property string suffix: ""
        property bool compact: false
        signal selected(string value)

        implicitHeight: 34
        implicitWidth: segRow.implicitWidth + 6
        radius: 17
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.35)

        Row {
            id: segRow
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: seg.items
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool active: seg.currentValue === modelData
                    height: 28
                    width: segLbl.implicitWidth + (seg.compact ? 18 : 22)
                    radius: active ? 11 : 14
                    color: active ? Theme.primary : (sMouse.containsMouse ? Theme.surfaceHover : "transparent")
                    scale: sMouse.pressed ? 0.96 : 1.0

                    Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                    StyledText {
                        id: segLbl
                        anchors.centerIn: parent
                        text: modelData + seg.suffix
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: active ? Theme.fontWeightBold : Theme.fontWeightMedium
                        color: active ? Theme.primaryText : Theme.surfaceText
                    }

                    MouseArea {
                        id: sMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: seg.selected(modelData)
                    }
                }
            }
        }
    }

    component KeyBadge: Rectangle {
        id: kb
        property string label: ""
        implicitHeight: 22
        implicitWidth: kbTxt.implicitWidth + 12
        radius: 6
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.55)
        StyledText {
            id: kbTxt
            anchors.centerIn: parent
            text: kb.label
            font.pixelSize: Theme.fontSizeSmall - 1
            font.weight: Theme.fontWeightBold
            color: Theme.primary
        }
    }

    PanelWindow {
        id: win
        visible: root.hubOpen
        color: "transparent"

        WlrLayershell.namespace: "dms:wallpaper-hub"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: root.hubOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.withAlpha(Theme.backdropColor, 0.58)
            opacity: root.hubOpen ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }
        }

        FocusScope {
            id: focusScope
            anchors.fill: parent
            focus: root.hubOpen
            Keys.onEscapePressed: root.close()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Left && root.activeTab === 0 && root.page > 0) {
                    root.page--;
                    event.accepted = true;
                } else if (event.key === Qt.Key_Right && root.activeTab === 0 && root.page < root.totalPages - 1) {
                    root.page++;
                    event.accepted = true;
                } else if (event.key === Qt.Key_R) {
                    root.applyRandom();
                    event.accepted = true;
                } else if (event.key === Qt.Key_P) {
                    root.applyPrev();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Tab) {
                    root.activeTab = (root.activeTab + 1) % 3;
                    event.accepted = true;
                }
            }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: Math.min(parent.width - 64, root.activeTab === 2 ? 880 : (root.activeTab === 1 ? 980 : 1140))
                height: Math.min(parent.height - 80, root.activeTab === 2 ? Math.max(430, settingsLayout.implicitHeight + 104) : (root.activeTab === 1 ? 540 : 740))
                radius: 28
                clip: true
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Theme.withAlpha(Theme.outlineVariant, 0.55)
                scale: root.hubOpen ? 1.0 : 0.94
                opacity: root.hubOpen ? 1.0 : 0.0

                Behavior on width {
                    NumberAnimation {
                        duration: 185
                        easing.type: Easing.OutQuart
                    }
                }
                Behavior on height {
                    NumberAnimation {
                        duration: 185
                        easing.type: Easing.OutQuart
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.expressiveDurations.expressiveSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.expressiveCurves.expressiveSpatial
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.expressiveDurations.expressiveEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.expressiveCurves.expressiveEffects
                    }
                }

                ElevationShadow {
                    anchors.fill: parent
                    z: -1
                    level: Theme.elevationLevel3
                    fallbackOffset: 8
                    targetRadius: card.radius
                    targetColor: card.color
                    shadowOpacity: 0.42
                    shadowEnabled: Theme.elevationEnabled
                }

                // Block backdrop click-through
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 14

                    // Header row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 36
                            height: 36
                            radius: 18
                            color: Theme.withAlpha(Theme.primary, 0.16)
                            DIcon {
                                anchors.centerIn: parent
                                name: "wallpaper"
                                size: 19
                                color: Theme.primary
                            }
                        }

                        ColumnLayout {
                            spacing: 0
                            StyledText {
                                text: "Wallpaper Hub"
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Theme.fontWeightBold
                                color: Theme.surfaceText
                            }
                            StyledText {
                                text: root.allItems.length + " shown · " + root.totalCount + " total" + (root.perWorkspace ? (" · Workspace " + root.activeWsId) : "")
                                font.pixelSize: Theme.fontSizeSmall - 1
                                color: Theme.surfaceVariantText
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Segmented Gallery / Settings switch
                        Rectangle {
                            height: 36
                            width: tabRow.implicitWidth + 8
                            radius: 18
                            color: Theme.surfaceContainerHigh

                            Row {
                                id: tabRow
                                anchors.centerIn: parent
                                spacing: 4

                                Repeater {
                                    model: [
                                        { label: "Gallery", icon: "grid_view" },
                                        { label: "Workspaces", icon: "workspaces" },
                                        { label: "Settings", icon: "tune" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        required property int index
                                        readonly property bool active: root.activeTab === index
                                        height: 28
                                        width: tContent.implicitWidth + 22
                                        radius: 14
                                        color: active ? Theme.primaryContainer : (tMouse.containsMouse ? Theme.surfaceHover : "transparent")

                                        Behavior on color { ColorAnimation { duration: 150 } }

                                        RowLayout {
                                            id: tContent
                                            anchors.centerIn: parent
                                            spacing: 5
                                            DIcon {
                                                name: modelData.icon
                                                size: 15
                                                color: active ? Theme.onPrimaryContainer : Theme.surfaceVariantText
                                            }
                                            StyledText {
                                                text: modelData.label
                                                font.pixelSize: Theme.fontSizeSmall
                                                font.weight: active ? Theme.fontWeightBold : Font.Normal
                                                color: active ? Theme.onPrimaryContainer : Theme.surfaceText
                                            }
                                        }

                                        MouseArea {
                                            id: tMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.activeTab = index
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Previous button
                        Rectangle {
                            width: 34
                            height: 34
                            radius: 17
                            color: prevHistMouse.containsMouse ? Theme.surfaceHover : Theme.surfaceContainerHigh
                            DIcon {
                                anchors.centerIn: parent
                                name: "undo"
                                size: 17
                                color: Theme.surfaceText
                            }
                            MouseArea {
                                id: prevHistMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.applyPrev()
                            }
                        }

                        // Random button
                        Rectangle {
                            height: 34
                            width: randRow.implicitWidth + 24
                            radius: randMouse.pressed ? 10 : 17
                            color: randMouse.containsMouse ? Theme.withAlpha(Theme.primary, 0.86) : Theme.primary
                            scale: randMouse.pressed ? 0.96 : 1.0
                            Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            RowLayout {
                                id: randRow
                                anchors.centerIn: parent
                                spacing: 6
                                DIcon { name: "casino"; size: 16; color: Theme.primaryText }
                                StyledText {
                                    text: "Random"
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Theme.fontWeightBold
                                    color: Theme.primaryText
                                }
                            }
                            MouseArea {
                                id: randMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.applyRandom()
                            }
                        }

                        // Close button
                        Rectangle {
                            width: 34
                            height: 34
                            radius: 17
                            color: closeMouse.containsMouse ? Theme.surfaceHover : Theme.surfaceContainerHigh
                            DIcon {
                                anchors.centerIn: parent
                                name: "close"
                                size: 17
                                color: Theme.surfaceText
                            }
                            MouseArea {
                                id: closeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.close()
                            }
                        }
                    }

                    // ========== TAB 0: GALLERY ==========
                    ColumnLayout {
                        visible: root.activeTab === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        // Scrollable category strip with wheel support
                        Flickable {
                            id: catFlick
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            contentWidth: catRow.implicitWidth
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            flickableDirection: Flickable.HorizontalFlick

                            WheelHandler {
                                onWheel: event => {
                                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                                    catFlick.contentX = Math.max(0, Math.min(Math.max(0, catFlick.contentWidth - catFlick.width), catFlick.contentX - delta));
                                }
                            }

                            Row {
                                id: catRow
                                spacing: 6

                                PillChip {
                                    label: "All (" + root.totalCount + ")"
                                    active: root.selectedCategory === "all"
                                    tonal: true
                                    onClicked: {
                                        root.selectedCategory = "all";
                                        root.saveConfig();
                                        root.refreshList("all");
                                    }
                                }

                                Repeater {
                                    model: root.categories
                                    delegate: PillChip {
                                        required property var modelData
                                        label: modelData.name + " (" + modelData.count + ")"
                                        active: root.selectedCategory === modelData.name
                                        tonal: true
                                        onClicked: {
                                            root.selectedCategory = modelData.name;
                                            root.saveConfig();
                                            root.refreshList(modelData.name);
                                        }
                                    }
                                }
                            }
                        }

                        // Target Workspace strip when per-workspace mode is enabled
                        RowLayout {
                            visible: root.perWorkspace
                            Layout.fillWidth: true
                            spacing: 6

                            StyledText {
                                text: "Assign click to:"
                                font.pixelSize: Theme.fontSizeSmall - 1
                                font.weight: Theme.fontWeightMedium
                                color: Theme.surfaceVariantText
                            }

                            PillChip {
                                label: "Active (" + root.activeWsId + ")"
                                active: root.targetWorkspace === 0
                                tonal: true
                                onClicked: root.targetWorkspace = 0
                            }

                            Repeater {
                                model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
                                delegate: PillChip {
                                    required property int modelData
                                    label: String(modelData)
                                    active: root.targetWorkspace === modelData
                                    onClicked: root.targetWorkspace = modelData
                                }
                            }

                            Item { Layout.fillWidth: true }

                            StyledText {
                                visible: root.targetWorkspace > 0 && root.targetWorkspace !== root.activeWsId
                                text: "Pins to Workspace " + root.targetWorkspace + " without switching"
                                font.pixelSize: Theme.fontSizeSmall - 1
                                color: Theme.primary
                            }
                        }

                        // 4 x 3 Thumbnail grid
                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 4
                            rowSpacing: 12
                            columnSpacing: 12

                            Repeater {
                                model: root.pageItems
                                delegate: Rectangle {
                                    id: tile
                                    required property var modelData
                                    readonly property bool isCurrent: root.currentWallpaper === modelData.path
                                    readonly property var wsBadges: root.wsBadgesFor(modelData.path)

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: isCurrent ? 20 : (tileMouse.containsMouse ? 16 : 12)
                                    clip: true
                                    color: Theme.surfaceContainerHigh
                                    scale: tileMouse.pressed ? 0.97 : (tileMouse.containsMouse ? 1.02 : 1.0)
                                    border.width: isCurrent ? 3 : (tileMouse.containsMouse ? 2 : 1)
                                    border.color: isCurrent ? Theme.primary : (tileMouse.containsMouse ? Theme.withAlpha(Theme.primary, 0.7) : Theme.withAlpha(Theme.outlineVariant, 0.3))

                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                    Behavior on border.color { ColorAnimation { duration: 150 } }

                                    Image {
                                        anchors.fill: parent
                                        source: "file://" + tile.modelData.path
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize.width: 480
                                        sourceSize.height: 270
                                        cache: true
                                    }

                                    // Top-left Workspace badges
                                    Row {
                                        visible: tile.wsBadges.length > 0
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.margins: 8
                                        spacing: 4
                                        Repeater {
                                            model: tile.wsBadges
                                            delegate: Rectangle {
                                                required property string modelData
                                                height: 20
                                                width: wsTxt.contentWidth + 12
                                                radius: 10
                                                color: Theme.primary
                                                StyledText {
                                                    id: wsTxt
                                                    anchors.centerIn: parent
                                                    text: "Workspace " + modelData
                                                    font.pixelSize: 10
                                                    font.weight: Theme.fontWeightBold
                                                    color: Theme.primaryText
                                                }
                                            }
                                        }
                                    }

                                    // Top-right current check
                                    Rectangle {
                                        visible: tile.isCurrent
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 8
                                        width: 24
                                        height: 24
                                        radius: 12
                                        color: Theme.primary
                                        DIcon {
                                            anchors.centerIn: parent
                                            name: "check"
                                            size: 14
                                            color: Theme.primaryText
                                        }
                                    }

                                    // Bottom caption bar
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: 26
                                        color: Theme.withAlpha("#000000", 0.58)
                                        StyledText {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            verticalAlignment: Text.AlignVCenter
                                            text: tile.modelData.name
                                            elide: Text.ElideMiddle
                                            font.pixelSize: Theme.fontSizeSmall - 1
                                            font.weight: tile.isCurrent ? Theme.fontWeightBold : Font.Normal
                                            color: "#ffffff"
                                        }
                                    }

                                    MouseArea {
                                        id: tileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.applyWallpaper(tile.modelData.path)
                                    }
                                }
                            }
                        }

                        // Footer pagination
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            StyledText {
                                Layout.fillWidth: true
                                text: root.currentWallpaper ? root.currentWallpaper.replace(Quickshell.env("HOME"), "~") : ""
                                elide: Text.ElideMiddle
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }

                            StyledText {
                                text: "R random · P prev · Tab switch view"
                                font.pixelSize: Theme.fontSizeSmall - 1
                                color: Theme.withAlpha(Theme.surfaceVariantText, 0.7)
                            }

                            Rectangle {
                                width: 32
                                height: 28
                                radius: 14
                                opacity: root.page > 0 ? 1 : 0.4
                                color: prevPageMouse.containsMouse && root.page > 0 ? Theme.surfaceHover : Theme.surfaceContainerHigh
                                DIcon { anchors.centerIn: parent; name: "chevron_left"; size: 18; color: Theme.surfaceText }
                                MouseArea {
                                    id: prevPageMouse
                                    anchors.fill: parent
                                    enabled: root.page > 0
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.page--
                                }
                            }

                            StyledText {
                                text: (root.page + 1) + " / " + root.totalPages
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Theme.fontWeightMedium
                                color: Theme.surfaceText
                            }

                            Rectangle {
                                width: 32
                                height: 28
                                radius: 14
                                opacity: root.page < root.totalPages - 1 ? 1 : 0.4
                                color: nextPageMouse.containsMouse && root.page < root.totalPages - 1 ? Theme.surfaceHover : Theme.surfaceContainerHigh
                                DIcon { anchors.centerIn: parent; name: "chevron_right"; size: 18; color: Theme.surfaceText }
                                MouseArea {
                                    id: nextPageMouse
                                    anchors.fill: parent
                                    enabled: root.page < root.totalPages - 1
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.page++
                                }
                            }
                        }
                    }

                    // ========== TAB 1: WORKSPACES (Pin or assign group without switching) ==========
                    ColumnLayout {
                        visible: root.activeTab === 1
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        // Compact header bar
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 54
                            radius: 18
                            color: Theme.surfaceContainerHigh
                            border.width: 1
                            border.color: Theme.withAlpha(Theme.outlineVariant, 0.3)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 10

                                Rectangle {
                                    width: 30
                                    height: 30
                                    radius: 15
                                    color: Theme.withAlpha(Theme.primary, 0.14)
                                    DIcon { anchors.centerIn: parent; name: "workspaces"; size: 17; color: Theme.primary }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    StyledText {
                                        text: "Per-workspace wallpapers"
                                        font.pixelSize: Theme.fontSizeSmall + 1
                                        font.weight: Theme.fontWeightBold
                                        color: Theme.surfaceText
                                    }
                                    StyledText {
                                        text: "Pin a fixed image or assign a random category pool per workspace"
                                        font.pixelSize: Theme.fontSizeSmall - 1
                                        color: Theme.surfaceVariantText
                                    }
                                }

                                PillChip {
                                    iconName: "schedule"
                                    label: root.autoCycle === "off" ? "Cycle: off" : ("Cycle: " + root.autoCycle)
                                    tonal: true
                                    active: root.autoCycle !== "off"
                                    onClicked: root.activeTab = 2
                                }

                                M3Switch {
                                    checked: root.perWorkspace
                                    onToggled: {
                                        root.perWorkspace = !root.perWorkspace;
                                        root.saveConfig();
                                    }
                                }

                                Rectangle { width: 1; height: 22; color: Theme.withAlpha(Theme.outlineVariant, 0.4) }

                                PillChip {
                                    iconName: "delete_outline"
                                    label: "Clear all"
                                    onClicked: root.clearWsMap()
                                }
                            }
                        }

                        // 5 x 2 Workspaces grid
                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 5
                            rowSpacing: 12
                            columnSpacing: 12

                            Repeater {
                                model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
                                delegate: Rectangle {
                                    id: wsCard
                                    required property int modelData
                                    readonly property string assignedPath: root.wsMap[String(modelData)] || ""
                                    readonly property string assignedGroup: root.wsGroups[String(modelData)] || ""
                                    readonly property bool hasStatic: assignedPath !== ""
                                    readonly property bool hasGroup: !hasStatic && assignedGroup !== ""
                                    readonly property bool isConfigured: hasStatic || hasGroup
                                    readonly property bool isActiveWs: root.activeWsId === modelData
                                    readonly property bool isPickingGroup: root.groupPickerWs === modelData

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 18
                                    clip: true
                                    color: isPickingGroup ? Theme.primaryContainer : (hasGroup ? Theme.withAlpha(Theme.primaryContainer, 0.55) : Theme.surfaceContainerHigh)
                                    border.width: (isActiveWs || isPickingGroup) ? 2 : 1
                                    border.color: (isActiveWs || isPickingGroup) ? Theme.primary : Theme.withAlpha(Theme.outlineVariant, 0.32)

                                    Image {
                                        visible: wsCard.hasStatic
                                        anchors.fill: parent
                                        source: wsCard.hasStatic ? ("file://" + wsCard.assignedPath) : ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize.width: 360
                                        sourceSize.height: 220
                                        cache: true
                                    }

                                    // Category group state
                                    Column {
                                        visible: wsCard.hasGroup
                                        anchors.centerIn: parent
                                        spacing: 4
                                        DIcon {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            name: "shuffle"
                                            size: 22
                                            color: Theme.onPrimaryContainer
                                        }
                                        StyledText {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: wsCard.width - 20
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideMiddle
                                            text: wsCard.assignedGroup
                                            font.pixelSize: Theme.fontSizeSmall - 1
                                            font.weight: Theme.fontWeightBold
                                            color: Theme.onPrimaryContainer
                                        }
                                        StyledText {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: "Random pool"
                                            font.pixelSize: 10
                                            color: Theme.withAlpha(Theme.onPrimaryContainer, 0.8)
                                        }
                                    }

                                    // Empty state placeholder
                                    Column {
                                        visible: !wsCard.isConfigured
                                        anchors.centerIn: parent
                                        spacing: 4
                                        DIcon {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            name: "add_photo_alternate"
                                            size: 22
                                            color: Theme.withAlpha(Theme.surfaceVariantText, 0.5)
                                        }
                                        StyledText {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: "Default pool"
                                            font.pixelSize: Theme.fontSizeSmall - 1
                                            color: Theme.withAlpha(Theme.surfaceVariantText, 0.65)
                                        }
                                    }

                                    // Dark scrim for readability over thumbnail
                                    Rectangle {
                                        visible: wsCard.hasStatic
                                        anchors.fill: parent
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Theme.withAlpha("#000000", 0.52) }
                                            GradientStop { position: 0.42; color: Theme.withAlpha("#000000", 0.08) }
                                            GradientStop { position: 1.0; color: Theme.withAlpha("#000000", 0.72) }
                                        }
                                    }

                                    // Top title row
                                    RowLayout {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 8
                                        spacing: 4

                                        Rectangle {
                                            height: 22
                                            width: wsLblTxt.implicitWidth + 12
                                            radius: 11
                                            color: wsCard.isActiveWs ? Theme.primary : Theme.withAlpha("#000000", wsCard.hasStatic ? 0.58 : 0.22)
                                            StyledText {
                                                id: wsLblTxt
                                                anchors.centerIn: parent
                                                text: "Workspace " + wsCard.modelData
                                                font.pixelSize: Theme.fontSizeSmall - 1
                                                font.weight: Theme.fontWeightBold
                                                color: wsCard.isActiveWs ? Theme.primaryText : (wsCard.hasStatic ? "#ffffff" : (wsCard.hasGroup ? Theme.onPrimaryContainer : Theme.surfaceText))
                                            }
                                        }

                                        Item { Layout.fillWidth: true }

                                        Rectangle {
                                            visible: wsCard.isConfigured
                                            width: 22
                                            height: 22
                                            radius: 11
                                            color: rmWsMouse.containsMouse ? Theme.error : Theme.withAlpha("#000000", 0.52)
                                            DIcon {
                                                anchors.centerIn: parent
                                                name: "close"
                                                size: 13
                                                color: "#ffffff"
                                            }
                                            MouseArea {
                                                id: rmWsMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.unsetWorkspace(wsCard.modelData)
                                            }
                                        }
                                    }

                                    // Bottom quick action buttons
                                    RowLayout {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.margins: 7
                                        spacing: 5

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 26
                                            radius: 9
                                            color: pickMouse.containsMouse ? Theme.primary : Theme.withAlpha(Theme.surfaceContainer, 0.9)
                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 3
                                                DIcon {
                                                    name: "photo_library"
                                                    size: 12
                                                    color: pickMouse.containsMouse ? Theme.primaryText : Theme.surfaceText
                                                }
                                                StyledText {
                                                    text: "Pick"
                                                    font.pixelSize: 11
                                                    font.weight: Theme.fontWeightMedium
                                                    color: pickMouse.containsMouse ? Theme.primaryText : Theme.surfaceText
                                                }
                                            }
                                            MouseArea {
                                                id: pickMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (!root.perWorkspace) {
                                                        root.perWorkspace = true;
                                                        root.saveConfig();
                                                    }
                                                    root.targetWorkspace = wsCard.modelData;
                                                    root.activeTab = 0;
                                                }
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 26
                                            radius: 9
                                            color: grpBtnMouse.containsMouse || wsCard.isPickingGroup ? Theme.primary : Theme.withAlpha(Theme.surfaceContainer, 0.9)
                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 3
                                                DIcon {
                                                    name: "folder"
                                                    size: 12
                                                    color: (grpBtnMouse.containsMouse || wsCard.isPickingGroup) ? Theme.primaryText : Theme.surfaceText
                                                }
                                                StyledText {
                                                    text: "Group"
                                                    font.pixelSize: 11
                                                    font.weight: Theme.fontWeightMedium
                                                    color: (grpBtnMouse.containsMouse || wsCard.isPickingGroup) ? Theme.primaryText : Theme.surfaceText
                                                }
                                            }
                                            MouseArea {
                                                id: grpBtnMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.groupPickerWs = (root.groupPickerWs === wsCard.modelData ? 0 : wsCard.modelData)
                                            }
                                        }

                                        Rectangle {
                                            visible: root.currentWallpaper !== ""
                                            width: 26
                                            height: 26
                                            radius: 9
                                            color: pinCurMouse.containsMouse ? Theme.primary : Theme.withAlpha(Theme.surfaceContainer, 0.9)
                                            DIcon {
                                                anchors.centerIn: parent
                                                name: "push_pin"
                                                size: 13
                                                color: pinCurMouse.containsMouse ? Theme.primaryText : Theme.surfaceText
                                            }
                                            MouseArea {
                                                id: pinCurMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (!root.perWorkspace) {
                                                        root.perWorkspace = true;
                                                        root.saveConfig();
                                                    }
                                                    root.assignToWorkspace(wsCard.modelData, root.currentWallpaper);
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Inline category group picker bar (appears when clicking "Group" on any workspace)
                        Rectangle {
                            visible: root.groupPickerWs > 0
                            Layout.fillWidth: true
                            implicitHeight: 50
                            radius: 16
                            color: Theme.surfaceContainerHigh
                            border.width: 1
                            border.color: Theme.withAlpha(Theme.primary, 0.45)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 10
                                spacing: 8

                                StyledText {
                                    text: "Workspace " + root.groupPickerWs + " pool:"
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Theme.fontWeightBold
                                    color: Theme.primary
                                }

                                Flickable {
                                    id: grpFlick
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 32
                                    contentWidth: grpChipRow.implicitWidth
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    flickableDirection: Flickable.HorizontalFlick

                                    WheelHandler {
                                        onWheel: event => {
                                            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                                            grpFlick.contentX = Math.max(0, Math.min(Math.max(0, grpFlick.contentWidth - grpFlick.width), grpFlick.contentX - delta));
                                        }
                                    }

                                    Row {
                                        id: grpChipRow
                                        spacing: 6

                                        PillChip {
                                            label: "All (" + root.totalCount + ")"
                                            active: (root.wsGroups[String(root.groupPickerWs)] || "") === "all"
                                            tonal: true
                                            onClicked: root.assignGroupToWorkspace(root.groupPickerWs, "all")
                                        }

                                        Repeater {
                                            model: root.categories
                                            delegate: PillChip {
                                                required property var modelData
                                                label: modelData.name + " (" + modelData.count + ")"
                                                active: (root.wsGroups[String(root.groupPickerWs)] || "") === modelData.name
                                                tonal: true
                                                onClicked: root.assignGroupToWorkspace(root.groupPickerWs, modelData.name)
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 28
                                    height: 28
                                    radius: 14
                                    color: closeGrpMouse.containsMouse ? Theme.surfaceHover : Theme.surfaceContainer
                                    DIcon { anchors.centerIn: parent; name: "close"; size: 15; color: Theme.surfaceText }
                                    MouseArea {
                                        id: closeGrpMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.groupPickerWs = 0
                                    }
                                }
                            }
                        }
                    }

                    // ========== TAB 2: SETTINGS (Compact M3 Expressive) ==========
                    ColumnLayout {
                        id: settingsLayout
                        visible: root.activeTab === 2
                        Layout.fillWidth: true
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            // Card 1: Transitions & Rendering
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 1
                                implicitHeight: leftCardCol.implicitHeight + 32
                                radius: 22
                                color: Theme.surfaceContainerHigh
                                border.width: 1
                                border.color: Theme.withAlpha(Theme.outlineVariant, 0.3)

                                ColumnLayout {
                                    id: leftCardCol
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 13

                                    RowLayout {
                                        spacing: 10
                                        Rectangle {
                                            width: 28
                                            height: 28
                                            radius: 14
                                            color: Theme.withAlpha(Theme.primary, 0.14)
                                            DIcon { anchors.centerIn: parent; name: "animation"; size: 16; color: Theme.primary }
                                        }
                                        StyledText {
                                            text: "Transitions & Rendering"
                                            font.pixelSize: Theme.fontSizeMedium
                                            font.weight: Theme.fontWeightBold
                                            color: Theme.surfaceText
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        StyledText {
                                            text: "Effect type"
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Theme.fontWeightMedium
                                            color: Theme.surfaceVariantText
                                        }
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: root.effectsList
                                                delegate: PillChip {
                                                    required property string modelData
                                                    label: modelData
                                                    active: root.selectedEffect === modelData
                                                    onClicked: {
                                                        root.selectedEffect = modelData;
                                                        root.saveConfig();
                                                        root.showToast("Effect: " + modelData);
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        StyledText {
                                            text: "Duration"
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Theme.fontWeightMedium
                                            color: Theme.surfaceVariantText
                                        }
                                        SegmentedGroup {
                                            items: root.durationList
                                            currentValue: root.selectedDuration
                                            suffix: "s"
                                            compact: true
                                            onSelected: val => {
                                                root.selectedDuration = val;
                                                root.saveConfig();
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        StyledText {
                                            text: "Frame rate"
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Theme.fontWeightMedium
                                            color: Theme.surfaceVariantText
                                        }
                                        SegmentedGroup {
                                            items: root.fpsList
                                            currentValue: root.selectedFps
                                            suffix: " Hz"
                                            onSelected: val => {
                                                root.selectedFps = val;
                                                root.saveConfig();
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 1
                                        color: Theme.withAlpha(Theme.outlineVariant, 0.3)
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            StyledText {
                                                text: "Sync Matugen colors"
                                                font.pixelSize: Theme.fontSizeSmall + 1
                                                font.weight: Theme.fontWeightMedium
                                                color: Theme.surfaceText
                                            }
                                            StyledText {
                                                Layout.fillWidth: true
                                                text: "Updates Hyprland, GTK, KDE, and terminals"
                                                elide: Text.ElideRight
                                                font.pixelSize: Theme.fontSizeSmall - 1
                                                color: Theme.surfaceVariantText
                                            }
                                        }
                                        M3Switch {
                                            checked: root.syncMatugen
                                            onToggled: {
                                                root.syncMatugen = !root.syncMatugen;
                                                root.saveConfig();
                                            }
                                        }
                                    }
                                }
                            }

                            // Card 2: Automation (global — applies to all workspaces)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 1
                                implicitHeight: rightCardCol.implicitHeight + 32
                                radius: 22
                                color: Theme.surfaceContainerHigh
                                border.width: 1
                                border.color: Theme.withAlpha(Theme.outlineVariant, 0.3)

                                ColumnLayout {
                                    id: rightCardCol
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 13

                                    RowLayout {
                                        spacing: 10
                                        Rectangle {
                                            width: 28
                                            height: 28
                                            radius: 14
                                            color: Theme.withAlpha(Theme.primary, 0.14)
                                            DIcon { anchors.centerIn: parent; name: "schedule"; size: 16; color: Theme.primary }
                                        }
                                        StyledText {
                                            text: "Automation"
                                            font.pixelSize: Theme.fontSizeMedium
                                            font.weight: Theme.fontWeightBold
                                            color: Theme.surfaceText
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        StyledText {
                                            text: "Auto-cycle interval"
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Theme.fontWeightMedium
                                            color: Theme.surfaceVariantText
                                        }
                                        StyledText {
                                            Layout.fillWidth: true
                                            text: "Applies globally across all non-pinned pools"
                                            wrapMode: Text.WordWrap
                                            font.pixelSize: Theme.fontSizeSmall - 1
                                            color: Theme.withAlpha(Theme.surfaceVariantText, 0.8)
                                        }
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: root.cycleList
                                                delegate: PillChip {
                                                    required property string modelData
                                                    label: modelData
                                                    active: root.autoCycle === modelData
                                                    onClicked: {
                                                        root.autoCycle = modelData;
                                                        root.saveConfig();
                                                        root.showToast("Auto-cycle: " + modelData);
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        StyledText {
                                            text: "Default random pool"
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Theme.fontWeightMedium
                                            color: Theme.surfaceVariantText
                                        }
                                        SegmentedGroup {
                                            items: ["all", "category"]
                                            currentValue: root.randomScope
                                            onSelected: val => {
                                                root.randomScope = val;
                                                root.saveConfig();
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 1
                                        color: Theme.withAlpha(Theme.outlineVariant, 0.3)
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            StyledText {
                                                text: "Pause on battery"
                                                font.pixelSize: Theme.fontSizeSmall + 1
                                                font.weight: Theme.fontWeightMedium
                                                color: Theme.surfaceText
                                            }
                                            StyledText {
                                                Layout.fillWidth: true
                                                text: "Skip automatic transitions when unplugged"
                                                elide: Text.ElideRight
                                                font.pixelSize: Theme.fontSizeSmall - 1
                                                color: Theme.surfaceVariantText
                                            }
                                        }
                                        M3Switch {
                                            checked: root.pauseOnBattery
                                            onToggled: {
                                                root.pauseOnBattery = !root.pauseOnBattery;
                                                root.saveConfig();
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            StyledText {
                                                text: "Pause while gaming"
                                                font.pixelSize: Theme.fontSizeSmall + 1
                                                font.weight: Theme.fontWeightMedium
                                                color: Theme.surfaceText
                                            }
                                            StyledText {
                                                Layout.fillWidth: true
                                                text: "Skip auto-cycle during fullscreen or GameMode"
                                                elide: Text.ElideRight
                                                font.pixelSize: Theme.fontSizeSmall - 1
                                                color: Theme.surfaceVariantText
                                            }
                                        }
                                        M3Switch {
                                            checked: root.pauseOnFullscreen
                                            onToggled: {
                                                root.pauseOnFullscreen = !root.pauseOnFullscreen;
                                                root.saveConfig();
                                            }
                                        }
                                    }

                                    Item { Layout.fillHeight: true }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 1
                                        color: Theme.withAlpha(Theme.outlineVariant, 0.3)
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        StyledText {
                                            text: "Library"
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Theme.fontWeightMedium
                                            color: Theme.surfaceVariantText
                                        }
                                        Item { Layout.fillWidth: true }
                                        PillChip {
                                            iconName: "folder_open"
                                            label: "Open folder"
                                            onClicked: root.openWallpapersFolder()
                                        }
                                        PillChip {
                                            iconName: "history"
                                            label: "Clear history"
                                            onClicked: root.clearHistory()
                                        }
                                    }
                                }
                            }
                        }

                        // Compact full-width Shortcuts strip
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 48
                            radius: 18
                            color: Theme.surfaceContainerHigh
                            border.width: 1
                            border.color: Theme.withAlpha(Theme.outlineVariant, 0.3)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 14

                                RowLayout {
                                    spacing: 8
                                    DIcon { name: "keyboard"; size: 17; color: Theme.primary }
                                    StyledText {
                                        text: "Shortcuts"
                                        font.pixelSize: Theme.fontSizeSmall + 1
                                        font.weight: Theme.fontWeightBold
                                        color: Theme.surfaceText
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                RowLayout {
                                    spacing: 6
                                    KeyBadge { label: "Super + B" }
                                    StyledText { text: "Picker"; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText }
                                }

                                Rectangle { width: 1; height: 18; color: Theme.withAlpha(Theme.outlineVariant, 0.45) }

                                RowLayout {
                                    spacing: 6
                                    KeyBadge { label: "Super + Shift + B" }
                                    StyledText { text: "Random"; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText }
                                }

                                Rectangle { width: 1; height: 18; color: Theme.withAlpha(Theme.outlineVariant, 0.45) }

                                RowLayout {
                                    spacing: 6
                                    KeyBadge { label: "Super + Ctrl + B" }
                                    StyledText { text: "Previous"; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
