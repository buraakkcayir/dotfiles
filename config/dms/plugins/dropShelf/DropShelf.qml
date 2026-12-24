import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services

PluginComponent {
    id: root

    property bool shelfOpen: false
    property bool dropHovered: false
    property var items: []
    property string toastText: ""

    readonly property int shelfWidth: 360
    readonly property int maxShelfHeight: 460

    function normalizePath(raw) {
        if (!raw)
            return "";
        let s = String(raw).trim();
        if (s.startsWith("file://"))
            s = s.slice(7);
        try {
            s = decodeURIComponent(s);
        } catch (e) {}
        return s;
    }

    function toFileUri(path) {
        if (!path)
            return "";
        if (path.startsWith("file://"))
            return path;
        return "file://" + path.split("/").map(seg => encodeURIComponent(seg)).join("/");
    }

    function fileNameOf(path) {
        if (!path)
            return "";
        const cleaned = path.endsWith("/") ? path.slice(0, -1) : path;
        const idx = cleaned.lastIndexOf("/");
        return idx >= 0 ? cleaned.slice(idx + 1) : cleaned;
    }

    function extOf(name) {
        const idx = name.lastIndexOf(".");
        return idx >= 0 ? name.slice(idx + 1).toLowerCase() : "";
    }

    function isImageFile(path) {
        const ext = extOf(fileNameOf(path));
        return ["png", "jpg", "jpeg", "webp", "gif", "bmp", "svg", "avif"].includes(ext);
    }

    function iconForFile(path) {
        const ext = extOf(fileNameOf(path));
        if (isImageFile(path))
            return "image";
        if (["mp4", "mkv", "mov", "webm", "avi"].includes(ext))
            return "movie";
        if (["mp3", "flac", "wav", "ogg", "m4a", "opus"].includes(ext))
            return "audio_file";
        if (ext === "pdf")
            return "picture_as_pdf";
        if (["zip", "tar", "gz", "xz", "7z", "rar", "zst"].includes(ext))
            return "folder_zip";
        if (["doc", "docx", "odt", "rtf", "txt", "md"].includes(ext))
            return "description";
        if (["xls", "xlsx", "ods", "csv"].includes(ext))
            return "table_chart";
        if (["py", "js", "ts", "qml", "lua", "rs", "go", "c", "cpp", "h", "sh", "json", "toml", "yaml", "yml", "html", "css"].includes(ext))
            return "code";
        return "draft";
    }

    function formatSize(bytes) {
        if (bytes === undefined || bytes === null || bytes < 0 || isNaN(bytes))
            return "";
        if (bytes < 1024)
            return bytes + " B";
        if (bytes < 1024 * 1024)
            return (bytes / 1024).toFixed(1) + " KB";
        if (bytes < 1024 * 1024 * 1024)
            return (bytes / (1024 * 1024)).toFixed(1) + " MB";
        return (bytes / (1024 * 1024 * 1024)).toFixed(2) + " GB";
    }

    function showToast(msg) {
        root.toastText = msg;
        toastTimer.restart();
    }

    function saveItems() {
        try {
            if (typeof PluginService !== "undefined" && PluginService.savePluginData) {
                PluginService.savePluginData("dropShelf", "items", JSON.stringify(root.items));
            }
        } catch (e) {}
    }

    function loadItems() {
        try {
            if (typeof PluginService !== "undefined" && PluginService.loadPluginData) {
                const raw = PluginService.loadPluginData("dropShelf", "items", "[]");
                const parsed = typeof raw === "string" ? JSON.parse(raw) : raw;
                if (Array.isArray(parsed))
                    root.items = parsed;
            }
        } catch (e) {
            root.items = [];
        }
    }

    function addUrls(urls) {
        if (!urls || urls.length === 0)
            return;
        const next = root.items.slice();
        let added = 0;
        const addedPaths = [];

        for (let i = 0; i < urls.length; i++) {
            const p = normalizePath(urls[i]);
            if (!p)
                continue;
            if (next.some(it => it.path === p))
                continue;
            next.unshift({
                path: p,
                uri: toFileUri(p),
                name: fileNameOf(p),
                size: -1,
                isDir: false
            });
            added++;
            addedPaths.push(p);
        }

        if (added > 0) {
            root.items = next;
            saveItems();
            probeSizes(addedPaths);
            showToast(added === 1 ? "Added to shelf" : added + " items added");
        }
    }

    function removeItem(path) {
        root.items = root.items.filter(it => it.path !== path);
        saveItems();
    }

    function clearItems() {
        root.items = [];
        saveItems();
        showToast("Shelf cleared");
    }

    function copyUris(uriList) {
        if (!uriList || uriList.length === 0)
            return;
        const payload = uriList.join("\r\n") + "\r\n";
        copyProc.command = ["sh", "-c", "printf '%s' \"$1\" | wl-copy -t text/uri-list", "--", payload];
        copyProc.running = false;
        copyProc.running = true;
        showToast(uriList.length === 1 ? "File copied" : uriList.length + " files copied");
    }

    function probeSizes(paths) {
        if (!paths || paths.length === 0)
            return;
        statProc.command = ["stat", "-c", "%n\t%F\t%s"].concat(paths);
        statProc.running = false;
        statProc.running = true;
    }

    function toggle() {
        root.shelfOpen = !root.shelfOpen;
    }

    function open() {
        root.shelfOpen = true;
    }

    function close() {
        root.shelfOpen = false;
    }

    Component.onCompleted: {
        loadItems();
    }

    Timer {
        id: toastTimer
        interval: 1800
        repeat: false
        onTriggered: root.toastText = ""
    }

    Process {
        id: copyProc
    }

    Process {
        id: statProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (text || "").trim().split("\n");
                if (lines.length === 0 || (lines.length === 1 && !lines[0]))
                    return;
                const meta = {};
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].split("\t");
                    if (parts.length < 3)
                        continue;
                    meta[parts[0]] = {
                        isDir: parts[1].indexOf("directory") >= 0,
                        size: parseInt(parts[2], 10)
                    };
                }
                const updated = root.items.map(it => {
                    const m = meta[it.path];
                    if (!m)
                        return it;
                    return {
                        path: it.path,
                        uri: it.uri,
                        name: it.name,
                        size: m.size,
                        isDir: m.isDir
                    };
                });
                root.items = updated;
                root.saveItems();
            }
        }
    }

    IpcHandler {
        target: "dropShelf"

        function toggle(): string {
            root.toggle();
            return root.shelfOpen ? "open" : "closed";
        }

        function open(): string {
            root.open();
            return "open";
        }

        function close(): string {
            root.close();
            return "closed";
        }

        function clear(): string {
            root.clearItems();
            return "cleared";
        }

        function status(): string {
            return (root.shelfOpen ? "open" : "closed") + ":" + root.items.length;
        }
    }

    PanelWindow {
        id: shelfWindow
        visible: root.shelfOpen || slideContainer.opacity > 0.01
        color: "transparent"

        WlrLayershell.namespace: "dms:drop-shelf"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusiveZone: 0
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
        }

        implicitWidth: root.shelfWidth + Theme.spacingL
        implicitHeight: Math.min(root.maxShelfHeight, Math.max(210, cardColumn.implicitHeight + Theme.spacingL * 2))

        margins {
            top: 14
        }

        Item {
            id: slideContainer
            anchors.fill: parent
            opacity: root.shelfOpen ? 1 : 0
            transform: Translate {
                y: root.shelfOpen ? 0 : -36
                Behavior on y {
                    NumberAnimation {
                        duration: 240
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                id: card
                anchors.fill: parent
                anchors.margins: 6
                radius: Theme.cornerRadius * 1.4
                color: Theme.withAlpha(Theme.hostSurface, 0.96)
                border.width: root.dropHovered ? 2 : 1
                border.color: root.dropHovered ? Theme.primary : Theme.withAlpha(Theme.outline, 0.25)

                Behavior on border.color {
                    ColorAnimation { duration: 140 }
                }

                ElevationShadow {
                    anchors.fill: parent
                    z: -1
                    level: Theme.elevationLevel2
                    fallbackOffset: 6
                    targetRadius: card.radius
                    targetColor: card.color
                    shadowOpacity: 0.35
                    shadowEnabled: Theme.elevationEnabled
                }

                DropArea {
                    id: dropArea
                    anchors.fill: parent
                    keys: ["text/uri-list", "text/plain"]

                    onEntered: drag => {
                        if (drag.hasUrls || drag.hasText) {
                            root.dropHovered = true;
                            drag.acceptProposedAction();
                        }
                    }

                    onExited: {
                        root.dropHovered = false;
                    }

                    onDropped: drop => {
                        root.dropHovered = false;
                        if (drop.hasUrls && drop.urls && drop.urls.length > 0) {
                            root.addUrls(drop.urls);
                            drop.acceptProposedAction();
                        } else if (drop.hasText && drop.text) {
                            const lines = drop.text.split(/\r?\n/).map(l => l.trim()).filter(l => l.startsWith("/") || l.startsWith("file://"));
                            if (lines.length > 0) {
                                root.addUrls(lines);
                                drop.acceptProposedAction();
                            }
                        }
                    }
                }

                ColumnLayout {
                    id: cardColumn
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingS

                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingS

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 14
                            color: Theme.withAlpha(Theme.primary, 0.16)

                            DIcon {
                                anchors.centerIn: parent
                                name: "move_to_inbox"
                                size: 16
                                color: Theme.primary
                            }
                        }

                        StyledText {
                            text: "Drop Shelf"
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Theme.fontWeightBold
                            color: Theme.surfaceText
                        }

                        Rectangle {
                            visible: root.items.length > 0
                            width: Math.max(20, countText.contentWidth + 10)
                            height: 18
                            radius: 9
                            color: Theme.withAlpha(Theme.primary, 0.2)

                            StyledText {
                                id: countText
                                anchors.centerIn: parent
                                text: root.items.length
                                font.pixelSize: Theme.fontSizeSmall - 1
                                font.weight: Theme.fontWeightBold
                                color: Theme.primary
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            visible: root.items.length > 1
                            width: 26
                            height: 26
                            radius: 13
                            color: copyAllMouse.containsMouse ? Theme.surfaceHover : "transparent"

                            DIcon {
                                anchors.centerIn: parent
                                name: "content_copy"
                                size: 15
                                color: Theme.surfaceVariantText
                            }

                            MouseArea {
                                id: copyAllMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.copyUris(root.items.map(it => it.uri))
                            }
                        }

                        Rectangle {
                            visible: root.items.length > 0
                            width: 26
                            height: 26
                            radius: 13
                            color: clearMouse.containsMouse ? Theme.withAlpha(Theme.error, 0.18) : "transparent"

                            DIcon {
                                anchors.centerIn: parent
                                name: "delete_sweep"
                                size: 16
                                color: clearMouse.containsMouse ? Theme.error : Theme.surfaceVariantText
                            }

                            MouseArea {
                                id: clearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.clearItems()
                            }
                        }

                        Rectangle {
                            width: 26
                            height: 26
                            radius: 13
                            color: closeMouse.containsMouse ? Theme.surfaceHover : "transparent"

                            DIcon {
                                anchors.centerIn: parent
                                name: "close"
                                size: 16
                                color: Theme.surfaceVariantText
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

                    // Empty Drop Zone
                    Rectangle {
                        visible: root.items.length === 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: 132
                        radius: Theme.cornerRadius
                        color: root.dropHovered ? Theme.withAlpha(Theme.primary, 0.14) : Theme.withAlpha(Theme.surfaceContainerHigh, 0.55)
                        border.width: 1
                        border.color: root.dropHovered ? Theme.primary : Theme.withAlpha(Theme.outline, 0.28)

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Theme.spacingXS

                            DIcon {
                                Layout.alignment: Qt.AlignHCenter
                                name: root.dropHovered ? "file_download" : "upload_file"
                                size: 28
                                color: root.dropHovered ? Theme.primary : Theme.surfaceVariantText
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.dropHovered ? "Release to add" : "Drop files here"
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Theme.fontWeightMedium
                                color: root.dropHovered ? Theme.primary : Theme.surfaceText
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Drag out anytime or click copy"
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }

                    // File list
                    ListView {
                        id: fileList
                        visible: root.items.length > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(390, root.items.length * 60 + Math.max(0, root.items.length - 1) * 6)
                        spacing: 6
                        clip: true
                        model: root.items

                        delegate: Rectangle {
                            id: fileCard
                            required property var modelData
                            required property int index

                            width: fileList.width
                            height: 58
                            radius: Theme.cornerRadius
                            color: rowMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.withAlpha(Theme.surfaceContainerHigh, 0.85)
                            border.width: 1
                            border.color: Theme.withAlpha(Theme.outline, 0.16)

                            Drag.active: rowMouse.drag.active
                            Drag.dragType: Drag.Automatic
                            Drag.supportedActions: Qt.CopyAction
                            Drag.mimeData: ({
                                "text/uri-list": fileCard.modelData.uri + "\r\n",
                                "text/plain": fileCard.modelData.path
                            })

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.OpenHandCursor
                                drag.target: dragGhost
                                drag.threshold: 6
                                onPressed: {
                                    dragGhost.x = 0;
                                    dragGhost.y = 0;
                                }
                                onReleased: {
                                    dragGhost.x = 0;
                                    dragGhost.y = 0;
                                }
                            }

                            Item {
                                id: dragGhost
                                width: 1
                                height: 1
                                visible: false
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spacingS
                                anchors.rightMargin: Theme.spacingXS
                                spacing: Theme.spacingS

                                // Thumbnail / Icon
                                Rectangle {
                                    width: 40
                                    height: 40
                                    radius: 8
                                    clip: true
                                    color: Theme.withAlpha(Theme.primary, 0.12)

                                    Image {
                                        anchors.fill: parent
                                        visible: !fileCard.modelData.isDir && root.isImageFile(fileCard.modelData.path)
                                        source: visible ? fileCard.modelData.uri : ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize.width: 80
                                        sourceSize.height: 80
                                    }

                                    DIcon {
                                        anchors.centerIn: parent
                                        visible: fileCard.modelData.isDir || !root.isImageFile(fileCard.modelData.path)
                                        name: fileCard.modelData.isDir ? "folder" : root.iconForFile(fileCard.modelData.path)
                                        size: 20
                                        color: Theme.primary
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: fileCard.modelData.name
                                        elide: Text.ElideMiddle
                                        font.pixelSize: Theme.fontSizeSmall + 1
                                        font.weight: Theme.fontWeightMedium
                                        color: Theme.surfaceText
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: fileCard.modelData.isDir ? "Folder" : (fileCard.modelData.size >= 0 ? root.formatSize(fileCard.modelData.size) : "File")
                                        elide: Text.ElideRight
                                        font.pixelSize: Theme.fontSizeSmall - 1
                                        color: Theme.surfaceVariantText
                                    }
                                }

                                Rectangle {
                                    width: 26
                                    height: 26
                                    radius: 13
                                    color: copyBtnMouse.containsMouse ? Theme.withAlpha(Theme.primary, 0.2) : "transparent"

                                    DIcon {
                                        anchors.centerIn: parent
                                        name: "content_copy"
                                        size: 14
                                        color: copyBtnMouse.containsMouse ? Theme.primary : Theme.surfaceVariantText
                                    }

                                    MouseArea {
                                        id: copyBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.copyUris([fileCard.modelData.uri])
                                    }
                                }

                                Rectangle {
                                    width: 26
                                    height: 26
                                    radius: 13
                                    color: removeBtnMouse.containsMouse ? Theme.withAlpha(Theme.error, 0.18) : "transparent"

                                    DIcon {
                                        anchors.centerIn: parent
                                        name: "close"
                                        size: 14
                                        color: removeBtnMouse.containsMouse ? Theme.error : Theme.surfaceVariantText
                                    }

                                    MouseArea {
                                        id: removeBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.removeItem(fileCard.modelData.path)
                                    }
                                }
                            }
                        }
                    }

                    // Toast hint
                    Rectangle {
                        visible: root.toastText !== ""
                        Layout.fillWidth: true
                        height: 24
                        radius: 12
                        color: Theme.withAlpha(Theme.primary, 0.16)

                        StyledText {
                            anchors.centerIn: parent
                            text: root.toastText
                            font.pixelSize: Theme.fontSizeSmall - 1
                            font.weight: Theme.fontWeightMedium
                            color: Theme.primary
                        }
                    }
                }
            }
        }
    }
}
