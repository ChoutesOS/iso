// Start of the Choutes Project installer: splash, then the internet connection.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

ApplicationWindow {
    id: win
    visible: true
    visibility: Window.FullScreen
    color: "#0b0a13"
    title: "Choutes Project"
    font.family: "Inter"
    font.pixelSize: 15

    readonly property color accent: "#3d7eff"
    readonly property color fg: "#eef0f5"
    readonly property color dim: "#a3a9b6"
    readonly property color line: "#2f333d"
    property bool splash: true
    property var nets: []
    property var st: ({})
    property var missing: []
    property string selected: ""
    property bool selectedSecure: false
    property bool busy: false
    property bool scanning: false
    property string message: ""

    Image {
        anchors.fill: parent
        source: "file:///usr/share/backgrounds/choutesos/ChoutesOS-Wallpaper-07-kontur-gelap.jpg"
        fillMode: Image.PreserveAspectCrop
        opacity: win.splash ? 0.35 : 0.5
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }

    // Splash
    Column {
        anchors.centerIn: parent
        spacing: 18
        opacity: win.splash ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "file:///usr/share/choutesos/logo/choutes-project-lockup-white-1000.png"
            sourceSize.width: Math.min(520, win.width * 0.5)
        }
        BusyIndicator { anchors.horizontalCenter: parent.horizontalCenter; running: win.splash }
    }
    Timer { interval: 2200; running: true; onTriggered: { win.splash = false; win.refresh(true) } }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(620, win.width - 48)
        height: Math.min(col.implicitHeight + 64, win.height - 48)
        radius: 22
        color: Qt.rgba(0.07, 0.075, 0.1, 0.94)
        border.color: Qt.rgba(1, 1, 1, 0.07)
        opacity: win.splash ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 400 } }

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 32
            spacing: 12

            Label { text: "Connect to the internet"; color: win.fg; font.pixelSize: 26; font.weight: Font.Bold }
            Label {
                Layout.fillWidth: true; wrapMode: Text.WordWrap; color: win.dim
                text: win.st.online ? ("Connected" + (win.st.connection ? " to " + win.st.connection : "") + ". The newest updates are installed together with the system.")
                                    : "With the internet, the newest updates are installed together with the system."
            }

            // Adapters without a driver
            Rectangle {
                visible: win.missing.length > 0
                Layout.fillWidth: true
                implicitHeight: miss.implicitHeight + 24
                radius: 12; color: "#2a2214"; border.color: "#6b5222"
                Label {
                    id: miss
                    anchors.fill: parent; anchors.margins: 12
                    wrapMode: Text.WordWrap; color: "#ffd99a"
                    text: "No driver for: " + win.missing.join(", ") + ". Connect a network cable or a supported USB Wi-Fi adapter; after the installation, Drivers can install the driver."
                }
            }

            Label { visible: !win.st.wifi && win.missing.length === 0 && !win.splash; text: "No Wi-Fi adapter was found. A network cable works too."; color: win.dim; wrapMode: Text.WordWrap; Layout.fillWidth: true }

            ListView {
                id: list
                visible: win.st.wifi === true
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(320, Math.max(60, contentHeight))
                clip: true
                spacing: 4
                model: win.nets
                delegate: Rectangle {
                    id: netItem
                    readonly property int sig: modelData.signal
                    width: list.width
                    height: open ? 150 : 52
                    radius: 10
                    readonly property bool open: win.selected === modelData.ssid && !modelData.active
                    color: open ? "#1b1e27" : (ma.containsMouse ? "#181b23" : "transparent")
                    border.color: open ? win.line : "transparent"
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { if (!modelData.active) { win.selected = modelData.ssid; win.selectedSecure = modelData.secure; win.message = ""; pass.text = ""; pass.forceActiveFocus() } } }
                    RowLayout {
                        x: 14; y: 0; width: parent.width - 28; height: 52; spacing: 12
                        Row {
                            spacing: 2; Layout.alignment: Qt.AlignVCenter
                            Repeater { model: 4; Item { width: 4; height: 18; Rectangle { width: 4; height: 6 + index * 4; anchors.bottom: parent.bottom; radius: 1; color: netItem.sig > index * 25 ? win.fg : win.line } } }
                        }
                        Label { text: modelData.ssid; color: win.fg; elide: Text.ElideRight; Layout.fillWidth: true; font.weight: modelData.active ? Font.DemiBold : Font.Normal }
                        Label { text: modelData.active ? "Connected" : (modelData.secure ? "Secured" : "Open"); color: modelData.active ? "#5fd38d" : win.dim; font.pixelSize: 13 }
                    }
                    ColumnLayout {
                        visible: parent.open
                        x: 14; y: 56; width: parent.width - 28; spacing: 8
                        TextField {
                            id: pass
                            visible: win.selectedSecure
                            Layout.fillWidth: true; Layout.preferredHeight: 42
                            property bool shown: false
                            echoMode: shown ? TextInput.Normal : TextInput.Password
                            placeholderText: "Password"; placeholderTextColor: "#7d8492"; color: win.fg
                            leftPadding: 12; rightPadding: 64
                            background: Rectangle { radius: 9; color: "#13151b"; border.color: pass.activeFocus ? win.accent : win.line }
                            Label {
                                anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                                text: pass.shown ? "Hide" : "Show"; color: win.accent; font.pixelSize: 13
                                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: pass.shown = !pass.shown }
                            }
                            Keys.onReturnPressed: connectButton.clicked()
                        }
                        RowLayout {
                            Label { text: win.message; color: "#ff9a9a"; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            Button {
                                id: connectButton
                                enabled: !win.busy && (!win.selectedSecure || pass.text.length >= 8)
                                onClicked: { win.busy = true; win.message = ""; backend.connect(win.selected, pass.text) }
                                contentItem: Label { text: win.busy ? "Connecting…" : "Connect"; color: "white"; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                background: Rectangle { implicitWidth: 120; implicitHeight: 40; radius: 9; color: connectButton.enabled ? win.accent : "#3a3f4b" }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Button {
                    visible: win.st.wifi === true
                    enabled: !win.scanning
                    onClicked: win.refresh(true)
                    contentItem: Label { text: win.scanning ? "Searching…" : "Search again"; color: win.fg; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    background: Rectangle { implicitWidth: 140; implicitHeight: 44; radius: 10; color: "transparent"; border.color: win.line }
                }
                Item { Layout.fillWidth: true }
                Button {
                    id: next
                    onClicked: backend.finish()
                    contentItem: Label { text: win.st.online ? "Continue" : "Continue without internet"; color: "white"; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; leftPadding: 18; rightPadding: 18 }
                    background: Rectangle { implicitHeight: 44; radius: 10; color: win.st.online ? win.accent : "#3a3f4b" }
                }
            }
        }
    }

    function refresh(rescan) {
        st = backend.state()
        if (missing.length === 0) missing = backend.missingDrivers()
        if (st.wifi) { scanning = true; backend.scan(rescan) }
    }

    Connections {
        target: backend
        function onScanned(list) { win.nets = list; win.scanning = false }
        function onConnected(error) {
            win.busy = false
            if (error) { win.message = error; return }
            win.selected = ""
            win.refresh(false)
        }
    }
    Timer { interval: 5000; repeat: true; running: !win.splash; onTriggered: win.st = backend.state() }
}
