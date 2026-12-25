import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

ShellRoot {
    id: root

    property string wpDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    property string currentWpFile: Quickshell.env("HOME") + "/.cache/current_wallpaper"
    property string setScript: Quickshell.env("HOME") + "/.local/bin/wallpaper-set"

    property color dimColor: "#131318"
    property color foreground: "#e4e1e9"
    property color selectedBorder: "#c2c1ff"
    property color unselectedBorder: "#47464f"

    // Birebir Omarchy ImagePicker.qml ölçüleri
    property int expandedWidth: 768
    property int expandedHeight: 475
    property int sliceWidth: 108
    property int sliceHeight: 432
    property int sliceSpacing: -30
    property int skewOffset: 28

    property var allItems: []
    property var filteredItems: []
    property int selectedIndex: 0
    property string filterText: ""
    property string currentWp: ""

    function labelFor(path) {
        var rel = path.indexOf(wpDir + "/") === 0 ? path.slice(wpDir.length + 1) : path
        var dot = rel.lastIndexOf(".")
        if (dot > 0) rel = rel.slice(0, dot)
        return rel.replace(/[-_]/g, " ")
    }

    function applyFilter() {
        var q = filterText.trim().toLowerCase()
        var out = []
        for (var i = 0; i < allItems.length; i++) {
            var it = allItems[i]
            if (!q || it.label.toLowerCase().indexOf(q) !== -1) {
                out.push(it)
            }
        }
        filteredItems = out
        if (selectedIndex >= filteredItems.length) selectedIndex = Math.max(0, filteredItems.length - 1)
    }

    function moveSelection(delta) {
        var n = filteredItems.length
        if (n === 0) return
        selectedIndex = (selectedIndex + delta + n) % n
    }

    function applySelected() {
        if (filteredItems.length === 0) { Qt.quit(); return }
        var target = filteredItems[selectedIndex].path
        applyProc.command = ["bash", "-c", "nohup " + JSON.stringify(setScript) + " " + JSON.stringify(target) + " >/dev/null 2>&1 &"]
        applyProc.running = true
    }

    Process {
        id: applyProc
        onExited: Qt.quit()
    }

    // Matugen renklerini oku
    Process {
        id: colorProc
        command: ["cat", Quickshell.env("HOME") + "/.config/quickshell/theme-picker/colors.json"]
        running: true
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    var c = JSON.parse(String(text || "{}"))
                    if (c.background) root.dimColor = c.background
                    if (c.text) root.foreground = c.text
                    if (c.selectedBorder) root.selectedBorder = c.selectedBorder
                    if (c.unselectedBorder) root.unselectedBorder = c.unselectedBorder
                } catch (e) {}
            }
        }
    }

    // Mevcut duvar kağıdını ve listeyi tara
    Process {
        id: scanProc
        command: [Quickshell.env("HOME") + "/.config/quickshell/theme-picker/list.sh"]
        running: true
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var lines = String(text || "").split("\n")
                var items = []
                var cur = ""
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim()
                    if (!line) continue
                    if (line.indexOf("CUR\t") === 0) {
                        cur = line.slice(4)
                        continue
                    }
                    items.push({ path: line, label: root.labelFor(line) })
                }
                root.currentWp = cur
                root.allItems = items
                root.filteredItems = items
                for (var j = 0; j < items.length; j++) {
                    if (items[j].path === cur) { root.selectedIndex = j; break }
                }
            }
        }
    }

    PanelWindow {
        id: panel
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "omarchy-theme-picker"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // Dışarı tıklayınca kapat
        MouseArea {
            anchors.fill: parent
            onClicked: Qt.quit()
            onWheel: function(wheel) {
                if (wheel.angleDelta.y > 0 || wheel.angleDelta.x > 0) root.moveSelection(-1)
                else if (wheel.angleDelta.y < 0 || wheel.angleDelta.x < 0) root.moveSelection(1)
            }
        }

        Item {
            id: card
            width: Math.min(parent.width - 80, root.expandedWidth + 13 * (root.sliceWidth + root.sliceSpacing) + 40)
            height: root.expandedHeight + 130
            anchors.centerIn: parent

            Item {
                id: carousel
                anchors.top: parent.top
                anchors.topMargin: 24
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.expandedWidth + 13 * (root.sliceWidth + root.sliceSpacing)
                height: root.expandedHeight
                focus: true

                readonly property real itemStep: root.sliceWidth + root.sliceSpacing
                readonly property real previewX: (width - root.expandedWidth) / 2
                readonly property int radius: Math.max(2, Math.min(8, Math.ceil((panel.width - root.expandedWidth) / (2 * itemStep)) + 1))

                Component.onCompleted: forceActiveFocus()

                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        if (root.filterText.length > 0) {
                            root.filterText = ""
                            root.applyFilter()
                        } else {
                            Qt.quit()
                        }
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.applySelected()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                        root.moveSelection(-1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                        root.moveSelection(1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Backspace) {
                        if (root.filterText.length > 0) {
                            root.filterText = root.filterText.slice(0, -1)
                            root.applyFilter()
                        }
                        event.accepted = true
                    } else if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                        root.filterText += event.text
                        root.applyFilter()
                        event.accepted = true
                    }
                }

                // Görünen dilim listesi (seçili + sağ/sol komşular)
                Repeater {
                    model: {
                        var n = root.filteredItems.length
                        if (n === 0) return []
                        var r = Math.min(carousel.radius, Math.floor((n - 1) / 2))
                        var arr = []
                        var seen = {}
                        for (var rel = -r; rel <= r; rel++) {
                            var idx = (root.selectedIndex + rel + n) % n
                            if (seen[idx]) continue
                            seen[idx] = true
                            arr.push({ imageIndex: idx, relativeIndex: rel, path: root.filteredItems[idx].path })
                        }
                        return arr
                    }

                    delegate: Item {
                        id: slice
                        required property var modelData
                        readonly property int imageIndex: modelData.imageIndex
                        readonly property int relativeIndex: modelData.relativeIndex
                        readonly property bool selected: relativeIndex === 0

                        x: selected
                            ? carousel.previewX
                            : (relativeIndex < 0
                                ? carousel.previewX + relativeIndex * carousel.itemStep
                                : carousel.previewX + root.expandedWidth + root.sliceSpacing + (relativeIndex - 1) * carousel.itemStep)
                        width: selected ? root.expandedWidth : root.sliceWidth
                        height: selected ? root.expandedHeight : root.sliceHeight
                        y: selected ? 0 : (root.expandedHeight - root.sliceHeight) / 2
                        z: selected ? 100 : 50 - Math.min(Math.abs(relativeIndex), 40)

                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        readonly property real sk: root.skewOffset
                        readonly property real topLeft: sk
                        readonly property real topRight: width
                        readonly property real bottomRight: width - sk
                        readonly property real bottomLeft: 0

                        Item {
                            id: maskShape
                            anchors.fill: parent
                            visible: false
                            layer.enabled: true

                            Shape {
                                anchors.fill: parent
                                antialiasing: true
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    fillColor: "white"
                                    strokeColor: "transparent"
                                    startX: slice.topLeft; startY: 0
                                    PathLine { x: slice.topRight; y: 0 }
                                    PathLine { x: slice.bottomRight; y: slice.height }
                                    PathLine { x: slice.bottomLeft; y: slice.height }
                                    PathLine { x: slice.topLeft; y: 0 }
                                }
                            }
                        }

                        Item {
                            anchors.fill: parent
                            layer.enabled: true
                            layer.smooth: true
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: maskShape
                                maskThresholdMin: 0.3
                                maskSpreadAtMin: 0.3
                            }

                            Rectangle { anchors.fill: parent; color: root.dimColor }

                            Image {
                                anchors.fill: parent
                                source: "file://" + encodeURI(slice.modelData.path)
                                sourceSize.width: root.expandedWidth
                                sourceSize.height: root.expandedHeight
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                smooth: true
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: Qt.rgba(root.dimColor.r, root.dimColor.g, root.dimColor.b, slice.selected ? 0.0 : 0.42)
                            }
                        }

                        Shape {
                            anchors.fill: parent
                            antialiasing: true
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: slice.selected ? root.selectedBorder : root.unselectedBorder
                                strokeWidth: slice.selected ? 3 : 1
                                startX: slice.topLeft; startY: 0
                                PathLine { x: slice.topRight; y: 0 }
                                PathLine { x: slice.bottomRight; y: slice.height }
                                PathLine { x: slice.bottomLeft; y: slice.height }
                                PathLine { x: slice.topLeft; y: 0 }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: slice.selected ? root.applySelected() : (root.selectedIndex = slice.imageIndex)
                        }
                    }
                }
            }

            // Alt başlık (seçili tema / duvar kağıdı adı)
            Text {
                id: selectedLabel
                anchors.top: carousel.bottom
                anchors.topMargin: 18
                anchors.horizontalCenter: carousel.horizontalCenter
                width: root.expandedWidth
                text: root.filteredItems.length > 0 ? root.filteredItems[root.selectedIndex].label : "No matches"
                color: root.foreground
                style: Text.Outline
                styleColor: Qt.rgba(root.dimColor.r, root.dimColor.g, root.dimColor.b, 0.8)
                font.family: "Google Sans Flex"
                font.pixelSize: 22
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            // Canlı filtre metni
            Text {
                visible: root.filterText.length > 0
                anchors.top: selectedLabel.bottom
                anchors.topMargin: 6
                anchors.horizontalCenter: carousel.horizontalCenter
                width: root.expandedWidth
                text: "🔍 " + root.filterText
                color: root.selectedBorder
                style: Text.Outline
                styleColor: Qt.rgba(root.dimColor.r, root.dimColor.g, root.dimColor.b, 0.8)
                font.family: "Google Sans Flex"
                font.pixelSize: 15
                horizontalAlignment: Text.AlignHCenter
            }

            // Sağ alt: Random & Advanced (Wallpaper Hub)
            Row {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 28
                anchors.bottomMargin: 28
                spacing: 10

                Rectangle {
                    height: 38
                    width: randTxt.implicitWidth + 30
                    radius: randArea.pressed ? 10 : 19
                    color: randArea.containsMouse ? Qt.rgba(root.selectedBorder.r, root.selectedBorder.g, root.selectedBorder.b, 0.28) : Qt.rgba(root.dimColor.r, root.dimColor.g, root.dimColor.b, 0.82)
                    border.width: 1
                    border.color: Qt.rgba(root.selectedBorder.r, root.selectedBorder.g, root.selectedBorder.b, randArea.containsMouse ? 0.9 : 0.4)
                    scale: randArea.pressed ? 0.95 : (randArea.containsMouse ? 1.03 : 1.0)

                    Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    Text {
                        id: randTxt
                        anchors.centerIn: parent
                        text: "󰒝  Random"
                        color: root.foreground
                        font.family: "Google Sans Flex"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: randArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["sh", "-c", "dms ipc call wallpaperHub random"]);
                            Qt.quit();
                        }
                    }
                }

                Rectangle {
                    height: 38
                    width: advTxt.implicitWidth + 30
                    radius: advArea.pressed ? 10 : 19
                    color: advArea.containsMouse ? root.selectedBorder : Qt.rgba(root.selectedBorder.r, root.selectedBorder.g, root.selectedBorder.b, 0.22)
                    border.width: 1
                    border.color: root.selectedBorder
                    scale: advArea.pressed ? 0.95 : (advArea.containsMouse ? 1.03 : 1.0)

                    Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    Text {
                        id: advTxt
                        anchors.centerIn: parent
                        text: "󰒓  Advanced"
                        color: advArea.containsMouse ? root.dimColor : root.foreground
                        font.family: "Google Sans Flex"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: advArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["sh", "-c", "dms ipc call wallpaperHub open"]);
                            Qt.quit();
                        }
                    }
                }
            }
        }
    }
}
