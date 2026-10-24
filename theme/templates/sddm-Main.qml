import QtQuick

Rectangle {
    id: root
    width: 1280
    height: 800

    readonly property color cBg:       config.bg
    readonly property color cSurface:  config.surface
    readonly property color cFg:       config.fg
    readonly property color cFgDim:    config.fgDim
    readonly property color cMuted:    config.muted
    readonly property color cAccent:   config.accent
    readonly property color cOnAccent: config.onAccent
    readonly property color cUrgent:   config.urgent

    readonly property real scale:  parseFloat(config.scale) || 1
    readonly property int  border: Math.max(1, Math.round((parseFloat(config.border) || 4) * scale))
    readonly property int  thin:   Math.max(1, Math.round(2 * scale))
    readonly property int  radius: Math.round((parseFloat(config.radius) || 0) * scale)
    readonly property int  fontPx: Math.round((parseFloat(config.fontSize) || 11) * 96 / 72 * scale)
    function px(v) { return Math.round(v * scale) }

    property int sessionIdx: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string error: ""

    color: cBg
    LayoutMirroring.enabled: Qt.locale().textDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    function login() {
        error = ""
        sddm.login(userField.text, passwordField.text, sessionIdx)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            passwordField.text = ""
            passwordField.forceActiveFocus()
            root.error = "login failed"
        }
        function onInformationMessage(msg) {
            root.error = msg
        }
    }

    component Label: Text {
        color: root.cFg
        font.family: config.font
        font.pixelSize: root.fontPx
    }

    component Field: Rectangle {
        id: field
        property alias text: input.text
        property alias echoMode: input.echoMode
        property string placeholder
        signal accepted()
        function forceActiveFocus() { input.forceActiveFocus() }

        width: parent.width
        height: root.fontPx + root.px(26)
        color: root.cSurface
        radius: root.radius
        border.width: root.thin
        border.color: input.activeFocus ? root.cAccent : root.cMuted

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: root.px(12); anchors.rightMargin: root.px(12)
            verticalAlignment: TextInput.AlignVCenter
            color: root.cFg
            selectionColor: root.cAccent
            selectedTextColor: root.cOnAccent
            font.family: config.font
            font.pixelSize: root.fontPx
            passwordCharacter: "•"
            clip: true
            onAccepted: field.accepted()
            KeyNavigation.tab: field.KeyNavigation.tab
            KeyNavigation.backtab: field.KeyNavigation.backtab
        }
        Label {
            anchors.fill: input
            verticalAlignment: Text.AlignVCenter
            text: field.placeholder
            color: root.cMuted
            visible: input.text.length === 0
        }
    }

    component Box: Rectangle {
        id: box
        property alias text: label.text
        property bool primary: false
        signal clicked()

        readonly property bool hot: mouse.containsMouse || activeFocus
        implicitWidth: label.implicitWidth + root.px(28)
        height: root.fontPx + root.px(26)
        radius: root.radius
        color: hot || primary ? root.cAccent : root.cBg
        border.width: root.thin
        border.color: hot || primary ? root.cAccent : root.cMuted

        Label {
            id: label
            anchors.centerIn: parent
            color: box.hot || box.primary ? root.cOnAccent : root.cFgDim
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: box.clicked()
        }
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
        Keys.onSpacePressed: clicked()
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: panel.top
        anchors.bottomMargin: root.px(36)
        spacing: root.px(4)

        Label {
            id: time
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fontPx * 3
            font.bold: true
        }
        Label {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.cFgDim
        }
        Timer {
            interval: 1000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: {
                const now = new Date()
                time.text = Qt.formatTime(now, "HH:mm")
                date.text = Qt.formatDate(now, "dddd d MMMM")
            }
        }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(root.px(440), root.width - root.px(32))
        height: form.implicitHeight + 2 * pad
        readonly property int pad: root.px(24)
        color: root.cBg
        radius: root.radius
        border.width: root.border
        border.color: root.cAccent

        Column {
            id: form
            anchors.fill: parent
            anchors.margins: panel.pad
            spacing: root.px(14)

            Field {
                id: userField
                placeholder: "user"
                text: userModel.lastUser
                KeyNavigation.tab: passwordField
                onAccepted: passwordField.forceActiveFocus()
            }
            Field {
                id: passwordField
                placeholder: "password"
                echoMode: TextInput.Password
                KeyNavigation.tab: sessionBox
                KeyNavigation.backtab: userField
                onAccepted: root.login()
            }

            Row {
                width: parent.width
                spacing: root.px(14)

                Box {
                    id: sessionBox
                    width: parent.width - loginBox.width - parent.spacing
                    readonly property Item current: sessionNames.count > 0 ? sessionNames.itemAt(root.sessionIdx) : null
                    text: "‹ " + (current ? current.name : "session") + " ›"
                    KeyNavigation.tab: loginBox
                    KeyNavigation.backtab: passwordField
                    onClicked: root.sessionIdx = (root.sessionIdx + 1) % Math.max(1, sessionModel.rowCount())
                    Keys.onRightPressed: clicked()
                    Keys.onLeftPressed: root.sessionIdx = (root.sessionIdx + sessionModel.rowCount() - 1) % Math.max(1, sessionModel.rowCount())
                    Repeater {
                        id: sessionNames
                        model: sessionModel
                        delegate: Item { required property string name }
                    }
                }
                Box {
                    id: loginBox
                    text: "log in"
                    primary: true
                    KeyNavigation.tab: userField
                    KeyNavigation.backtab: sessionBox
                    onClicked: root.login()
                }
            }

            Label {
                id: message
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: root.error || (keyboard.capsLock ? "caps lock is on" : "")
                color: root.error ? root.cUrgent : root.cFgDim
                visible: text.length > 0
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.px(24)
        spacing: root.px(10)

        Box { text: "suspend";   visible: sddm.canSuspend;  onClicked: sddm.suspend() }
        Box { text: "reboot";    visible: sddm.canReboot;   onClicked: sddm.reboot() }
        Box { text: "shut down"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
    }

    Component.onCompleted: {
        if (userField.text.length > 0) passwordField.forceActiveFocus()
        else userField.forceActiveFocus()
    }
}
