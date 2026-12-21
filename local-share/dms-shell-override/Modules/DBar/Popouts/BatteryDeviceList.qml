pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets
import qs.DCommon.Widgets
import "../../../DCommon/Common/Contrast.js" as Contrast

Item {
    id: root

    property var devices: []

    readonly property var items: Array.isArray(root.devices) ? root.devices : []
    readonly property int count: root.items.length

    readonly property int fadeDuration: Theme.expressiveDurations.expressiveEffects
    readonly property int collapseDuration: Theme.expressiveDurations.expressiveSlowEffects

    // Off until the popout has laid out after opening, so nothing fades in on open.
    readonly property bool open: root.Window.window?.visible ?? false
    property bool settled: false
    readonly property bool animate: root.settled && !Theme.reduceMotion

    implicitHeight: barsBox.implicitHeight
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    function settle() {
        root.settled = false;
        if (root.open)
            Qt.callLater(() => root.settled = root.open);
    }

    onOpenChanged: root.settle()
    Component.onCompleted: root.settle()

    function accent(device) {
        return BatteryService.colorFor("primary", device.percentage, device.charging, Theme.surfaceText);
    }

    function level(device) {
        return device.unknown ? 0 : device.percentage;
    }

    function percentText(device) {
        return device.unknown ? "–" : device.percentage + "%";
    }

    function accessibleName(device) {
        const state = device.charging ? ", " + I18n.tr("Charging", "device battery state") : device.low ? ", " + I18n.tr("Low Battery", "device battery state") : "";
        return device.name + ": " + root.percentText(device) + state;
    }

    component LevelEase: NumberAnimation {
        duration: Theme.expressiveDurations.expressiveSlowEffects
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.expressiveCurves.expressiveSlowEffects
    }

    // Removed rows fade out before the list collapses; added rows fade in while it grows.
    DCard {
        id: barsBox

        readonly property real targetHeight: pad * 2 + (root.count > 0 ? barList.contentHeight : BatteryPopoutMetrics.row)
        property real shownHeight: 0
        property bool shrinking: false

        width: root.width
        implicitHeight: barsBox.shownHeight
        pad: Theme.spacingS
        restRadius: Theme.groupedListOuterRadius
        Component.onCompleted: barsBox.shownHeight = barsBox.targetHeight
        onTargetHeightChanged: {
            barsBox.shrinking = barsBox.targetHeight < barsBox.shownHeight;
            barsBox.shownHeight = barsBox.targetHeight;
        }

        // Growth is left to the popout's own resize, so the window is at its new size while added rows fade in.
        Behavior on shownHeight {
            enabled: root.animate && barsBox.shrinking
            SequentialAnimation {
                PauseAnimation {
                    duration: root.fadeDuration
                }
                LevelEase {
                    duration: root.collapseDuration
                }
            }
        }

        Item {
            width: parent.width
            height: BatteryPopoutMetrics.row
            visible: root.count === 0
            opacity: root.count === 0 ? 1 : 0
            Accessible.role: Accessible.StaticText
            Accessible.name: emptyText.text

            Behavior on opacity {
                enabled: root.animate
                SequentialAnimation {
                    PauseAnimation {
                        duration: root.fadeDuration + root.collapseDuration
                    }
                    NumberAnimation {
                        duration: root.fadeDuration
                    }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: Theme.spacingS

                DIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "devices_off"
                    size: Theme.iconSizeSmall
                    color: Theme.onSurfaceVariant
                }

                StyledText {
                    id: emptyText
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.tr("No devices", "battery popout: no connected peripherals")
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.onSurfaceVariant
                }
            }
        }

        DListView {
            id: barList

            // A removed row only fades while it is still inside the view, so the view keeps the old height until the collapse.
            width: parent.width
            height: Math.max(barList.contentHeight, barsBox.shownHeight - barsBox.pad * 2)
            interactive: false
            wheelEnabled: false
            showScrollBar: false
            fadeEdges: false
            rowFadeEnabled: false
            spacing: Theme.spacingXS

            model: ScriptModel {
                values: root.items
                objectProp: "key"
            }

            add: Transition {
                enabled: root.animate
                NumberAnimation {
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: root.fadeDuration
                }
            }

            remove: Transition {
                enabled: root.animate
                NumberAnimation {
                    property: "opacity"
                    to: 0
                    duration: root.fadeDuration
                }
            }

            // Opacity is restored here too, or a row displaced mid fade-in stays translucent.
            addDisplaced: Transition {
                enabled: root.animate
                LevelEase {
                    property: "y"
                    duration: root.collapseDuration
                }
                NumberAnimation {
                    property: "opacity"
                    to: 1
                    duration: root.fadeDuration
                }
            }

            removeDisplaced: Transition {
                enabled: root.animate
                SequentialAnimation {
                    PauseAnimation {
                        duration: root.fadeDuration
                    }
                    LevelEase {
                        property: "y"
                        duration: root.collapseDuration
                    }
                }
                NumberAnimation {
                    property: "opacity"
                    to: 1
                    duration: root.fadeDuration
                }
            }

            delegate: Rectangle {
                id: bar

                required property var modelData
                readonly property bool offline: bar.modelData.offline === true
                readonly property string lastSeenText: bar.modelData.lastSeen || ""
                readonly property color accent: bar.offline ? Theme.onSurfaceVariant : root.accent(bar.modelData)
                readonly property color track: Theme.surfaceContainerHighest
                readonly property color fill: Contrast.mix(bar.track, bar.accent, bar.offline ? 0.14 : BatteryPopoutMetrics.barFillMix)
                readonly property color ink: bar.offline ? Theme.onSurfaceVariant : Contrast.readableOnAll([bar.fill, bar.track], [Theme.surfaceText, Theme.surface])
                readonly property real inset: (bar.height - BatteryPopoutMetrics.icon) / 2
                property real shown: root.level(bar.modelData)

                width: barList.width
                height: BatteryPopoutMetrics.row
                radius: bar.height / 2
                color: bar.track
                opacity: bar.offline ? 0.62 : 1.0
                Accessible.role: Accessible.StaticText
                Accessible.name: root.accessibleName(bar.modelData)

                Behavior on shown {
                    enabled: !Theme.reduceMotion
                    LevelEase {}
                }

                // Never narrower than a circle, so a low device still shows its level behind the icon.
                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    visible: bar.shown > 0
                    width: Math.max(bar.height, bar.width * bar.shown / 100)
                    radius: bar.radius
                    color: bar.fill
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: bar.inset
                    anchors.rightMargin: bar.inset
                    spacing: BatteryPopoutMetrics.innerGap

                    BatteryDeviceIcon {
                        visible: !["airpods_left", "airpods_right", "airpods_case"].includes(bar.modelData.key)
                        iconName: bar.modelData.icon
                        color: bar.ink
                        size: BatteryPopoutMetrics.icon
                    }

                    // Custom Left / Right AirPod Pro earbud silhouette
                    Canvas {
                        id: budCanvas
                        visible: bar.modelData.key === "airpods_left" || bar.modelData.key === "airpods_right"
                        Layout.preferredWidth: BatteryPopoutMetrics.icon
                        Layout.preferredHeight: BatteryPopoutMetrics.icon
                        readonly property color strokeCol: bar.ink
                        readonly property bool isRight: bar.modelData.key === "airpods_right"
                        onStrokeColChanged: requestPaint()
                        onIsRightChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.save();
                            if (isRight) {
                                ctx.translate(width, 0);
                                ctx.scale(-1, 1);
                            }
                            const s = width / 24.0;
                            ctx.scale(s, s);
                            ctx.strokeStyle = strokeCol.toString();
                            ctx.fillStyle = strokeCol.toString();
                            ctx.lineWidth = 2.0;
                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";

                            // Left AirPod Pro outline (head tilted slightly right, stem on left)
                            ctx.beginPath();
                            // Start top-left of head, curve around ear tip to right
                            ctx.moveTo(7.5, 4.5);
                            ctx.bezierCurveTo(11.0, 2.8, 17.5, 3.8, 18.2, 7.6);
                            ctx.bezierCurveTo(18.7, 10.6, 15.6, 12.6, 12.2, 12.2);
                            // Inner curve down to stem right edge
                            ctx.lineTo(10.8, 12.0);
                            ctx.lineTo(10.8, 20.0);
                            ctx.arcTo(10.8, 21.4, 9.2, 21.4, 1.4);
                            ctx.lineTo(8.3, 21.4);
                            ctx.arcTo(6.9, 21.4, 6.9, 20.0, 1.4);
                            ctx.lineTo(6.9, 10.0);
                            ctx.bezierCurveTo(6.2, 7.8, 6.0, 5.4, 7.5, 4.5);
                            ctx.closePath();
                            ctx.stroke();

                            // Speaker grille dot inside earbud head
                            ctx.beginPath();
                            ctx.ellipse(13.2, 7.0, 2.4, 1.2, 0.2, 0, Math.PI * 2);
                            ctx.fill();

                            ctx.restore();
                        }
                    }

                    // Custom AirPods Pro charging case silhouette
                    Item {
                        visible: bar.modelData.key === "airpods_case"
                        Layout.preferredWidth: BatteryPopoutMetrics.icon
                        Layout.preferredHeight: BatteryPopoutMetrics.icon

                        Rectangle {
                            anchors.centerIn: parent
                            width: BatteryPopoutMetrics.icon - 2
                            height: Math.round((BatteryPopoutMetrics.icon - 2) * 0.78)
                            radius: 4.5
                            color: "transparent"
                            border.width: 1.6
                            border.color: bar.ink

                            // Lid seam
                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.topMargin: Math.round(parent.height * 0.36)
                                height: 1.2
                                color: bar.ink
                            }

                            // Status LED dot
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: Math.round(parent.height * 0.58)
                                width: 2.5
                                height: 2.5
                                radius: 1.25
                                color: bar.ink
                            }
                        }
                    }

                    BatteryLabel {
                        Layout.fillWidth: true
                        text: bar.lastSeenText ? (bar.modelData.name + " · " + bar.lastSeenText) : bar.modelData.name
                        font.pixelSize: BatteryPopoutMetrics.labelFont
                        font.weight: Theme.fontWeightMedium
                        color: bar.ink
                    }

                    StyledText {
                        text: root.percentText(bar.modelData)
                        font.pixelSize: BatteryPopoutMetrics.labelFont
                        font.weight: Theme.fontWeightMedium
                        font.features: {
                            "tnum": 1
                        }
                        color: bar.ink
                    }

                    Rectangle {
                        visible: bar.modelData.charging
                        Layout.preferredWidth: BatteryPopoutMetrics.boltCircle
                        Layout.preferredHeight: BatteryPopoutMetrics.boltCircle
                        radius: width / 2
                        color: bar.accent

                        DIcon {
                            anchors.centerIn: parent
                            name: "bolt"
                            size: Theme.iconSizeSmall
                            filled: true
                            color: Contrast.readableOn(bar.accent, [Theme.surface, Theme.surfaceText])
                        }
                    }
                }
            }
        }
    }
}
