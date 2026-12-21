pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.Common
import qs.Modules.ControlCenter
import qs.Modules.ControlCenter.Widgets
import qs.Services
import qs.DCommon.Widgets
import qs.Widgets
import "../../../Common/QmlUtils.js" as QmlUtils

Item {
    id: root

    Ref {
        service: BatteryService
    }

    implicitHeight: column.height

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    property var transientSurfaceTracker: null

    readonly property string title: I18n.tr("Bluetooth")
    readonly property var adapter: BluetoothService.adapter
    readonly property bool adapterEnabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false
    readonly property var pinnedDevices: QmlUtils.normalizePinList((CacheData.bluetoothDevicePins || {})["preferredDevice"])
    property var devicesBeingPaired: new Set()

    // ---- LibrePods integration ----
    readonly property string airpodsStoreId: "airpods_state"
    readonly property string airpodsScript: "$HOME/.local/bin/librepods-bridge.sh"
    readonly property var airpodsState: {
        const p = PluginService.globalVars[airpodsStoreId];
        return (p && p.state) ? p.state : ({});
    }
    readonly property bool airpodsConnected: airpodsState.connected === true
    readonly property int airpodsLeft: typeof airpodsState.left === "number" ? airpodsState.left : -1
    readonly property int airpodsRight: typeof airpodsState.right === "number" ? airpodsState.right : -1
    readonly property int airpodsCase: typeof airpodsState.case === "number" ? airpodsState.case : -1
    readonly property string airpodsMode: airpodsState.mode || "unknown"
    readonly property bool airpodsConversation: airpodsState.conversation === true
    readonly property bool airpodsEarDetection: airpodsState.earDetection === true
    readonly property string airpodsName: airpodsState.deviceName || "AirPods"
    readonly property bool airpodsHasBattery: airpodsLeft >= 0 || airpodsRight >= 0 || airpodsCase >= 0

    readonly property var airpodsModes: [
        { id: "off", label: "Off", icon: "block" },
        { id: "transparency", label: "Transp.", icon: "noise_aware" },
        { id: "adaptive", label: "Adaptive", icon: "auto_mode" },
        { id: "anc", label: "ANC", icon: "noise_control_on" }
    ]

    function refreshAirpods() {
        Proc.runCommand("bt_detail_airpods_status", ["bash", root.airpodsScript, "status"], (out, code) => {
            if (code !== 0 || !out)
                return;
            try {
                const s = JSON.parse(out.trim());
                const cur = PluginService.globalVars[root.airpodsStoreId];
                const locks = (cur && cur.locks) ? cur.locks : ({});
                const now = Date.now();
                const merged = Object.assign({ ready: true }, s);
                for (const k in locks) {
                    const lk = locks[k];
                    if (lk && now < lk.until && merged[k] !== lk.value)
                        merged[k] = lk.value;
                }
                PluginService.setGlobalVar(root.airpodsStoreId, "state", merged);
            } catch (e) {}
        }, 0, 5000);
    }

    function setAirpodsMode(modeId) {
        const next = Object.assign({}, root.airpodsState, { mode: modeId });
        const cur = PluginService.globalVars[root.airpodsStoreId];
        const locks = Object.assign({}, (cur && cur.locks) ? cur.locks : ({}));
        locks.mode = { value: modeId, until: Date.now() + 4000 };
        PluginService.setGlobalVar(root.airpodsStoreId, "state", next);
        PluginService.setGlobalVar(root.airpodsStoreId, "locks", locks);
        Proc.runCommand("bt_detail_airpods_noise", ["bash", root.airpodsScript, "noise", modeId], () => {
            airpodsRefreshSoon.restart();
        }, 0, 5000);
    }

    function setAirpodsEarDetection(on) {
        const next = Object.assign({}, root.airpodsState, { earDetection: on });
        const cur = PluginService.globalVars[root.airpodsStoreId];
        const locks = Object.assign({}, (cur && cur.locks) ? cur.locks : ({}));
        locks.earDetection = { value: on, until: Date.now() + 4000 };
        PluginService.setGlobalVar(root.airpodsStoreId, "state", next);
        PluginService.setGlobalVar(root.airpodsStoreId, "locks", locks);
        Proc.runCommand("bt_detail_airpods_ed", ["bash", root.airpodsScript, "eardetection", on ? "on" : "off"], () => {
            ToastService?.showInfo("Ear detection " + (on ? "enabled" : "disabled") + " - reconnect AirPods to apply");
        }, 0, 5000);
    }

    Component.onCompleted: refreshAirpods()

    Timer {
        id: airpodsPollTimer
        interval: 4000
        repeat: true
        running: root.visible && root.controlCenterPopoutVisible
        onTriggered: root.refreshAirpods()
    }

    Timer {
        id: airpodsRefreshSoon
        interval: 1800
        repeat: false
        onTriggered: root.refreshAirpods()
    }

    readonly property Item headerActions: Row {
        spacing: Theme.spacingS

        DDropdown {
            id: adapterDropdown

            function adapterLabel(adapter) {
                const name = adapter.name || adapter.adapterId;
                const collides = BluetoothService.adapters.some(a => a !== adapter && (a.name || a.adapterId) === name);
                return collides ? `${name} (${adapter.adapterId})` : name;
            }

            anchors.verticalCenter: parent.verticalCenter
            visible: BluetoothService.adapters.length > 1
            compactMode: true
            dropdownWidth: CcMetrics.headerDropdownWidth
            popupWidth: CcMetrics.headerPopupWidth
            alignPopupRight: true
            options: BluetoothService.adapters.map(a => adapterLabel(a))
            currentValue: BluetoothService.adapter ? adapterLabel(BluetoothService.adapter) : ""
            onValueChanged: value => {
                const selected = BluetoothService.adapters.find(a => adapterDropdown.adapterLabel(a) === value);
                SessionData.set("bluetoothAdapterOverride", selected?.dbusPath ?? "");
            }
        }

        DButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.adapterEnabled
            buttonHeight: Theme.buttonHeightXS
            iconName: root.discovering ? "stop" : "bluetooth_searching"
            iconSize: Theme.iconSizeSmall
            text: root.discovering ? I18n.tr("Scanning...") : I18n.tr("Scan")
            variant: "tonal"
            onClicked: {
                if (!root.adapter)
                    return;
                root.adapter.discovering = !root.adapter.discovering;
            }
        }
    }

    signal showCodecSelector(var device)

    function dismissTransient() {
        if (!deviceMenu.open)
            return false;
        deviceMenu.close();
        return true;
    }

    readonly property bool controlCenterPopoutVisible: PopoutService.controlCenterPopout?.shouldBeVisible ?? false

    onControlCenterPopoutVisibleChanged: {
        if (!controlCenterPopoutVisible)
            deviceMenu.close();
    }

    function isDeviceBeingPaired(deviceAddress) {
        return devicesBeingPaired.has(deviceAddress);
    }

    function handlePairDevice(device) {
        if (!device)
            return;
        const deviceAddr = device.address;
        const pairingSet = devicesBeingPaired;
        pairingSet.add(deviceAddr);
        devicesBeingPairedChanged();
        BluetoothService.pairDevice(device, response => {
            pairingSet.delete(deviceAddr);
            devicesBeingPairedChanged();
            if (response.error) {
                ToastService.showError(I18n.tr("Pairing failed"), response.error);
                return;
            }
            if (!BluetoothService.enhancedPairingAvailable)
                ToastService.showInfo(I18n.tr("Device paired"));
        });
    }

    function togglePin(address) {
        CacheData.set("bluetoothDevicePins", QmlUtils.togglePinEntry(CacheData.bluetoothDevicePins, "preferredDevice", address, CcMetrics.maxPins));
    }

    function forgetDevice(device) {
        if (!BluetoothService.enhancedPairingAvailable) {
            device.forget();
            return;
        }
        DMSService.bluetoothRemove(BluetoothService.getDevicePath(device), response => {
            if (!response.error)
                return;
            ToastService.showError(I18n.tr("Failed to remove device"), response.error);
        });
    }

    function openDeviceMenu(device, anchor) {
        const connected = device.connected;
        deviceMenu.items = [
            {
                "label": connected ? I18n.tr("Disconnect") : I18n.tr("Connect"),
                "iconName": connected ? "bluetooth_disabled" : "bluetooth_connected",
                "action": () => {
                    if (connected) {
                        device.disconnect();
                        return;
                    }
                    BluetoothService.connectDeviceWithTrust(device);
                }
            },
            {
                "label": I18n.tr("Audio Codec"),
                "iconName": "graphic_eq",
                "visible": connected && BluetoothService.isAudioDevice(device),
                "action": () => root.showCodecSelector(device)
            },
            {
                "label": device.trusted ? I18n.tr("Untrust", "verb, bluetooth device menu action removing trust") : I18n.tr("Trust"),
                "iconName": device.trusted ? "shield_with_heart" : "verified_user",
                "action": () => device.trusted = !device.trusted
            },
            {
                "label": I18n.tr("Forget Device"),
                "iconName": "delete",
                "destructive": true,
                "action": () => root.forgetDevice(device)
            }
        ];
        deviceMenu.openAt(anchor);
    }

    ScriptModel {
        id: pairedDevicesModel
        objectProp: "address"
        values: {
            if (!root.adapter?.devices)
                return [];
            const pinnedList = root.pinnedDevices;
            const devices = [...root.adapter.devices.values.filter(dev => dev && (dev.paired || dev.trusted))];
            devices.sort((a, b) => {
                const pinOrder = QmlUtils.comparePinOrder(pinnedList, a.address, b.address);
                if (pinOrder !== 0)
                    return pinOrder;
                if (a.connected !== b.connected)
                    return a.connected ? -1 : 1;
                return (b.signalStrength || 0) - (a.signalStrength || 0);
            });
            return devices;
        }
    }

    ScriptModel {
        id: availableDevicesModel
        objectProp: "address"
        values: {
            if (!root.discovering || !Bluetooth.devices)
                return [];
            const filtered = Bluetooth.devices.values.filter(dev => dev && !dev.paired && !dev.pairing && !dev.blocked && (dev.signalStrength === undefined || dev.signalStrength > 0));
            return BluetoothService.sortDevices(filtered);
        }
    }

    DFlickable {
        anchors.fill: parent
        contentHeight: column.height
        clip: true

        Column {
            id: column
            width: parent.width
            spacing: CcMetrics.detailContentGap

            CcGroup {
                CcToggleRow {
                    iconName: "bluetooth"
                    iconColor: root.adapterEnabled ? Theme.primary : Theme.surfaceText
                    text: I18n.tr("Bluetooth")
                    description: root.adapter ? (root.adapter.name || root.adapter.adapterId) : I18n.tr("No Bluetooth adapter found")
                    checked: root.adapterEnabled
                    enabled: !!root.adapter
                    onToggled: BluetoothService.toggleBluetooth()
                }
            }

            CcSectionLabel {
                text: I18n.tr("Paired", "adjective, bluetooth paired devices section label and device status")
                visible: pairedGroup.visible
            }

            CcGroup {
                id: pairedGroup
                visible: root.adapterEnabled && pairedRepeater.count > 0

                Repeater {
                    id: pairedRepeater
                    model: pairedDevicesModel

                    CcListRow {
                        id: pairedRow

                        required property var modelData

                        readonly property string currentCodec: BluetoothService.deviceCodecs[modelData.address] || ""
                        readonly property bool isConnecting: modelData.state === BluetoothDeviceState.Connecting
                        readonly property bool isConnected: modelData.connected
                        readonly property string deviceName: modelData.name || modelData.deviceName || I18n.tr("Unknown Device")
                        readonly property string batteryText: {
                            if (modelData.batteryAvailable)
                                return Math.round(modelData.battery * 100) + "%";
                            const lowered = deviceName.toLowerCase();
                            const btBattery = BatteryService.bluetoothDevices.find(dev => dev.name === deviceName || dev.name.toLowerCase().includes(lowered) || lowered.includes(dev.name.toLowerCase()));
                            return btBattery ? btBattery.percentage + "%" : "";
                        }

                        Component.onCompleted: {
                            if (!isConnected || !BluetoothService.isAudioDevice(modelData))
                                return;
                            BluetoothService.refreshDeviceCodec(modelData);
                        }

                        iconName: BluetoothService.getDeviceIcon(modelData)
                        iconColor: {
                            if (isConnecting)
                                return Theme.warning;
                            return contentColor;
                        }
                        active: isConnected
                        title: deviceName
                        subtitle: {
                            if (isConnecting)
                                return I18n.tr("Connecting...");
                            const parts = [isConnected ? I18n.tr("Connected") : I18n.tr("Paired")];
                            if (isConnected && currentCodec)
                                parts.push(currentCodec);
                            if (batteryText)
                                parts.push(batteryText);
                            if (modelData.signalStrength > 0)
                                parts.push(modelData.signalStrength + "%");
                            return parts.join(" • ");
                        }
                        subtitleColor: isConnecting ? Theme.warning : Theme.surfaceVariantText
                        clickable: true
                        onClicked: {
                            if (isConnected) {
                                modelData.disconnect();
                                return;
                            }
                            BluetoothService.connectDeviceWithTrust(modelData);
                        }

                        CcPinChip {
                            anchors.verticalCenter: parent.verticalCenter
                            pinned: root.pinnedDevices.includes(pairedRow.modelData.address)
                            onToggled: root.togglePin(pairedRow.modelData.address)
                        }

                        DActionButton {
                            id: optionsButton
                            anchors.verticalCenter: parent.verticalCenter
                            buttonSize: Theme.buttonHeightXS
                            iconSize: Theme.iconSizeMedium
                            iconName: "more_horiz"
                            Accessible.name: I18n.tr("Options")
                            iconColor: Theme.surfaceText
                            onClicked: root.openDeviceMenu(pairedRow.modelData, optionsButton)
                        }
                    }
                }
            }

            CcSectionLabel {
                text: root.airpodsName
                visible: airpodsGroup.visible
            }

            CcGroup {
                id: airpodsGroup
                visible: root.adapterEnabled && root.airpodsConnected

                Item {
                    width: parent.width
                    height: airpodsBatteryRow.implicitHeight + Theme.spacingM * 2
                    visible: root.airpodsHasBattery

                    Row {
                        id: airpodsBatteryRow
                        anchors.centerIn: parent
                        spacing: Theme.spacingM

                        Repeater {
                            model: [
                                { label: "L", value: root.airpodsLeft, icon: "earbuds" },
                                { label: "R", value: root.airpodsRight, icon: "earbuds" },
                                { label: "Case", value: root.airpodsCase, icon: "battery_charging_full" }
                            ]

                            Rectangle {
                                required property var modelData
                                visible: modelData.value >= 0
                                radius: Theme.cornerRadius
                                color: Theme.withAlpha(Theme.surfaceVariant, 0.5)
                                height: 32
                                width: chipRow.implicitWidth + Theme.spacingM * 2

                                Row {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: Theme.spacingXS

                                    DIcon {
                                        name: modelData.icon
                                        size: Theme.iconSizeSmall
                                        color: modelData.value <= 20 ? Theme.error : Theme.primary
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    StyledText {
                                        text: modelData.label + " " + modelData.value + "%"
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.Medium
                                        color: Theme.surfaceText
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: noiseRow.implicitHeight + Theme.spacingS * 2

                    Row {
                        id: noiseRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Theme.spacingS
                        anchors.rightMargin: Theme.spacingS
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spacingXS

                        readonly property real btnW: (width - spacing * 3) / 4

                        Repeater {
                            model: root.airpodsModes

                            DButton {
                                required property var modelData
                                readonly property bool isCurrent: root.airpodsMode === modelData.id
                                width: noiseRow.btnW
                                buttonHeight: Theme.buttonHeightXS
                                text: modelData.label
                                iconName: modelData.icon
                                iconSize: Theme.iconSizeSmall
                                variant: isCurrent ? "filled" : "tonal"
                                onClicked: root.setAirpodsMode(modelData.id)
                            }
                        }
                    }
                }

                CcToggleRow {
                    iconName: "hearing"
                    iconColor: root.airpodsEarDetection ? Theme.primary : Theme.surfaceText
                    text: "Ear Detection"
                    description: "Pause when removed (reconnect to apply)"
                    checked: root.airpodsEarDetection
                    onToggled: root.setAirpodsEarDetection(!root.airpodsEarDetection)
                }

                CcListRow {
                    iconName: "record_voice_over"
                    iconColor: root.airpodsConversation ? Theme.primary : Theme.surfaceText
                    title: "Conversation Awareness"
                    subtitle: root.airpodsConversation ? "On (change in LibrePods app)" : "Off (change in LibrePods app)"
                    active: root.airpodsConversation
                    clickable: true
                    onClicked: ToastService?.showInfo("Conversation Awareness is set in the LibrePods app")
                }
            }

            CcEmptyState {
                visible: root.adapterEnabled && root.discovering && availableRepeater.count === 0
                spinning: true
                title: I18n.tr("Scanning...")
            }

            CcSectionLabel {
                text: I18n.tr("Available")
                visible: availableGroup.visible
            }

            CcGroup {
                id: availableGroup
                visible: root.adapterEnabled && availableRepeater.count > 0

                Repeater {
                    id: availableRepeater
                    model: availableDevicesModel

                    CcListRow {
                        required property var modelData

                        readonly property bool canConnect: BluetoothService.canConnect(modelData)
                        readonly property bool isBusy: BluetoothService.isDeviceBusy(modelData) || root.isDeviceBeingPaired(modelData.address)
                        readonly property bool isInteractive: canConnect && !isBusy

                        iconName: BluetoothService.getDeviceIcon(modelData)
                        title: modelData.name || modelData.deviceName || I18n.tr("Unknown Device")
                        subtitle: {
                            if (modelData.pairing || isBusy)
                                return I18n.tr("Pairing...", "bluetooth device status while pairing is in progress");
                            if (modelData.blocked)
                                return I18n.tr("Blocked", "adjective, bluetooth device status");
                            const signal = BluetoothService.getSignalStrength(modelData);
                            return modelData.signalStrength > 0 ? signal + " • " + modelData.signalStrength + "%" : signal;
                        }
                        trailingBadge: {
                            if (isBusy)
                                return I18n.tr("Pairing...");
                            return canConnect ? I18n.tr("Pair") : I18n.tr("Cannot pair");
                        }
                        trailingBadgeColor: isInteractive ? Theme.primary : Theme.surfaceVariantText
                        enabled: isInteractive
                        clickable: true
                        onClicked: root.handlePairDevice(modelData)
                    }
                }
            }

            CcEmptyState {
                visible: !root.adapter
                iconName: "bluetooth_disabled"
                title: I18n.tr("No Bluetooth adapter found")
            }
        }
    }

    CcMenu {
        id: deviceMenu
        transientSurfaceTracker: root.transientSurfaceTracker
    }

    Connections {
        target: DMSService

        function onBluetoothPairingRequest(data) {
            const modal = PopoutService.ensureBluetoothPairingModal();
            if (!modal || modal.token === data.token)
                return;
            modal.show(data);
        }
    }
}
