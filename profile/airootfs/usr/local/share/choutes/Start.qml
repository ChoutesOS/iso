// Start page of the Choutes Project installer: the first step, in the frame of the installer
// (the same sidebar, colours, and bottom bar as branding/choutesos of the installer).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

ApplicationWindow {
    id: win
    visible: true
    visibility: Window.FullScreen
    color: "#1A1922"
    title: "Choutes Project"
    font.family: "Inter"
    font.pixelSize: 14

    readonly property color ink: "#EEECF6"
    readonly property color soft: "#B4AFC8"
    readonly property color muted: "#8C86A3"
    readonly property color rule: "#2A2738"
    readonly property color surface: "#1E1C29"
    readonly property color control: "#232030"
    readonly property color controlLine: "#3E3954"
    readonly property color accent: "#6A2DEB"
    readonly property color accentLight: "#9660F8"
    readonly property color good: "#4ADE80"
    readonly property color warn: "#F2B84B"
    readonly property color bad: "#FF8A8A"
    readonly property real u: Math.max(0.9, Math.min(1.6, Math.min(width / 1280, height / 800)))

    property bool splash: showSplash
    property string view: "home"          // home, wifi
    property var st: ({})
    property var nets: []
    property var missing: []
    property bool scanning: false
    property bool busy: false
    property string ssid: ""
    property bool ssidSecure: false
    property string wifiError: ""
    property string toolError: ""
    property bool powerOpen: false

    readonly property var steps: ["Start", "Welcome", "Location", "Keyboard", "Partitions", "Summary", "Install", "Finish"]

    function icon(body, stroke) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="48" height="48" fill="none" stroke="' + stroke +
            '" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">' + body + '</svg>')
    }
    readonly property string iWifi: '<path d="M2.5 9a15 15 0 0119 0M6 12.5a10 10 0 0112 0M9.2 16a5 5 0 015.6 0"/>'
    readonly property string iDisk: '<circle cx="12" cy="12" r="9"/><path d="M12 3v9l6.4 6.4"/>'
    readonly property string iGlobe: '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c2.8 3 2.8 15 0 18M12 3c-2.8 3-2.8 15 0 18"/>'
    readonly property string iPower: '<path d="M12 3v8"/><path d="M6.3 7.2a8 8 0 1011.4 0"/>'
    readonly property string iNext: '<path d="M9 6l6 6-6 6"/>'
    readonly property string iBack: '<path d="M15 6l-6 6 6 6"/>'

    // ---------------------------------------------------------------- controls
    component Button2: Rectangle {
        id: b
        property string label
        property bool primary: false
        property string glyph: ""
        signal activated()
        implicitWidth: Math.max(84 * win.u, row.implicitWidth + 32 * win.u)
        implicitHeight: (primary ? 34 : 32) * win.u
        radius: 7 * win.u
        opacity: enabled ? 1 : 0.45
        color: primary ? (area.pressed ? "#5520C4" : (area.containsMouse ? "#7A40F2" : win.accent))
                       : (area.pressed ? "#3A2A66" : (area.containsMouse ? "#2E2A3D" : win.control))
        border.width: primary ? 0 : 1
        border.color: area.containsMouse ? win.accentLight : win.controlLine
        Behavior on color { ColorAnimation { duration: 100 } }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6 * win.u
            Text { anchors.verticalCenter: parent.verticalCenter; text: b.label; color: win.ink; font.family: "Inter"; font.pixelSize: 13 * win.u; font.weight: b.primary ? Font.DemiBold : Font.Normal }
            Image { visible: b.glyph !== ""; anchors.verticalCenter: parent.verticalCenter; source: b.glyph !== "" ? win.icon(b.glyph, "#FFFFFF") : ""; sourceSize.width: 14 * win.u; sourceSize.height: 14 * win.u }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; enabled: b.enabled; cursorShape: Qt.PointingHandCursor; onClicked: b.activated() }
    }

    component SettingRow: Item {
        id: sr
        property string glyph
        property string title
        property string text
        property bool first: false
        default property alias trailing: slot.data
        Layout.fillWidth: true
        implicitHeight: 68 * win.u
        Rectangle { visible: !sr.first; width: parent.width; height: 1; color: win.rule }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18 * win.u; anchors.rightMargin: 18 * win.u
            spacing: 16 * win.u
            Rectangle {
                Layout.preferredWidth: 36 * win.u; Layout.preferredHeight: 36 * win.u
                radius: 9 * win.u; color: "#262336"
                Image { anchors.centerIn: parent; source: win.icon(sr.glyph, "#CFCBE0"); sourceSize.width: 18 * win.u; sourceSize.height: 18 * win.u }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3 * win.u
                Text { text: sr.title; color: win.ink; font.family: "Inter"; font.pixelSize: 14.5 * win.u; font.weight: Font.DemiBold }
                Text { text: sr.text; color: "#9A94B2"; font.family: "Inter"; font.pixelSize: 13 * win.u; elide: Text.ElideRight; Layout.fillWidth: true }
            }
            RowLayout { id: slot; spacing: 12 * win.u }
        }
    }

    // ---------------------------------------------------------------- sidebar
    Rectangle {
        id: sidebar
        width: Math.round(232 * win.u)
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        clip: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#120D20" }
            GradientStop { position: 1.0; color: "#0B0912" }
        }
        // Contour lines of the Choutes Project wallpaper, very faint.
        Image {
            anchors.left: parent.left; anchors.bottom: parent.bottom
            width: parent.width; height: 300 * win.u
            sourceSize.width: 232; sourceSize.height: 300
            source: "data:image/svg+xml;utf8," + encodeURIComponent(
                '<svg xmlns="http://www.w3.org/2000/svg" width="232" height="300" fill="none" stroke="#9660F8" stroke-width="1">' +
                [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (i) {
                    var y = 30 + i * 22
                    return '<path stroke-opacity="' + (0.05 + 0.012 * i).toFixed(3) + '" d="M-20 ' + y + ' C60 ' + (y - 40) + ' 120 ' + (y + 30) + ' 200 ' + (y - 10) + ' S300 ' + (y + 20) + ' 340 ' + (y - 30) + '"/>'
                }).join("") + '</svg>')
        }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: "#241F35" }

        Image {
            id: wordmark
            x: 22 * win.u; y: 26 * win.u
            width: 138 * win.u
            fillMode: Image.PreserveAspectFit
            source: "file:///usr/share/choutesos/logo/choutes-project-lockup-white-1000.png"
            sourceSize.width: 276 * win.u
            smooth: true; mipmap: true
        }
        Text {
            x: 22 * win.u
            anchors.top: wordmark.bottom; anchors.topMargin: 10 * win.u
            text: "INSTALLER"
            color: "#8F7CCB"
            font.family: "Inter"; font.pixelSize: 10.5 * win.u; font.weight: Font.Bold; font.letterSpacing: 2.6
        }
        Column {
            x: 12 * win.u
            y: 118 * win.u
            width: parent.width - 24 * win.u
            Repeater {
                model: win.steps
                delegate: Rectangle {
                    width: parent.width; height: 40 * win.u; radius: 8 * win.u
                    color: index === 0 ? "#241B45" : "transparent"
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12 * win.u
                        spacing: 12 * win.u
                        Rectangle {
                            width: 22 * win.u; height: width; radius: width / 2
                            color: index === 0 ? win.accent : "transparent"
                            border.width: index === 0 ? 0 : 1.5
                            border.color: win.controlLine
                            Text { anchors.centerIn: parent; text: String(index + 1); color: index === 0 ? "#FFFFFF" : win.muted; font.family: "Inter"; font.pixelSize: 11 * win.u; font.weight: Font.Bold }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData
                            color: index === 0 ? "#FFFFFF" : "#9A94B2"
                            font.family: "Inter"; font.pixelSize: 13.5 * win.u; font.weight: index === 0 ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
        }
        Text {
            x: 22 * win.u
            anchors.bottom: parent.bottom; anchors.bottomMargin: 20 * win.u
            text: "Choutes Project 5.0"
            color: "#6F6A85"
            font.family: "Inter"; font.pixelSize: 12 * win.u
        }
    }

    // ---------------------------------------------------------------- bottom bar
    Rectangle {
        id: footer
        anchors.left: sidebar.right; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 66 * win.u
        color: "transparent"
        Rectangle { width: parent.width; height: 1; color: "#262433" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 24 * win.u; anchors.rightMargin: 24 * win.u
            spacing: 10 * win.u
            Rectangle {
                implicitWidth: powerRow.implicitWidth + 24 * win.u
                implicitHeight: 32 * win.u
                radius: 7 * win.u
                color: powerArea.containsMouse || win.powerOpen ? win.control : "transparent"
                Row {
                    id: powerRow
                    anchors.centerIn: parent
                    spacing: 8 * win.u
                    Image { anchors.verticalCenter: parent.verticalCenter; source: win.icon(win.iPower, "#B4AFC8"); sourceSize.width: 15 * win.u; sourceSize.height: 15 * win.u }
                    Text { text: "Restart or shut down"; color: win.soft; font.family: "Inter"; font.pixelSize: 13 * win.u }
                }
                MouseArea { id: powerArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.powerOpen = !win.powerOpen }
            }
            Item { Layout.fillWidth: true }
            Button2 { visible: win.view === "wifi"; label: "Back"; onActivated: win.view = "home" }
            Button2 { primary: true; label: "Start"; glyph: win.iNext; onActivated: backend.install() }
        }
    }

    // ---------------------------------------------------------------- content
    Item {
        id: content
        anchors.left: sidebar.right; anchors.right: parent.right
        anchors.top: parent.top; anchors.bottom: footer.top

        // Home
        ColumnLayout {
            visible: win.view === "home"
            x: 72 * win.u; y: 56 * win.u
            width: Math.min(720 * win.u, parent.width - 144 * win.u)
            spacing: 0

            Text { text: "Install Choutes Project"; color: win.ink; font.family: "Inter"; font.pixelSize: 26 * win.u; font.weight: Font.Bold; font.letterSpacing: -0.3 }
            Text {
                Layout.topMargin: 10 * win.u
                Layout.maximumWidth: 560 * win.u
                Layout.fillWidth: true
                text: "The installation takes a few minutes. Your files on other disks stay untouched unless you choose to erase them."
                color: win.soft; wrapMode: Text.WordWrap; lineHeight: 1.3
                font.family: "Inter"; font.pixelSize: 14.5 * win.u
            }
            Text {
                Layout.topMargin: 44 * win.u
                text: "BEFORE YOU START"
                color: win.muted
                font.family: "Inter"; font.pixelSize: 12 * win.u; font.weight: Font.Bold; font.letterSpacing: 1.6
            }
            Rectangle {
                Layout.topMargin: 12 * win.u
                Layout.fillWidth: true
                implicitHeight: rows.implicitHeight
                radius: 12 * win.u
                color: win.surface
                border.color: win.rule
                ColumnLayout {
                    id: rows
                    anchors.left: parent.left; anchors.right: parent.right
                    spacing: 0
                    SettingRow {
                        first: true
                        glyph: win.iWifi
                        title: "Internet"
                        text: win.st.online ? ((win.st.kind === "wifi" ? "Wi-Fi " + win.st.connection : "Wired connection") + ". The newest updates are installed with the system.")
                                            : "Not connected. You can install without it; updates come afterwards."
                        Row {
                            spacing: 8 * win.u
                            Rectangle { width: 8 * win.u; height: width; radius: width / 2; anchors.verticalCenter: parent.verticalCenter; color: win.st.online ? win.good : win.warn }
                            Text { text: win.st.online ? "Connected" : "Offline"; color: win.st.online ? "#7EE2A8" : win.warn; font.family: "Inter"; font.pixelSize: 13 * win.u }
                        }
                        Button2 { visible: win.st.wifi === true || !win.st.online; label: "Wi-Fi"; onActivated: { win.view = "wifi"; win.refresh(true) } }
                    }
                    SettingRow {
                        glyph: win.iDisk
                        title: "Partition Editor"
                        text: "Prepare or resize partitions yourself. Optional."
                        Button2 { label: "Open"; onActivated: win.toolError = backend.open("gparted") }
                    }
                    SettingRow {
                        glyph: win.iGlobe
                        title: "Web Browser"
                        text: "Read a guide on help.choutes.com while you install."
                        Button2 { label: "Open"; onActivated: win.toolError = backend.open("browser") }
                    }
                }
            }
            Text { visible: win.toolError !== ""; Layout.topMargin: 14 * win.u; text: win.toolError; color: win.bad; font.family: "Inter"; font.pixelSize: 13 * win.u }
        }

        // Wi-Fi
        ColumnLayout {
            visible: win.view === "wifi"
            x: 72 * win.u; y: 56 * win.u
            width: Math.min(720 * win.u, parent.width - 144 * win.u)
            height: parent.height - 80 * win.u
            spacing: 0

            Text { text: "Wi-Fi"; color: win.ink; font.family: "Inter"; font.pixelSize: 26 * win.u; font.weight: Font.Bold; font.letterSpacing: -0.3 }
            RowLayout {
                Layout.topMargin: 10 * win.u
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: win.st.wifi ? (win.st.online && win.st.kind === "wifi" ? "Connected to " + win.st.connection + "." : "Choose a network.")
                                      : "No Wi-Fi adapter was found. A network cable works too."
                    color: win.soft; font.family: "Inter"; font.pixelSize: 14.5 * win.u; wrapMode: Text.WordWrap
                }
                Button2 { visible: win.st.wifi === true; enabled: !win.scanning; label: win.scanning ? "Searching…" : "Search again"; onActivated: win.refresh(true) }
            }
            Rectangle {
                visible: win.missing.length > 0
                Layout.topMargin: 16 * win.u
                Layout.fillWidth: true
                implicitHeight: missText.implicitHeight + 24 * win.u
                radius: 10 * win.u; color: "#2A2214"; border.color: "#6B5222"
                Text {
                    id: missText
                    anchors.fill: parent; anchors.margins: 12 * win.u
                    wrapMode: Text.WordWrap; color: "#FFD99A"; font.family: "Inter"; font.pixelSize: 13 * win.u
                    text: "No driver on this installation medium for: " + win.missing.join(", ") + ". Use a network cable or another Wi-Fi adapter; Drivers can add the driver after the installation."
                }
            }
            Rectangle {
                visible: win.st.wifi === true
                Layout.topMargin: 20 * win.u
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.maximumHeight: Math.max(60 * win.u, list.contentHeight + 2)
                radius: 12 * win.u
                color: win.surface
                border.color: win.rule
                clip: true
                ListView {
                    id: list
                    anchors.fill: parent
                    anchors.margins: 1
                    clip: true
                    model: win.nets
                    delegate: Item {
                        id: netItem
                        readonly property int sig: modelData.signal
                        readonly property bool open: win.ssid === modelData.ssid && !modelData.active
                        width: list.width
                        height: (open ? (win.ssidSecure ? 124 : 104) : 52) * win.u
                        Rectangle { visible: index > 0; width: parent.width; height: 1; color: win.rule }
                        Rectangle { anchors.fill: parent; anchors.topMargin: 1; color: netItem.open || niArea.containsMouse ? "#232130" : "transparent" }
                        MouseArea {
                            id: niArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: if (!modelData.active && !netItem.open) { win.ssid = modelData.ssid; win.ssidSecure = modelData.secure; win.wifiError = ""; pass.text = ""; pass.forceActiveFocus() }
                        }
                        RowLayout {
                            x: 18 * win.u; width: parent.width - 36 * win.u; height: 52 * win.u; spacing: 14 * win.u
                            Row {
                                spacing: 2
                                Repeater { model: 4; Item { width: 3; height: 14; Rectangle { width: 3; height: 4 + index * 3; anchors.bottom: parent.bottom; radius: 1; color: netItem.sig > index * 25 ? win.ink : "#3A3650" } } }
                            }
                            Text { text: modelData.ssid; color: win.ink; elide: Text.ElideRight; Layout.fillWidth: true; font.family: "Inter"; font.pixelSize: 14 * win.u; font.weight: modelData.active ? Font.DemiBold : Font.Normal }
                            Text { text: modelData.active ? "Connected" : (modelData.secure ? "Secured" : "Open"); color: modelData.active ? "#7EE2A8" : win.muted; font.family: "Inter"; font.pixelSize: 12.5 * win.u }
                        }
                        RowLayout {
                            visible: netItem.open
                            x: 18 * win.u; y: 56 * win.u; width: parent.width - 36 * win.u; spacing: 10 * win.u
                            TextField {
                                id: pass
                                visible: win.ssidSecure
                                Layout.fillWidth: true; Layout.preferredHeight: 34 * win.u
                                property bool shown: false
                                echoMode: shown ? TextInput.Normal : TextInput.Password
                                placeholderText: "Password"; placeholderTextColor: win.muted; color: win.ink
                                font.family: "Inter"; font.pixelSize: 13.5 * win.u
                                leftPadding: 10 * win.u; rightPadding: 52 * win.u
                                background: Rectangle { radius: 7 * win.u; color: "#15131F"; border.color: pass.activeFocus ? win.accentLight : win.controlLine }
                                Text {
                                    anchors.right: parent.right; anchors.rightMargin: 10 * win.u; anchors.verticalCenter: parent.verticalCenter
                                    text: pass.shown ? "Hide" : "Show"; color: "#B79CFF"; font.family: "Inter"; font.pixelSize: 12 * win.u
                                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: pass.shown = !pass.shown }
                                }
                                Keys.onReturnPressed: if (joinButton.enabled) joinButton.activated()
                            }
                            Item { visible: !win.ssidSecure; Layout.fillWidth: true }
                            Button2 { label: "Cancel"; onActivated: win.ssid = "" }
                            Button2 {
                                id: joinButton
                                primary: true
                                label: win.busy ? "Connecting…" : "Connect"
                                enabled: !win.busy && (!win.ssidSecure || pass.text.length >= 8)
                                onActivated: { win.busy = true; win.wifiError = ""; backend.connect(win.ssid, pass.text) }
                            }
                        }
                        Text {
                            visible: netItem.open && win.wifiError !== ""
                            x: 18 * win.u; y: 96 * win.u
                            text: win.wifiError; color: win.bad; font.family: "Inter"; font.pixelSize: 12.5 * win.u
                        }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }

    // ---------------------------------------------------------------- power menu
    MouseArea { anchors.fill: parent; z: 10; enabled: win.powerOpen; onClicked: win.powerOpen = false }
    Rectangle {
        visible: win.powerOpen
        z: 20
        anchors.left: sidebar.right; anchors.leftMargin: 24 * win.u
        anchors.bottom: footer.top; anchors.bottomMargin: -8 * win.u
        width: 190 * win.u
        height: powerCol.implicitHeight + 12 * win.u
        radius: 9 * win.u
        color: win.control
        border.color: win.controlLine
        Column {
            id: powerCol
            x: 6 * win.u; y: 6 * win.u
            width: parent.width - 12 * win.u
            Repeater {
                model: [{ label: "Restart", action: "reboot" }, { label: "Shut down", action: "poweroff" }]
                delegate: Rectangle {
                    width: powerCol.width; height: 34 * win.u; radius: 6 * win.u
                    color: pmArea.containsMouse ? "#2E2A3D" : "transparent"
                    Text { anchors.verticalCenter: parent.verticalCenter; x: 10 * win.u; text: modelData.label; color: win.ink; font.family: "Inter"; font.pixelSize: 13.5 * win.u }
                    MouseArea { id: pmArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: backend.power(modelData.action) }
                }
            }
        }
    }

    // ---------------------------------------------------------------- splash
    Rectangle {
        anchors.fill: parent
        z: 50
        color: "#0B0912"
        opacity: win.splash ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 350 } }
        Image {
            anchors.centerIn: parent
            source: "file:///usr/share/choutesos/logo/choutes-project-lockup-white-1000.png"
            sourceSize.width: 300 * win.u
            smooth: true; mipmap: true
        }
    }
    Timer { interval: 1500; running: win.splash; onTriggered: win.splash = false }

    function refresh(rescan) {
        st = backend.state()
        if (missing.length === 0) missing = backend.missingDrivers()
        if (st.wifi && !scanning) { scanning = true; backend.scan(rescan) }
    }

    Connections {
        target: backend
        function onScanned(list) { win.nets = list; win.scanning = false }
        function onConnected(error) {
            win.busy = false
            if (error) { win.wifiError = error; return }
            win.ssid = ""
            win.refresh(false)
        }
    }
    Timer { interval: 5000; repeat: true; running: true; onTriggered: win.st = backend.state() }
    Shortcut { sequences: ["Return", "Enter"]; enabled: win.view === "home" && !win.splash; onActivated: backend.install() }
    Shortcut { sequence: "Escape"; onActivated: { win.powerOpen = false; win.view = "home" } }
    Component.onCompleted: st = backend.state()
}
