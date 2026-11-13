// Start screen of the Choutes Project installation medium.
// Colours and controls are the ones of the installer (branding/choutesos of the installer).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

ApplicationWindow {
    id: win
    visible: true
    visibility: Window.FullScreen
    color: "#100E18"
    title: "Choutes Project"
    font.family: "Inter"
    font.pixelSize: 14

    // Installer palette
    readonly property color panel: "#1C1929"
    readonly property color raised: "#232030"
    readonly property color hover: "#2E2A3D"
    readonly property color selected: "#2B2342"
    readonly property color line: "#3A3354"
    readonly property color lineSoft: "#2A2440"
    readonly property color accent: "#9660F8"
    readonly property color accentDeep: "#5B18E5"
    readonly property color text: "#EEECF6"
    readonly property color dim: "#B4AFC8"
    readonly property color faint: "#8C86A3"
    readonly property color danger: "#FF8A8A"

    property bool splash: showSplash
    property int choice: 0
    property var st: ({})
    property var nets: []
    property var missing: []
    property bool scanning: false
    property bool busy: false
    property string selected: ""
    property bool selectedSecure: false
    property string wifiError: ""
    property string toolError: ""

    readonly property var options: [
        { kind: "install", title: "Install Choutes Project", text: "Set up Choutes Project on this computer, next to another system or on its own." },
        { kind: "gparted", title: "Partition Editor", text: "Create, resize, and delete partitions before you install." },
        { kind: "browser", title: "Web Browser", text: "Find help and guides online. A private window: nothing is saved." }
    ]

    // ---------------------------------------------------------------- background
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#17132A" }
            GradientStop { position: 0.55; color: "#100E18" }
            GradientStop { position: 1.0; color: "#0C0B12" }
        }
    }

    // ---------------------------------------------------------------- splash
    Item {
        anchors.fill: parent
        opacity: win.splash ? 1 : 0
        visible: opacity > 0
        z: 50
        Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        Rectangle { anchors.fill: parent; color: "#100E18" }
        Column {
            anchors.centerIn: parent
            spacing: 28
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "file:///usr/share/choutesos/logo/choutes-project-lockup-white-1000.png"
                sourceSize.width: 340
                smooth: true
                mipmap: true
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 180; height: 3; radius: 2
                color: win.lineSoft
                Rectangle {
                    id: bar
                    height: parent.height; radius: 2
                    width: 0
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: win.accentDeep }
                        GradientStop { position: 1; color: win.accent }
                    }
                    NumberAnimation on width { from: 0; to: 180; duration: 1600; easing.type: Easing.InOutQuad; running: win.splash }
                }
            }
        }
    }
    Timer { interval: 1800; running: win.splash; onTriggered: { win.splash = false } }

    // ---------------------------------------------------------------- top bar
    Rectangle {
        id: topbar
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        height: 44
        color: "#0E0C15"
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.lineSoft }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18; anchors.rightMargin: 12
            spacing: 10
            Image {
                source: "file:///usr/share/icons/hicolor/scalable/apps/choutesos.svg"
                sourceSize.width: 20; sourceSize.height: 20
                Layout.preferredWidth: 20; Layout.preferredHeight: 20
            }
            Label { text: "Choutes Project 5.0"; color: win.text; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }

            BarButton {
                id: netButton
                text: win.st.online ? (win.st.kind === "wifi" ? win.st.connection : "Wired connection") : "Not connected"
                dot: win.st.online ? "#58D68D" : "#F2B84B"
                onClicked: { wifiPanel.visible = !wifiPanel.visible; powerMenu.visible = false; if (wifiPanel.visible) win.refresh(true) }
            }
            BarButton {
                text: "Power"
                onClicked: { powerMenu.visible = !powerMenu.visible; wifiPanel.visible = false }
            }
        }
    }

    component BarButton: Rectangle {
        id: bb
        property alias text: label.text
        property color dot: "transparent"
        signal clicked()
        implicitWidth: row.implicitWidth + 24
        implicitHeight: 30
        radius: 6
        color: bbArea.containsMouse ? win.hover : "transparent"
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Rectangle { visible: bb.dot !== "transparent"; width: 8; height: 8; radius: 4; color: bb.dot; anchors.verticalCenter: parent.verticalCenter }
            Label { id: label; color: win.text; font.pixelSize: 13 }
        }
        MouseArea { id: bbArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bb.clicked() }
    }

    component NavButton: Rectangle {
        id: nb
        property string label
        property bool primary: false
        signal activated()
        implicitWidth: Math.max(110, t.implicitWidth + 32)
        implicitHeight: 34
        radius: 6
        opacity: enabled ? 1 : 0.45
        color: nbArea.pressed ? "#3A2A66" : (nbArea.containsMouse ? win.hover : (primary ? win.selected : win.raised))
        border.width: 1
        border.color: primary || nbArea.containsMouse ? win.accent : "#3E3954"
        Behavior on color { ColorAnimation { duration: 100 } }
        Text { id: t; anchors.centerIn: parent; text: nb.label; color: win.text; font.family: "Inter"; font.pixelSize: 13; font.weight: nb.primary ? Font.DemiBold : Font.Normal }
        MouseArea { id: nbArea; anchors.fill: parent; hoverEnabled: true; enabled: nb.enabled; cursorShape: Qt.PointingHandCursor; onClicked: nb.activated() }
    }

    // ---------------------------------------------------------------- main panel
    Rectangle {
        id: card
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 22
        width: Math.min(680, win.width - 48)
        height: column.implicitHeight + 56
        radius: 12
        color: win.panel
        border.color: win.lineSoft
        opacity: win.splash ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 450 } }

        ColumnLayout {
            id: column
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 28
            spacing: 6

            Label { text: "Welcome"; color: win.text; font.pixelSize: 24; font.weight: Font.Bold }
            Label { text: "Choose what you want to do."; color: win.dim; Layout.bottomMargin: 14 }

            Repeater {
                model: win.options
                delegate: Rectangle {
                    id: opt
                    Layout.fillWidth: true
                    implicitHeight: 74
                    radius: 8
                    readonly property bool current: win.choice === index
                    color: current ? win.selected : (optArea.containsMouse ? win.hover : "transparent")
                    border.width: 1
                    border.color: current ? win.accent : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 16
                        spacing: 16
                        Rectangle {
                            Layout.preferredWidth: 44; Layout.preferredHeight: 44
                            radius: 10
                            color: win.raised
                            border.color: win.lineSoft
                            Image {
                                id: appIcon
                                anchors.centerIn: parent
                                source: backend.icon(modelData.kind)
                                sourceSize.width: 30; sourceSize.height: 30
                                visible: status === Image.Ready
                            }
                            Label {
                                anchors.centerIn: parent
                                visible: !appIcon.visible
                                text: modelData.title.charAt(0)
                                color: win.accent; font.pixelSize: 18; font.weight: Font.Bold
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            Label { text: modelData.title; color: win.text; font.pixelSize: 15; font.weight: Font.DemiBold }
                            Label { text: modelData.text; color: win.dim; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        }
                    }
                    MouseArea {
                        id: optArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.choice = index
                        onDoubleClicked: { win.choice = index; win.go() }
                    }
                }
            }

            // Internet notice when there is no connection
            Rectangle {
                visible: !win.st.online && !win.splash
                Layout.fillWidth: true
                Layout.topMargin: 12
                implicitHeight: notice.implicitHeight + 24
                radius: 8
                color: "#221D33"
                border.color: win.lineSoft
                RowLayout {
                    id: notice
                    anchors.fill: parent; anchors.margins: 12
                    spacing: 12
                    Rectangle { width: 8; height: 8; radius: 4; color: "#F2B84B" }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: win.dim
                        text: "Not connected to the internet. Choutes Project installs without it; the newest updates then come after the installation."
                    }
                    NavButton { label: "Connect"; onActivated: { wifiPanel.visible = true; win.refresh(true) } }
                }
            }

            Label { visible: win.toolError !== ""; text: win.toolError; color: win.danger; Layout.topMargin: 8 }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 18
                Item { Layout.fillWidth: true }
                NavButton {
                    primary: true
                    label: win.choice === 0 ? "Continue" : "Open"
                    onActivated: win.go()
                }
            }
        }
    }

    // ---------------------------------------------------------------- power menu
    Rectangle {
        id: powerMenu
        visible: false
        z: 20
        anchors.top: topbar.bottom; anchors.topMargin: 6
        anchors.right: parent.right; anchors.rightMargin: 12
        width: 200
        height: powerCol.implicitHeight + 12
        radius: 8
        color: win.panel
        border.color: win.line
        Column {
            id: powerCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 6
            Repeater {
                model: [{ label: "Restart", action: "reboot" }, { label: "Shut Down", action: "poweroff" }]
                delegate: Rectangle {
                    width: powerCol.width; height: 34; radius: 6
                    color: pmArea.containsMouse ? win.selected : "transparent"
                    Label { anchors.verticalCenter: parent.verticalCenter; x: 12; text: modelData.label; color: win.text }
                    MouseArea { id: pmArea; anchors.fill: parent; hoverEnabled: true; onClicked: backend.power(modelData.action) }
                }
            }
        }
    }

    // ---------------------------------------------------------------- Wi-Fi panel
    Rectangle {
        id: wifiPanel
        visible: false
        z: 20
        anchors.top: topbar.bottom; anchors.topMargin: 6
        anchors.right: parent.right; anchors.rightMargin: 12
        width: 360
        height: Math.min(win.height - 80, wifiCol.implicitHeight + 28)
        radius: 10
        color: win.panel
        border.color: win.line
        clip: true

        ColumnLayout {
            id: wifiCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 14
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Label { text: "Internet"; color: win.text; font.pixelSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true }
                Label {
                    visible: win.st.wifi === true
                    text: win.scanning ? "Searching…" : "Search again"
                    color: win.accent; font.pixelSize: 13
                    MouseArea { anchors.fill: parent; anchors.margins: -6; enabled: !win.scanning; cursorShape: Qt.PointingHandCursor; onClicked: win.refresh(true) }
                }
            }
            Label {
                Layout.fillWidth: true; wrapMode: Text.WordWrap; color: win.dim; font.pixelSize: 13
                text: win.st.online ? ("Connected" + (win.st.connection ? " to " + win.st.connection : "") + ".")
                                    : (win.st.wifi ? "Choose a Wi-Fi network." : "No Wi-Fi adapter was found. A network cable works too.")
            }
            Rectangle {
                visible: win.missing.length > 0
                Layout.fillWidth: true
                implicitHeight: missLabel.implicitHeight + 20
                radius: 8; color: "#2A2214"; border.color: "#6B5222"
                Label {
                    id: missLabel
                    anchors.fill: parent; anchors.margins: 10
                    wrapMode: Text.WordWrap; color: "#FFD99A"; font.pixelSize: 13
                    text: "No driver on this installation medium for: " + win.missing.join(", ") + ". Use a network cable or another Wi-Fi adapter; Drivers can add the driver after the installation."
                }
            }

            ListView {
                id: list
                visible: win.st.wifi === true
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(320, contentHeight)
                clip: true
                spacing: 2
                model: win.nets
                delegate: Rectangle {
                    id: netItem
                    readonly property int sig: modelData.signal
                    readonly property bool open: win.selected === modelData.ssid && !modelData.active
                    width: list.width
                    height: open ? (win.selectedSecure ? 128 : 84) : 40
                    radius: 6
                    color: open ? win.raised : (niArea.containsMouse ? win.hover : "transparent")
                    MouseArea {
                        id: niArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: if (!modelData.active && !netItem.open) { win.selected = modelData.ssid; win.selectedSecure = modelData.secure; win.wifiError = ""; pass.text = ""; pass.forceActiveFocus() }
                    }
                    RowLayout {
                        x: 10; width: parent.width - 20; height: 40; spacing: 10
                        Row {
                            spacing: 2
                            Repeater { model: 4; Item { width: 3; height: 14; Rectangle { width: 3; height: 4 + index * 3; anchors.bottom: parent.bottom; radius: 1; color: netItem.sig > index * 25 ? win.text : win.line } } }
                        }
                        Label { text: modelData.ssid; color: win.text; elide: Text.ElideRight; Layout.fillWidth: true; font.weight: modelData.active ? Font.DemiBold : Font.Normal }
                        Label { text: modelData.active ? "Connected" : (modelData.secure ? "Secured" : "Open"); color: modelData.active ? "#58D68D" : win.faint; font.pixelSize: 12 }
                    }
                    ColumnLayout {
                        visible: netItem.open
                        x: 10; y: 42; width: parent.width - 20; spacing: 8
                        TextField {
                            id: pass
                            visible: win.selectedSecure
                            Layout.fillWidth: true; Layout.preferredHeight: 36
                            property bool shown: false
                            echoMode: shown ? TextInput.Normal : TextInput.Password
                            placeholderText: "Password"; placeholderTextColor: win.faint; color: win.text
                            leftPadding: 10; rightPadding: 56
                            background: Rectangle { radius: 6; color: "#15131F"; border.color: pass.activeFocus ? win.accent : win.line }
                            Label {
                                anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                                text: pass.shown ? "Hide" : "Show"; color: win.accent; font.pixelSize: 12
                                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: pass.shown = !pass.shown }
                            }
                            Keys.onReturnPressed: if (joinButton.enabled) joinButton.activated()
                        }
                        RowLayout {
                            Label { text: win.wifiError; color: win.danger; wrapMode: Text.WordWrap; font.pixelSize: 12; Layout.fillWidth: true }
                            NavButton { label: "Cancel"; onActivated: win.selected = "" }
                            NavButton {
                                id: joinButton
                                primary: true
                                label: win.busy ? "Connecting…" : "Connect"
                                enabled: !win.busy && (!win.selectedSecure || pass.text.length >= 8)
                                onActivated: { win.busy = true; win.wifiError = ""; backend.connect(win.selected, pass.text) }
                            }
                        }
                    }
                }
            }
        }
    }

    // Clicks outside a panel close it.
    MouseArea {
        anchors.fill: parent
        z: 10
        enabled: wifiPanel.visible || powerMenu.visible
        onClicked: { wifiPanel.visible = false; powerMenu.visible = false }
    }

    function go() {
        toolError = ""
        var kind = options[choice].kind
        if (kind === "install") { backend.install(); return }
        toolError = backend.open(kind)
    }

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
            win.selected = ""
            win.refresh(false)
        }
    }
    Timer { interval: 5000; repeat: true; running: true; onTriggered: win.st = backend.state() }
    Shortcut { sequences: ["Return", "Enter"]; enabled: !wifiPanel.visible && !win.splash; onActivated: win.go() }
    Shortcut { sequence: "Escape"; onActivated: { wifiPanel.visible = false; powerMenu.visible = false } }
    Component.onCompleted: refresh(false)
}
