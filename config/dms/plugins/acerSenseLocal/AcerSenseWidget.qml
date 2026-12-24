import QtQuick
import Quickshell.Io
import qs.Common
import qs.Services
import qs.Widgets
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    layerNamespacePlugin: "acer-sense"

    property var telemetry: ({})
    property var gpuData: ({})
    property bool popoutVisible: false
    property string ctlError: ""
    property string gpuSwitchingTo: ""
    property string gpuPendingRebootMode: ""
    property bool gpuRebootRequired: false

    property string platformProfile: ""
    property string fanHwmonPath: ""
    readonly property string effectiveProfile: root.platformProfile || root.telemetry.profile || "balanced"

    readonly property string pillContent: pluginData.pillContent || "cpuTemp"
    readonly property int pollInterval: (pluginData.pollInterval || 4) * 1000
    readonly property bool hasNs: root.telemetry.hasNs !== false
    readonly property bool hasHelper: root.telemetry.hasHelper === true

    readonly property string pluginPath: PluginService.getPluginPath(root.pluginId) || (PluginService.pluginDirectory + "/acerSenseLocal")
    readonly property string readerPath: root.pluginPath + "/acer-read"

    readonly property int pillFontSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)

    readonly property var profileFallback: ["quiet", "balanced", "balanced-performance"]
    readonly property var unsupportedProfiles: ["low-power", "performance", "turbo"]
    readonly property var profileValues: root.parseProfileChoices(root.telemetry.profileChoices)
    readonly property var profileLabels: root.profileValues.map(p => root.profileLabel(p))

    FileView {
        id: profileFileView
        path: "/sys/firmware/acpi/platform_profile"
        onLoaded: {
            const p = profileFileView.text().trim();
            if (p)
                root.platformProfile = p;
        }
    }

    FileView {
        id: fanFileView
        path: root.fanHwmonPath
    }

    Timer {
        id: fanReloadTimer
        interval: root.pollInterval
        running: !root.popoutVisible && root.pillContent === "fanRpm" && root.fanHwmonPath !== ""
        repeat: true
        onTriggered: fanFileView.reload()
    }

    // Fan Control State
    property string activeFanMode: "auto"
    property bool customExplicitlyPicked: false
    property bool fanLinked: true
    property int customCpuFan: 50
    property int customGpuFan: 50
    property bool fanCustomInitialized: false
    property bool advancedExpanded: false
    property bool syncPowerProfile: pluginData.syncPowerProfile !== false
    property bool _suppressPpdSync: false

    Timer {
        id: syncGuardTimer
        interval: 400
        repeat: false
        onTriggered: root._suppressPpdSync = false
    }

    Connections {
        target: typeof PowerProfileWatcher !== "undefined" ? PowerProfileWatcher : null
        function onProfileChanged(profile) {
            if (!root.syncPowerProfile || root._suppressPpdSync || !root.hasHelper)
                return;
            const slug = PowerProfileWatcher.profileSlug(profile);
            const thermal = root.thermalForPpd(slug);
            if (!thermal || thermal === root.effectiveProfile)
                return;
            root.platformProfile = thermal;
            if (thermal === "quiet") {
                root.customExplicitlyPicked = false;
                root.activeFanMode = "auto";
            }
            root.runCtl(["profile", thermal], "Synced: " + root.profileLabel(thermal), false);
        }
    }

    onPopoutVisibleChanged: {
        if (!popoutVisible) {
            root.fanCustomInitialized = false;
            root.advancedExpanded = false;
        } else {
            profileFileView.reload();
            root.refreshSysfs();
            root.refreshGpu();
        }
    }

    property bool cpuSubscribed: false
    function updateCpuSubscription() {
        if (typeof DgopService === "undefined" || !DgopService.addRef)
            return;
        const needed = (root.pillContent === "cpuTemp");
        if (needed && !root.cpuSubscribed) {
            DgopService.addRef(["cpu"]);
            root.cpuSubscribed = true;
        } else if (!needed && root.cpuSubscribed) {
            DgopService.removeRef(["cpu"]);
            root.cpuSubscribed = false;
        }
    }
    onPillContentChanged: updateCpuSubscription()

    Component.onCompleted: {
        updateCpuSubscription();
        root.refreshSysfs();
    }

    Component.onDestruction: {
        if (root.cpuSubscribed && typeof DgopService !== "undefined" && DgopService.removeRef) {
            DgopService.removeRef(["cpu"]);
            root.cpuSubscribed = false;
        }
    }

    // RGB Controls State
    property int rgbMode: 0
    property int rgbSpeed: 1
    property int rgbBrightness: 100
    property int rgbDirection: 2
    property string rgbColorHex: "00aec7"
    property int rgbSubTab: 0 // 0=Effects, 1=Per-Zone

    property string zone1Color: "00aec7"
    property string zone2Color: "00aec7"
    property string zone3Color: "00aec7"
    property string zone4Color: "00aec7"
    property int zoneBrightness: 100
    property int activeZoneIndex: 0 // 0=All, 1=Z1, 2=Z2, 3=Z3, 4=Z4

    readonly property var rgbModes: [
        "Static", "Breathing", "Neon", "Wave",
        "Shifting", "Zoom", "Meteor", "Twinkling"
    ]

    readonly property var presetColors: [
        { name: "Cyan", hex: "00aec7" },
        { name: "Red", hex: "ff3333" },
        { name: "Orange", hex: "ff8800" },
        { name: "Yellow", hex: "ffdd00" },
        { name: "Green", hex: "33ff57" },
        { name: "Blue", hex: "3388ff" },
        { name: "Purple", hex: "aa33ff" },
        { name: "Magenta", hex: "ff00aa" },
        { name: "White", hex: "ffffff" }
    ]

    property var pendingCtlArgs: null
    property string pendingCtlDesc: ""
    property bool pendingCtlSilent: false

    property bool rgbSyncing: false

    onRgbModeChanged: root.scheduleRgbEffectApply()
    onRgbSpeedChanged: root.scheduleRgbEffectApply()
    onRgbBrightnessChanged: root.scheduleRgbEffectApply()
    onRgbDirectionChanged: root.scheduleRgbEffectApply()
    onRgbColorHexChanged: root.scheduleRgbEffectApply()

    onZone1ColorChanged: root.scheduleRgbZonesApply()
    onZone2ColorChanged: root.scheduleRgbZonesApply()
    onZone3ColorChanged: root.scheduleRgbZonesApply()
    onZone4ColorChanged: root.scheduleRgbZonesApply()
    onZoneBrightnessChanged: root.scheduleRgbZonesApply()

    function scheduleRgbEffectApply() {
        if (root.rgbSyncing) return;
        if (root.rgbSubTab === 0) {
            rgbDebounceTimer.restart();
        }
    }

    function scheduleRgbZonesApply() {
        if (root.rgbSyncing) return;
        if (root.rgbSubTab === 1) {
            zoneDebounceTimer.restart();
        }
    }

    Timer {
        id: rgbDebounceTimer
        interval: 180
        repeat: false
        onTriggered: root.applyRgbEffect(true)
    }

    Timer {
        id: zoneDebounceTimer
        interval: 180
        repeat: false
        onTriggered: root.applyRgbZones(true)
    }

    Timer {
        id: ctlCooldownTimer
        interval: 60
        repeat: false
        onTriggered: {
            if (root.pendingCtlArgs) {
                const nextArgs = root.pendingCtlArgs;
                const nextDesc = root.pendingCtlDesc;
                const nextSilent = root.pendingCtlSilent;
                root.pendingCtlArgs = null;
                root.pendingCtlDesc = "";
                root.pendingCtlSilent = false;
                root.runCtl(nextArgs, nextDesc, nextSilent);
            }
        }
    }

    popoutWidth: Math.min(Theme.dialogMaxWidth, 480)

    component SegSelector: DButtonGroup {
        id: seg
        property var labels: []
        property int current: -1
        signal picked(int index)

        model: seg.labels
        currentIndex: seg.current
        checkEnabled: false
        fillWidth: true
        size: seg.labels.length >= 5 ? "small" : "medium"
        onSelectionChanged: (index, selected) => {
            if (selected)
                seg.picked(index);
        }
    }

    function parseProfileChoices(raw) {
        const s = (raw || "").trim();
        if (!s)
            return root.profileFallback;
        const list = s.split(/\s+/).filter(x => x.length > 0 && root.unsupportedProfiles.indexOf(x) === -1);
        return list.length > 0 ? list : root.profileFallback;
    }

    function profileLabel(p) {
        switch (p) {
        case "low-power":
            return "Eco";
        case "cool":
            return "Cool";
        case "quiet":
            return "Quiet";
        case "balanced":
            return "Balanced";
        case "balanced-performance":
            return "Performance";
        case "performance":
        case "turbo":
            return "Turbo";
        }
        return p;
    }

    function profileIcon(p) {
        switch (p) {
        case "low-power":
            return "energy_savings_leaf";
        case "cool":
            return "ac_unit";
        case "quiet":
            return "bedtime";
        case "balanced":
            return "balance";
        case "balanced-performance":
            return "bolt";
        case "performance":
        case "turbo":
            return "rocket_launch";
        }
        return "tune";
    }

    function shortCpuName() {
        const raw = root.telemetry.cpuName || "";
        return raw ? ("CPU • " + raw) : "CPU";
    }

    function shortGpuName() {
        const raw = root.gpuData.dgpuName || "";
        if (!raw)
            return "GPU";
        const m = raw.match(/\[([^\]]+)\]/);
        if (m && m[1])
            return "GPU • " + m[1].replace("GeForce ", "").replace("Laptop GPU", "").trim();
        return "GPU • NVIDIA";
    }

    function fanPercent(rpm) {
        if (rpm == null || rpm <= 0)
            return 0;
        return Math.min(100, Math.max(0, Math.round((rpm / 8000.0) * 100)));
    }

    function setCpuFanStep(delta) {
        const next = Math.max(20, Math.min(100, Math.round((root.customCpuFan + delta) / 5) * 5));
        root.customCpuFan = next;
        if (root.fanLinked)
            root.customGpuFan = next;
    }

    function setGpuFanStep(delta) {
        if (!root.fanLinked)
            root.customGpuFan = Math.max(20, Math.min(100, Math.round((root.customGpuFan + delta) / 5) * 5));
    }

    function setBothFans(val) {
        const snapped = Math.max(20, Math.min(100, Math.round(val / 5) * 5));
        root.customCpuFan = snapped;
        root.customGpuFan = snapped;
    }

    function pillSecondary() {
        if (root.pillContent === "cpuTemp") {
            if (typeof DgopService !== "undefined" && DgopService.cpuTemperature > 0)
                return Math.round(DgopService.cpuTemperature) + "°";
            if (root.telemetry.cpuTemp != null)
                return root.telemetry.cpuTemp + "°";
            return "";
        }
        if (root.pillContent === "fanRpm") {
            const raw = fanFileView.text().trim();
            if (raw) {
                const rpm = parseInt(raw);
                if (!isNaN(rpm)) return rpm + " rpm";
            }
            if (root.telemetry.fanCpu != null)
                return root.telemetry.fanCpu + " rpm";
            return "";
        }
        return "";
    }

    function runCtl(args, desc, silent) {
        if (ctlProcess.running) {
            root.pendingCtlArgs = args;
            root.pendingCtlDesc = desc || "";
            root.pendingCtlSilent = !!silent;
            return;
        }
        root.ctlError = "";
        ctlProcess.actionDesc = desc || "";
        ctlProcess.isSilent = !!silent;
        ctlProcess.command = ["sudo", "-n", "/usr/local/bin/acer-ctl"].concat(args);
        ctlProcess.running = true;
    }

    function runPkexecInstall() {
        if (pkexecInstallProcess.running)
            return;
        pkexecInstallProcess.command = ["pkexec", "sh", root.pluginPath + "/helper/install.sh"];
        pkexecInstallProcess.running = true;
    }

    function copyInstallCommand() {
        const cmd = "sudo sh \"" + root.pluginPath + "/helper/install.sh\"";
        clipboardProcess.command = ["dms", "cl", "copy", cmd];
        clipboardProcess.running = true;
        ToastService.showInfo("Install command copied to clipboard!");
    }

    function copyEnvyInstallCommand() {
        const cmd = root.gpuData.envyInstallCmd || "sudo pip install envycontrol";
        clipboardProcess.command = ["dms", "cl", "copy", cmd];
        clipboardProcess.running = true;
        ToastService.showInfo("Install command copied to clipboard!");
    }

    function ppdForProfile(p) {
        // Sync amd_pstate CPU EPP via power-profiles-daemon (PlatformDriver is
        // placeholder on Nitro AN515-46, so it does not overwrite platform_profile).
        switch (p) {
        case "low-power":
        case "quiet":
            return "power-saver";
        case "balanced":
            return "balanced";
        case "balanced-performance":
        case "performance":
            return "performance";
        }
        return "";
    }

    function thermalForPpd(slug) {
        switch (slug) {
        case "power-saver":
            return "quiet";
        case "balanced":
            return "balanced";
        case "performance":
            return "balanced-performance";
        }
        return "";
    }

    function toggleSyncPowerProfile() {
        const next = !root.syncPowerProfile;
        root.syncPowerProfile = next;
        if (typeof PluginService !== "undefined" && PluginService.savePluginData)
            PluginService.savePluginData(root.pluginId, "syncPowerProfile", next);
        if (next && typeof PowerProfileWatcher !== "undefined" && PowerProfileWatcher.available && root.hasHelper) {
            const slug = PowerProfileWatcher.profileSlug(PowerProfileWatcher.currentProfile);
            const thermal = root.thermalForPpd(slug);
            if (thermal && thermal !== root.effectiveProfile) {
                root.platformProfile = thermal;
                if (thermal === "quiet") {
                    root.customExplicitlyPicked = false;
                    root.activeFanMode = "auto";
                }
                root.runCtl(["profile", thermal], "Synced: " + root.profileLabel(thermal), false);
            }
        }
    }

    function setProfile(p) {
        root.platformProfile = p;
        if (p === "quiet") {
            root.customExplicitlyPicked = false;
            root.activeFanMode = "auto";
        }
        runCtl(["profile", p], "Profile: " + p);
        if (root.syncPowerProfile) {
            const ppd = root.ppdForProfile(p);
            if (ppd && typeof PowerProfileWatcher !== "undefined" && PowerProfileWatcher.available) {
                const parsed = PowerProfileWatcher.parseProfileSlug ? PowerProfileWatcher.parseProfileSlug(ppd) : -1;
                if (parsed !== -1) {
                    root._suppressPpdSync = true;
                    syncGuardTimer.restart();
                    PowerProfileWatcher.applyProfile(parsed);
                }
            }
        }
    }

    function setFan(preset) {
        root.customExplicitlyPicked = false;
        runCtl(["fan", preset], "Fan: " + preset);
    }

    function setFanDual(cpu, gpu) {
        const c = Math.max(20, Math.min(100, Math.round(cpu / 5) * 5));
        const g = Math.max(20, Math.min(100, Math.round(gpu / 5) * 5));
        runCtl(["fan", c + "," + g], "Fan: CPU " + c + "%, GPU " + g + "%");
    }

    function setBatteryLimit(on) {
        runCtl(["battery-limit", on ? "on" : "off"], "Battery limit: " + (on ? "80%" : "off"));
    }

    function setBatteryCalibration(start) {
        runCtl(["battery-calibration", start ? "start" : "stop"], "Battery calibration: " + (start ? "Started" : "Stopped"));
    }

    function setUsbCharging(v) {
        runCtl(["usb-charging", v], "USB charging: " + v);
    }

    function setBacklightTimeout(on) {
        runCtl(["backlight-timeout", on ? "on" : "off"], "Backlight timeout: " + (on ? "30s" : "Off"));
    }

    function setBootSound(on) {
        runCtl(["boot-sound", on ? "on" : "off"], "Boot sound: " + (on ? "On" : "Off"));
    }

    function setLcdOverride(on) {
        runCtl(["lcd-override", on ? "on" : "off"], "LCD Overdrive: " + (on ? "On" : "Off"));
    }

    function applyRgbEffect(silent) {
        const isSilent = (silent !== undefined) ? silent : true;
        const rgb = root.hexToRgb(root.rgbColorHex);
        const hex = (root.rgbColorHex || "00aec7").replace("#", "").toLowerCase();
        if (root.rgbMode === 0) {
            // Mode 0 (Static): sync state variables, acer-ctl handles both four_zone_mode and per_zone_mode safely
            root.zone1Color = hex;
            root.zone2Color = hex;
            root.zone3Color = hex;
            root.zone4Color = hex;
            root.zoneBrightness = root.rgbBrightness;
            const effectArgs = ["rgb-effect", "0", "0", String(root.rgbBrightness), "0", String(rgb.r), String(rgb.g), String(rgb.b)];
            runCtl(effectArgs, "Keyboard Static Color: #" + hex.toUpperCase(), isSilent);
            return;
        }
        const speed = Math.max(1, Math.min(9, root.rgbSpeed));
        const direction = (root.rgbMode === 3 || root.rgbMode === 4) ? root.rgbDirection : 0;
        const args = ["rgb-effect", String(root.rgbMode), String(speed), String(root.rgbBrightness), String(direction), String(rgb.r), String(rgb.g), String(rgb.b)];
        runCtl(args, "Keyboard RGB Effect: " + root.rgbModes[root.rgbMode], isSilent);
    }

    function applyRgbZones(silent) {
        const isSilent = (silent !== undefined) ? silent : true;
        const args = ["rgb-zones", root.zone1Color, root.zone2Color, root.zone3Color, root.zone4Color, String(root.zoneBrightness)];
        runCtl(args, "Keyboard 4-Zone RGB applied", isSilent);
    }

    function setZoneColor(hex) {
        const clean = hex.replace("#", "").toLowerCase();
        if (root.activeZoneIndex === 0 || root.activeZoneIndex === 1) root.zone1Color = clean;
        if (root.activeZoneIndex === 0 || root.activeZoneIndex === 2) root.zone2Color = clean;
        if (root.activeZoneIndex === 0 || root.activeZoneIndex === 3) root.zone3Color = clean;
        if (root.activeZoneIndex === 0 || root.activeZoneIndex === 4) root.zone4Color = clean;
    }

    function currentActiveZoneHex() {
        switch (root.activeZoneIndex) {
        case 1: return root.zone1Color;
        case 2: return root.zone2Color;
        case 3: return root.zone3Color;
        case 4: return root.zone4Color;
        default: return root.zone1Color;
        }
    }

    function zoneTextColor(hex) {
        const c = Qt.color(hex ? ("#" + hex.replace("#", "")) : "#000000");
        return Theme.isLightColor(c) ? Theme.contrastDark : Theme.contrastLight;
    }

    function zoneTextBg(hex) {
        const c = Qt.color(hex ? ("#" + hex.replace("#", "")) : "#000000");
        return Theme.isLightColor(c)
            ? Theme.withAlpha(Theme.contrastDark, 0.18)
            : Theme.withAlpha(Theme.contrastLight, 0.22);
    }

    function hexToRgb(hex) {
        const clean = hex.replace("#", "");
        return {
            r: parseInt(clean.substring(0, 2), 16) || 0,
            g: parseInt(clean.substring(2, 4), 16) || 0,
            b: parseInt(clean.substring(4, 6), 16) || 0
        };
    }

    function setGpu(mode) {
        root.gpuSwitchingTo = mode;
        root.gpuPendingRebootMode = mode;
        runCtl(["gpu", mode], "GPU: " + mode + " — reboot to apply");
    }

    function forceSleepDgpu() {
        runCtl(["gpu-sleep"], "dGPU sleep");
    }

    function refreshSysfs() {
        if (!sysfsProcess.running)
            sysfsProcess.running = true;
    }
    function refreshGpu() {
        if (!gpuProcess.running)
            gpuProcess.running = true;
    }

    Process {
        id: sysfsProcess
        command: ["sh", root.readerPath, "sysfs"]
        running: false
        stdout: SplitParser {
            onRead: line => {
                const t = line.trim();
                if (!t)
                    return;
                try {
                    const data = JSON.parse(t);
                    root.telemetry = data;
                    if (data.fanHwmonPath && root.fanHwmonPath !== data.fanHwmonPath)
                        root.fanHwmonPath = data.fanHwmonPath;

                    // Sync initial RGB state from hardware if available
                    root.rgbSyncing = true;
                    if (data.fourZoneMode && root.rgbMode === 0) {
                        const parts = data.fourZoneMode.split(",");
                        if (parts.length >= 7) {
                            root.rgbMode = parseInt(parts[0]) || 0;
                            root.rgbSpeed = parseInt(parts[1]) || 0;
                            root.rgbBrightness = parseInt(parts[2]) || 100;
                            root.rgbDirection = parseInt(parts[3]) || 2;
                        }
                    }
                    if (data.perZoneMode && root.zone1Color === "00aec7") {
                        const zparts = data.perZoneMode.split(",");
                        if (zparts.length >= 5) {
                            root.zone1Color = zparts[0];
                            root.zone2Color = zparts[1];
                            root.zone3Color = zparts[2];
                            root.zone4Color = zparts[3];
                            root.zoneBrightness = parseInt(zparts[4]) || 100;
                        }
                    }
                    root.rgbSyncing = false;

                    // Sync fan state from telemetry
                    if (data.fanSpeed) {
                        if (data.fanSpeed === "0,0") {
                            if (!root.customExplicitlyPicked && !root.popoutVisible)
                                root.activeFanMode = "auto";
                        } else if (data.fanSpeed === "100,100") {
                            if (!root.customExplicitlyPicked && !root.popoutVisible)
                                root.activeFanMode = "max";
                        } else {
                            if (!root.customExplicitlyPicked && !root.popoutVisible)
                                root.activeFanMode = "custom";
                            const fparts = data.fanSpeed.split(",");
                            if (fparts.length >= 2) {
                                const c = parseInt(fparts[0]) || 0;
                                const g = parseInt(fparts[1]) || 0;
                                // Only update custom fan values from hardware if popout is closed or uninitialized
                                if (!root.popoutVisible || !root.fanCustomInitialized) {
                                    if (c >= 20) root.customCpuFan = Math.round(c / 5) * 5;
                                    if (g >= 20) root.customGpuFan = Math.round(g / 5) * 5;
                                    root.fanCustomInitialized = true;
                                }
                            }
                        }
                    }
                } catch (e) {
                    console.warn("acerSense sysfs parse:", e);
                }
            }
        }
    }

    Timer {
        id: sysfsTimer
        interval: root.pollInterval
        running: root.popoutVisible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshSysfs()
    }

    Process {
        id: gpuProcess
        command: ["sh", root.readerPath, "gpu"]
        running: false
        stdout: SplitParser {
            onRead: line => {
                const t = line.trim();
                if (!t)
                    return;
                try {
                    root.gpuData = JSON.parse(t);
                } catch (e) {
                    console.warn("acerSense gpu parse:", e);
                }
            }
        }
    }

    Timer {
        id: gpuTimer
        interval: 5000
        running: root.popoutVisible
        repeat: true
        triggeredOnStart: false
        onTriggered: root.refreshGpu()
    }

    Process {
        id: ctlProcess
        property string actionDesc: ""
        property bool isSilent: false
        running: false
        stderr: SplitParser {
            onRead: line => {
                if (line.trim())
                    root.ctlError = line.trim();
            }
        }
        onExited: (code, status) => {
            if (code === 0) {
                if (root.gpuSwitchingTo !== "") {
                    root.gpuRebootRequired = true;
                }
                if (!ctlProcess.isSilent && ctlProcess.actionDesc)
                    ToastService.showInfo(ctlProcess.actionDesc);
                root.refreshSysfs();
                if (root.popoutVisible)
                    root.refreshGpu();
            } else {
                root.gpuPendingRebootMode = "";
                ToastService.showError("Failed: " + ctlProcess.actionDesc, root.ctlError || ("exit " + code));
            }
            root.gpuSwitchingTo = "";

            if (root.pendingCtlArgs) {
                ctlCooldownTimer.restart();
            }
        }
    }

    Process {
        id: pkexecInstallProcess
        running: false
        onExited: (code, status) => {
            if (code === 0) {
                ToastService.showInfo("Helper installed successfully! Controls unlocked.");
                sysfsProcess.running = false;
                root.refreshSysfs();
            } else {
                ToastService.showError("Installation failed or cancelled (code: " + code + ")");
            }
        }
    }

    Process {
        id: clipboardProcess
        running: false
    }

    Process {
        id: screenPickerProcess
        command: ["dms", "color", "pick", "--hex", "-l", "--raw", "--allow-multiple"]
        running: false
        property int targetZone: -1
        stdout: SplitParser {
            onRead: line => {
                const t = line.trim();
                if (!t)
                    return;
                const clean = t.replace(/[^0-9a-fA-F]/g, "").slice(0, 6).toLowerCase();
                if (clean.length === 6) {
                    if (screenPickerProcess.targetZone === -1) {
                        root.rgbColorHex = clean;
                    } else {
                        root.setZoneColor(clean);
                    }
                    ToastService.showInfo("Eyedropper: #" + clean.toUpperCase());
                }
            }
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DIcon {
                name: root.profileIcon(root.effectiveProfile)
                color: Theme.primary
                size: root.iconSize
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                text: root.pillSecondary()
                visible: text !== ""
                color: Theme.surfaceText
                font.pixelSize: root.pillFontSize
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXXS

            DIcon {
                name: root.profileIcon(root.effectiveProfile)
                color: Theme.primary
                size: root.iconSize
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                text: root.pillSecondary()
                visible: text !== ""
                color: Theme.surfaceText
                font.pixelSize: root.pillFontSize
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    popoutContent: Component {
        Item {
            id: panel

            property var parentPopout: null
            property var closePopout: null
            property string pendingGpu: ""
            property bool confirmingCalibration: false

            implicitHeight: panelCol.implicitHeight
            width: parent ? parent.width : root.popoutWidth

            onParentPopoutChanged: {
                if (parentPopout)
                    root.popoutVisible = Qt.binding(() => parentPopout.shouldBeVisible);
            }

            Column {
                id: panelCol
                width: panel.width
                spacing: Theme.spacingL

                // M3 Header
                Item {
                    width: parent.width
                    height: Math.max(titleRow.implicitHeight, headerChips.implicitHeight)

                    Row {
                        id: titleRow
                        spacing: Theme.spacingS
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        DIcon {
                            name: "tune"
                            size: Theme.iconSize
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        StyledText {
                            text: "Acer Sense"
                            font.pixelSize: Theme.fontSizeLarge
                            font.weight: Font.DemiBold
                            color: Theme.surfaceText
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    Row {
                        id: headerChips
                        spacing: Theme.spacingS
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        // Advanced toggle chip (same format as AC Power chip)
                        Rectangle {
                            id: advChip
                            height: 26
                            radius: 13
                            readonly property bool expanded: root.advancedExpanded || root.gpuSwitchingTo !== "" || root.gpuRebootRequired
                            color: expanded
                                ? Theme.primaryContainer
                                : (advMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
                            implicitWidth: advBadge.implicitWidth + Theme.spacingM
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                id: advBadge
                                spacing: Theme.spacingXS
                                anchors.centerIn: parent

                                DIcon {
                                    name: advChip.expanded ? "expand_less" : "expand_more"
                                    size: Theme.iconSizeSmall - 2
                                    color: advChip.expanded ? Theme.onPrimaryContainer : Theme.surfaceVariantText
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                StyledText {
                                    text: advChip.expanded ? "Hide advanced" : "Show advanced"
                                    color: advChip.expanded ? Theme.onPrimaryContainer : Theme.surfaceText
                                    font.pixelSize: Theme.fontSizeSmall - 1
                                    font.weight: Font.Medium
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: advMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.advancedExpanded = !root.advancedExpanded
                            }
                        }

                        // Sync toggle chip (between Show advanced and AC Power)
                        Rectangle {
                            id: syncChip
                            height: 26
                            radius: 13
                            color: root.syncPowerProfile
                                ? Theme.primaryContainer
                                : (syncMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
                            implicitWidth: syncBadge.implicitWidth + Theme.spacingM
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                id: syncBadge
                                spacing: Theme.spacingXS
                                anchors.centerIn: parent

                                DIcon {
                                    name: root.syncPowerProfile ? "sync" : "sync_disabled"
                                    size: Theme.iconSizeSmall - 2
                                    color: root.syncPowerProfile ? Theme.onPrimaryContainer : Theme.surfaceVariantText
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                StyledText {
                                    text: root.syncPowerProfile ? "Synced" : "Sync off"
                                    color: root.syncPowerProfile ? Theme.onPrimaryContainer : Theme.surfaceText
                                    font.pixelSize: Theme.fontSizeSmall - 1
                                    font.weight: Font.Medium
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: syncMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleSyncPowerProfile()
                            }
                        }

                        // Tonal AC / Battery Chip
                        Rectangle {
                            id: powerChip
                            height: 26
                            radius: 13
                            color: Theme.surfaceContainerHigh
                            implicitWidth: powerBadge.implicitWidth + Theme.spacingM

                            Row {
                                id: powerBadge
                                spacing: Theme.spacingXS
                                anchors.centerIn: parent

                                DIcon {
                                    name: BatteryService.isPluggedIn ? "power" : (BatteryService.isCharging ? "battery_charging_full" : "battery_std")
                                    size: Theme.iconSizeSmall - 2
                                    color: BatteryService.isPluggedIn ? Theme.primary : Theme.secondary
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                StyledText {
                                    text: BatteryService.isPluggedIn ? "AC Power" : (Math.round(BatteryService.batteryLevel) + "%")
                                    color: Theme.surfaceText
                                    font.pixelSize: Theme.fontSizeSmall - 1
                                    font.weight: Font.Medium
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }
                }

                // M3 Tonal Telemetry Cards (CPU & GPU)
                Row {
                    width: parent.width
                    spacing: Theme.spacingM

                    // CPU Tonal Card
                    Rectangle {
                        width: (parent.width - Theme.spacingM) / 2
                        radius: Theme.cornerRadiusLarge !== undefined ? Theme.cornerRadiusLarge : (Theme.cornerRadius + 4)
                        color: Theme.surfaceContainerHigh
                        implicitHeight: cpuCardCol.implicitHeight + (Theme.spacingM + 2) * 2

                        Column {
                            id: cpuCardCol
                            anchors.fill: parent
                            anchors.margins: Theme.spacingM + 2
                            spacing: Theme.spacingS + 2

                            Row {
                                width: parent.width
                                spacing: Theme.spacingXS

                                Rectangle {
                                    width: 24
                                    height: 24
                                    radius: 12
                                    color: Theme.primaryContainer
                                    anchors.verticalCenter: parent.verticalCenter

                                    DIcon {
                                        anchors.centerIn: parent
                                        name: "memory"
                                        size: 14
                                        color: Theme.onPrimaryContainer
                                    }
                                }

                                Column {
                                    width: parent.width - 24 - Theme.spacingXS
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 0

                                    StyledText {
                                        text: "CPU"
                                        font.pixelSize: Theme.fontSizeXSmall
                                        font.weight: Font.Medium
                                        color: Theme.surfaceVariantText
                                    }
                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: root.telemetry.cpuName || "Processor"
                                        font.pixelSize: Theme.fontSizeSmall - 1
                                        font.weight: Font.DemiBold
                                        color: Theme.surfaceText
                                    }
                                }
                            }

                            StyledText {
                                text: (root.telemetry.cpuTemp != null ? root.telemetry.cpuTemp : "—") + "°C"
                                font.pixelSize: 28
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                height: 34
                                verticalAlignment: Text.AlignVCenter
                            }

                            // M3 Linear Fan Indicator
                            Column {
                                id: cpuFanBlock
                                width: parent.width
                                spacing: 5

                                readonly property int rpm: root.telemetry.fanCpu != null ? root.telemetry.fanCpu : 0
                                readonly property int pct: root.fanPercent(rpm)

                                Item {
                                    width: parent.width
                                    height: cpuRpmLabel.implicitHeight

                                    StyledText {
                                        id: cpuRpmLabel
                                        text: cpuFanBlock.rpm > 0 ? (cpuFanBlock.rpm + " rpm") : "0 rpm"
                                        font.pixelSize: Theme.fontSizeXSmall
                                        font.weight: Font.Medium
                                        color: Theme.surfaceText
                                        anchors.left: parent.left
                                    }
                                    StyledText {
                                        text: cpuFanBlock.pct + "%"
                                        font.pixelSize: Theme.fontSizeXSmall
                                        color: Theme.surfaceVariantText
                                        anchors.right: parent.right
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 6
                                    radius: 3
                                    color: Theme.surfaceContainerHighest
                                    clip: true

                                    Rectangle {
                                        height: parent.height
                                        width: Math.max(0, Math.min(parent.width, parent.width * (cpuFanBlock.pct / 100.0)))
                                        radius: 3
                                        color: Theme.primary
                                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }

                            StyledText {
                                width: parent.width
                                elide: Text.ElideRight
                                text: root.effectiveProfile === "quiet"
                                    ? "Auto · Quiet"
                                    : (root.activeFanMode === "max"
                                        ? "Maximum fan"
                                        : (root.activeFanMode === "custom" ? ("Custom · " + root.customCpuFan + "%") : "Auto fan"))
                                font.pixelSize: Theme.fontSizeXSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }

                    // GPU Tonal Card
                    Rectangle {
                        readonly property bool suspended: root.gpuData.gpuSuspended === true
                        width: (parent.width - Theme.spacingM) / 2
                        radius: Theme.cornerRadiusLarge !== undefined ? Theme.cornerRadiusLarge : (Theme.cornerRadius + 4)
                        color: suspended ? Theme.surfaceContainer : Theme.surfaceContainerHigh
                        implicitHeight: gpuCardCol.implicitHeight + (Theme.spacingM + 2) * 2

                        Column {
                            id: gpuCardCol
                            anchors.fill: parent
                            anchors.margins: Theme.spacingM + 2
                            spacing: Theme.spacingS + 2

                            readonly property bool suspended: root.gpuData.gpuSuspended === true

                            Row {
                                width: parent.width
                                spacing: Theme.spacingXS

                                Rectangle {
                                    width: 24
                                    height: 24
                                    radius: 12
                                    color: gpuCardCol.suspended ? Theme.surfaceContainerHighest : Theme.secondaryContainer
                                    anchors.verticalCenter: parent.verticalCenter

                                    DIcon {
                                        anchors.centerIn: parent
                                        name: gpuCardCol.suspended ? "bedtime" : "developer_board"
                                        size: 14
                                        color: gpuCardCol.suspended ? Theme.surfaceVariantText : Theme.onSecondaryContainer
                                    }
                                }

                                Column {
                                    width: parent.width - 24 - Theme.spacingXS
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 0

                                    StyledText {
                                        text: "GPU"
                                        font.pixelSize: Theme.fontSizeXSmall
                                        font.weight: Font.Medium
                                        color: Theme.surfaceVariantText
                                    }
                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: {
                                            const raw = root.gpuData.dgpuName || "";
                                            const m = raw.match(/\[([^\]]+)\]/);
                                            if (m && m[1])
                                                return m[1].replace("GeForce ", "").replace("Laptop GPU", "").trim();
                                            return "NVIDIA";
                                        }
                                        font.pixelSize: Theme.fontSizeSmall - 1
                                        font.weight: Font.DemiBold
                                        color: gpuCardCol.suspended ? Theme.surfaceVariantText : Theme.surfaceText
                                    }
                                }
                            }

                            StyledText {
                                text: gpuCardCol.suspended ? "Sleep" : ((root.gpuData.gpuTemp != null ? Math.round(root.gpuData.gpuTemp) : "—") + "°C")
                                font.pixelSize: 28
                                font.weight: Font.Medium
                                color: gpuCardCol.suspended ? Theme.surfaceVariantText : Theme.surfaceText
                                height: 34
                                verticalAlignment: Text.AlignVCenter
                            }

                            // M3 Linear Fan Indicator
                            Column {
                                id: gpuFanBlock
                                width: parent.width
                                spacing: 5

                                readonly property bool suspended: gpuCardCol.suspended
                                readonly property int rpm: root.telemetry.fanGpu != null ? root.telemetry.fanGpu : 0
                                readonly property int pct: suspended ? 0 : root.fanPercent(rpm)

                                Item {
                                    width: parent.width
                                    height: gpuRpmLabel.implicitHeight

                                    StyledText {
                                        id: gpuRpmLabel
                                        text: gpuFanBlock.suspended ? "Suspended" : (gpuFanBlock.rpm > 0 ? (gpuFanBlock.rpm + " rpm") : "0 rpm")
                                        font.pixelSize: Theme.fontSizeXSmall
                                        font.weight: Font.Medium
                                        color: gpuFanBlock.suspended ? Theme.surfaceVariantText : Theme.surfaceText
                                        anchors.left: parent.left
                                    }
                                    StyledText {
                                        text: gpuFanBlock.suspended ? "D3cold" : (gpuFanBlock.pct + "%")
                                        font.pixelSize: Theme.fontSizeXSmall
                                        color: Theme.surfaceVariantText
                                        anchors.right: parent.right
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 6
                                    radius: 3
                                    color: Theme.surfaceContainerHighest
                                    clip: true

                                    Rectangle {
                                        height: parent.height
                                        width: Math.max(0, Math.min(parent.width, parent.width * (gpuFanBlock.pct / 100.0)))
                                        radius: 3
                                        color: Theme.secondary
                                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }

                            StyledText {
                                width: parent.width
                                elide: Text.ElideRight
                                text: gpuCardCol.suspended
                                    ? "Powered off · idle"
                                    : ("Util " + (root.gpuData.gpuUtil != null ? root.gpuData.gpuUtil + "%" : "—") + " · " + (root.gpuData.gpuPower != null ? root.gpuData.gpuPower + " W" : "—"))
                                font.pixelSize: Theme.fontSizeXSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }
                }

                // Notice: linuwu-sense missing
                Rectangle {
                    width: parent.width
                    visible: !root.hasNs
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHigh
                    implicitHeight: noticeCol.implicitHeight + Theme.spacingM * 2

                    Row {
                        id: noticeCol
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        spacing: Theme.spacingS

                        DIcon {
                            name: "warning"
                            size: Theme.iconSizeSmall
                            color: Theme.warning
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        StyledText {
                            width: parent.width - Theme.iconSizeSmall - Theme.spacingS
                            wrapMode: Text.WordWrap
                            text: "linuwu-sense kernel module not detected. Fan controls are disabled."
                            color: Theme.warning
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                // Notice: Privileged Helper Required
                Rectangle {
                    width: parent.width
                    visible: root.hasNs && !root.hasHelper
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHigh
                    implicitHeight: helperNoticeCol.implicitHeight + Theme.spacingM * 2

                    Column {
                        id: helperNoticeCol
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        spacing: Theme.spacingS

                        Row {
                            spacing: Theme.spacingXS
                            DIcon {
                                name: "shield"
                                size: Theme.iconSizeSmall
                                color: Theme.warning
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            StyledText {
                                text: "Privileged helper required"
                                color: Theme.warning
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Medium
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: Theme.spacingS

                            DButton {
                                width: (parent.width - Theme.spacingS) / 2
                                text: "Authenticate"
                                iconName: "key"
                                backgroundColor: Theme.primary
                                textColor: Theme.onPrimary
                                onClicked: root.runPkexecInstall()
                            }

                            DButton {
                                width: (parent.width - Theme.spacingS) / 2
                                text: "Copy command"
                                iconName: "content_copy"
                                backgroundColor: Theme.surfaceContainerHighest
                                textColor: Theme.surfaceText
                                onClicked: root.copyInstallCommand()
                            }
                        }
                    }
                }

                // M3 Controls Section
                Column {
                    width: parent.width
                    spacing: Theme.spacingL

                    // Thermal Profile
                    Column {
                        width: parent.width
                        spacing: Theme.spacingS

                        StyledText {
                            text: "Thermal profile"
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            color: Theme.surfaceVariantText
                        }

                        SegSelector {
                            width: parent.width
                            labels: root.profileLabels
                            current: root.profileValues.indexOf(root.effectiveProfile)
                            onPicked: i => root.setProfile(root.profileValues[i])
                        }
                    }

                    // Collapsible Advanced Section (Fan control & GPU mode)
                    Column {
                        width: parent.width
                        spacing: Theme.spacingL
                        visible: root.advancedExpanded || root.gpuSwitchingTo !== "" || root.gpuRebootRequired

                    // Fan Control
                    Column {
                        width: parent.width
                        spacing: Theme.spacingS
                        visible: root.hasNs

                        Item {
                            width: parent.width
                            height: fanTitle.implicitHeight

                            StyledText {
                                id: fanTitle
                                text: "Fan control"
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Medium
                                color: Theme.surfaceVariantText
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            StyledText {
                                visible: root.effectiveProfile === "quiet"
                                text: "Locked in Quiet mode"
                                font.pixelSize: Theme.fontSizeXSmall
                                font.weight: Font.Medium
                                color: Theme.primary
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        SegSelector {
                            width: parent.width
                            enabled: root.effectiveProfile !== "quiet"
                            opacity: enabled ? 1.0 : 0.45
                            labels: ["Auto", "Max", "Custom"]
                            current: root.effectiveProfile === "quiet" ? 0 : (root.activeFanMode === "auto" ? 0 : (root.activeFanMode === "max" ? 1 : 2))
                            onPicked: i => {
                                if (root.effectiveProfile === "quiet")
                                    return;
                                if (i === 0) {
                                    root.customExplicitlyPicked = false;
                                    root.activeFanMode = "auto";
                                    root.setFan("auto");
                                } else if (i === 1) {
                                    root.customExplicitlyPicked = false;
                                    root.activeFanMode = "max";
                                    root.setFan("max");
                                } else if (i === 2) {
                                    root.customExplicitlyPicked = true;
                                    root.activeFanMode = "custom";
                                }
                            }
                        }

                        // Custom Fan Speeds Tonal Card
                        Rectangle {
                            width: parent.width
                            radius: Theme.cornerRadiusLarge !== undefined ? Theme.cornerRadiusLarge : (Theme.cornerRadius + 4)
                            color: Theme.surfaceContainerHigh
                            implicitHeight: customFanCol.implicitHeight + Theme.spacingM * 2
                            visible: root.effectiveProfile !== "quiet" && root.activeFanMode === "custom"

                            Column {
                                id: customFanCol
                                anchors.fill: parent
                                anchors.margins: Theme.spacingM
                                spacing: Theme.spacingS

                                // Linked / Independent pill button
                                DButton {
                                    width: parent.width
                                    height: Theme.buttonHeightXS + 4
                                    text: root.fanLinked ? "Linked fan speeds" : "Independent fan speeds"
                                    iconName: root.fanLinked ? "link" : "link_off"
                                    backgroundColor: root.fanLinked ? Theme.primaryContainer : Theme.surfaceContainerHighest
                                    textColor: root.fanLinked ? Theme.onPrimaryContainer : Theme.surfaceText
                                    onClicked: {
                                        root.fanLinked = !root.fanLinked;
                                        if (root.fanLinked)
                                            root.customGpuFan = root.customCpuFan;
                                    }
                                }

                                // CPU Fan Row
                                Item {
                                    width: parent.width
                                    height: Math.max(cpuHeaderRow.implicitHeight, cpuInputRow.implicitHeight)

                                    Row {
                                        id: cpuHeaderRow
                                        spacing: Theme.spacingXS
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter

                                        DIcon {
                                            name: "memory"
                                            size: Theme.iconSizeSmall
                                            color: Theme.primary
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        StyledText {
                                            text: "CPU · " + root.customCpuFan + "%"
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Font.Medium
                                            color: Theme.surfaceText
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    Row {
                                        id: cpuInputRow
                                        spacing: Theme.spacingXS
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter

                                        DButton {
                                            text: "-5"
                                            width: Theme.buttonHeightS
                                            height: Theme.buttonHeightXS
                                            backgroundColor: Theme.surfaceContainerHighest
                                            textColor: Theme.surfaceText
                                            onClicked: root.setCpuFanStep(-5)
                                        }
                                        DButton {
                                            text: "+5"
                                            width: Theme.buttonHeightS
                                            height: Theme.buttonHeightXS
                                            backgroundColor: Theme.surfaceContainerHighest
                                            textColor: Theme.surfaceText
                                            onClicked: root.setCpuFanStep(5)
                                        }
                                    }
                                }

                                DSlider {
                                    id: cpuSlider
                                    width: parent.width
                                    minimum: 20
                                    maximum: 100
                                    step: 5
                                    value: root.customCpuFan
                                    showValue: false
                                    Binding on value {
                                        when: !cpuSlider.isDragging
                                        value: root.customCpuFan
                                    }
                                    onSliderValueChanged: v => {
                                        var snapped = Math.max(20, Math.min(100, Math.round(v / 5) * 5));
                                        if (snapped !== root.customCpuFan) {
                                            root.customCpuFan = snapped;
                                            if (root.fanLinked)
                                                root.customGpuFan = snapped;
                                        }
                                    }
                                }

                                // GPU Fan Row
                                Item {
                                    width: parent.width
                                    height: Math.max(gpuHeaderRow.implicitHeight, gpuInputRow.implicitHeight)
                                    opacity: root.fanLinked ? 0.55 : 1.0

                                    Row {
                                        id: gpuHeaderRow
                                        spacing: Theme.spacingXS
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter

                                        DIcon {
                                            name: "developer_board"
                                            size: Theme.iconSizeSmall
                                            color: Theme.secondary
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        StyledText {
                                            text: "GPU · " + root.customGpuFan + "%" + (root.fanLinked ? " (linked)" : "")
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Font.Medium
                                            color: Theme.surfaceText
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    Row {
                                        id: gpuInputRow
                                        spacing: Theme.spacingXS
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter

                                        DButton {
                                            text: "-5"
                                            enabled: !root.fanLinked
                                            width: Theme.buttonHeightS
                                            height: Theme.buttonHeightXS
                                            backgroundColor: Theme.surfaceContainerHighest
                                            textColor: Theme.surfaceText
                                            onClicked: root.setGpuFanStep(-5)
                                        }
                                        DButton {
                                            text: "+5"
                                            enabled: !root.fanLinked
                                            width: Theme.buttonHeightS
                                            height: Theme.buttonHeightXS
                                            backgroundColor: Theme.surfaceContainerHighest
                                            textColor: Theme.surfaceText
                                            onClicked: root.setGpuFanStep(5)
                                        }
                                    }
                                }

                                DSlider {
                                    id: gpuSlider
                                    width: parent.width
                                    enabled: !root.fanLinked
                                    opacity: enabled ? 1.0 : 0.45
                                    minimum: 20
                                    maximum: 100
                                    step: 5
                                    value: root.customGpuFan
                                    showValue: false
                                    Binding on value {
                                        when: !gpuSlider.isDragging
                                        value: root.customGpuFan
                                    }
                                    onSliderValueChanged: v => {
                                        if (root.fanLinked)
                                            return;
                                        var snapped = Math.max(20, Math.min(100, Math.round(v / 5) * 5));
                                        if (snapped !== root.customGpuFan) {
                                            root.customGpuFan = snapped;
                                        }
                                    }
                                }

                                DButtonGroup {
                                    width: parent.width
                                    fillWidth: true
                                    checkEnabled: false
                                    size: "small"
                                    model: ["30%", "45%", "60%", "75%", "90%"]
                                    readonly property var presetValues: [30, 45, 60, 75, 90]
                                    currentIndex: (root.customCpuFan === root.customGpuFan) ? presetValues.indexOf(root.customCpuFan) : -1
                                    onSelectionChanged: (index, selected) => {
                                        if (selected && index >= 0 && index < presetValues.length) {
                                            const val = presetValues[index];
                                            root.setBothFans(val);
                                            root.customExplicitlyPicked = true;
                                            root.setFanDual(val, val);
                                        }
                                    }
                                }

                                DButton {
                                    width: parent.width
                                    text: "Apply (" + root.customCpuFan + "% CPU · " + root.customGpuFan + "% GPU)"
                                    iconName: "check"
                                    backgroundColor: Theme.primary
                                    textColor: Theme.onPrimary
                                    onClicked: root.setFanDual(root.customCpuFan, root.customGpuFan)
                                }
                            }
                        }
                    }

                    // GPU Graphics Mode (EnvyControl)
                    Column {
                        width: parent.width
                        spacing: Theme.spacingS
                        visible: root.gpuData.hardwareMux !== "discrete" && root.gpuData.hasEnvyControl === true

                        StyledText {
                            text: "GPU mode"
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            color: Theme.surfaceVariantText
                        }

                        // Switching progress card
                        Rectangle {
                            width: parent.width
                            visible: root.gpuSwitchingTo !== ""
                            radius: Theme.cornerRadius
                            color: Theme.surfaceContainerHighest
                            implicitHeight: switchingCol.implicitHeight + Theme.spacingM * 2

                            Column {
                                id: switchingCol
                                anchors.fill: parent
                                anchors.margins: Theme.spacingM
                                spacing: Theme.spacingXS

                                Row {
                                    spacing: Theme.spacingS
                                    DIcon {
                                        name: "sync"
                                        size: Theme.iconSizeSmall
                                        color: Theme.primary
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    StyledText {
                                        text: "Switching to " + root.gpuSwitchingTo + "..."
                                        font.pixelSize: Theme.fontSizeMedium
                                        font.weight: Font.Medium
                                        color: Theme.surfaceText
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                StyledText {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    text: "Rebuilding initramfs (~10-15s)..."
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.surfaceVariantText
                                }
                            }
                        }

                        // Reboot Required Card
                        Rectangle {
                            width: parent.width
                            visible: root.gpuRebootRequired && root.gpuSwitchingTo === ""
                            radius: Theme.cornerRadius
                            color: Theme.surfaceContainerHigh
                            implicitHeight: rebootCol.implicitHeight + Theme.spacingM * 2

                            Column {
                                id: rebootCol
                                anchors.fill: parent
                                anchors.margins: Theme.spacingM
                                spacing: Theme.spacingS

                                Row {
                                    spacing: Theme.spacingS
                                    DIcon {
                                        name: "restart_alt"
                                        size: Theme.iconSizeSmall
                                        color: Theme.warning
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    StyledText {
                                        text: "Reboot required"
                                        font.pixelSize: Theme.fontSizeMedium
                                        font.weight: Font.Medium
                                        color: Theme.warning
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                StyledText {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    text: "GPU mode '" + (root.gpuPendingRebootMode || root.gpuData.gpuMode || "selected mode") + "' is ready. Reboot to apply."
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.surfaceText
                                }
                                Row {
                                    spacing: Theme.spacingS
                                    DButton {
                                        text: "Reboot now"
                                        iconName: "restart_alt"
                                        backgroundColor: Theme.error
                                        textColor: Theme.onError
                                        onClicked: SessionService.reboot()
                                    }
                                    DButton {
                                        text: "Dismiss"
                                        backgroundColor: Theme.surfaceContainerHighest
                                        textColor: Theme.surfaceText
                                        onClicked: {
                                            root.gpuRebootRequired = false;
                                            root.gpuPendingRebootMode = "";
                                        }
                                    }
                                }
                            }
                        }

                        SegSelector {
                            width: parent.width
                            visible: panel.pendingGpu === "" && root.gpuSwitchingTo === ""
                            labels: ["Hybrid", "Integrated", "NVIDIA"]
                            current: ["hybrid", "integrated", "nvidia"].indexOf(root.gpuData.gpuMode)
                            onPicked: i => {
                                const m = ["hybrid", "integrated", "nvidia"][i];
                                if (m !== root.gpuData.gpuMode)
                                    panel.pendingGpu = m;
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: Theme.spacingXS
                            visible: panel.pendingGpu !== "" && root.gpuSwitchingTo === ""

                            StyledText {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Switch GPU to '" + panel.pendingGpu + "'? EnvyControl will rebuild initramfs (~10s). Reboot required."
                                color: Theme.warning
                                font.pixelSize: Theme.fontSizeSmall
                            }
                            Row {
                                spacing: Theme.spacingS
                                DButton {
                                    text: "Confirm"
                                    backgroundColor: Theme.error
                                    textColor: Theme.onError
                                    onClicked: {
                                        root.setGpu(panel.pendingGpu);
                                        panel.pendingGpu = "";
                                    }
                                }
                                DButton {
                                    text: "Cancel"
                                    backgroundColor: Theme.surfaceContainerHigh
                                    textColor: Theme.surfaceText
                                    onClicked: panel.pendingGpu = ""
                                }
                            }
                        }

                        // Force sleep dGPU button (disabled when already in D3cold)
                        DButton {
                            readonly property bool asleep: root.gpuData.gpuSuspended === true
                            width: parent.width
                            enabled: !asleep && root.hasHelper && root.gpuSwitchingTo === ""
                            opacity: enabled ? 1.0 : 0.45
                            text: asleep ? "dGPU asleep" : "Force sleep dGPU"
                            iconName: asleep ? "bedtime" : "power_settings_new"
                            backgroundColor: asleep ? Theme.surfaceContainerHigh : Theme.surfaceContainerHighest
                            textColor: asleep ? Theme.surfaceVariantText : Theme.surfaceText
                            onClicked: root.forceSleepDgpu()
                        }
                    }
                    }
                }
            }
        }
    }
}
