pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: authView
    property string pinCode: "5253"
    property string guestPinCode: ""
    property color bgCol: "#0F1115"
    property color surfaceCol: "#161B26"
    property color textCol: "#F8FAFC"
    property color mutedCol: "#94A3B8"
    property color accentCol: "#2563EB"
    property string fontFam: "Segoe UI"

    signal authenticated(bool isGuest)

    property string enteredPin: ""
    property string errorText: ""
    property int failedAttempts: 0
    property bool unlockEmitted: false

    color: bgCol

    function normalizedExpectedPin() {
        const clean = String(authView.pinCode || "").trim()
        return /^\d{4}$/.test(clean) ? clean : "5253"
    }

    function normalizedGuestPin() {
        const clean = String(authView.guestPinCode || "").trim()
        return /^\d{4}$/.test(clean) ? clean : ""
    }

    function resetState() {
        authView.enteredPin = ""
        authView.errorText = ""
        authView.failedAttempts = 0
        authView.unlockEmitted = false
    }

    onVisibleChanged: {
        if (visible) {
            resetState()
            authView.forceActiveFocus()
        }
    }

    Component.onCompleted: {
        resetState()
        authView.forceActiveFocus()
    }

    function verifyPin() {
        if (authView.unlockEmitted) return
        if (authView.enteredPin.length !== 4) return

        const expected = normalizedExpectedPin()
        const guestExpected = normalizedGuestPin()

        if (authView.enteredPin === expected) {
            authView.unlockEmitted = true
            authView.errorText = ""
            authView.failedAttempts = 0
            authView.authenticated(false)
        } else if (guestExpected.length === 4 && authView.enteredPin === guestExpected) {
            authView.unlockEmitted = true
            authView.errorText = ""
            authView.failedAttempts = 0
            authView.authenticated(true)
        } else {
            authView.failedAttempts += 1
            authView.errorText = "Неверный PIN-код (попытка " + authView.failedAttempts + ")"
            shakeAnim.restart()
            clearPinTimer.restart()
        }
    }

    function appendDigit(digitStr) {
        if (authView.unlockEmitted) return
        if (!/^\d$/.test(digitStr)) return
        if (authView.enteredPin.length >= 4) return

        authView.errorText = ""
        authView.enteredPin = authView.enteredPin + digitStr
        if (authView.enteredPin.length === 4) {
            verifyPin()
        }
    }

    function backspaceDigit() {
        if (authView.unlockEmitted) return
        if (authView.enteredPin.length === 0) return
        authView.errorText = ""
        authView.enteredPin = authView.enteredPin.slice(0, -1)
    }

    Timer {
        id: clearPinTimer
        interval: 260
        repeat: false
        onTriggered: authView.enteredPin = ""
    }

    Keys.onPressed: function(event) {
        if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
            event.accepted = true
            appendDigit(String(event.key - Qt.Key_0))
        } else if (event.key === Qt.Key_Backspace) {
            event.accepted = true
            backspaceDigit()
        } else if (event.key === Qt.Key_Escape) {
            event.accepted = true
            authView.enteredPin = ""
            authView.errorText = ""
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 360)
        spacing: 22

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Label {
                text: "Блокировка приложения"
                color: authView.textCol
                font.family: authView.fontFam
                font.pixelSize: 22
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            Label {
                text: "Введите 4-значный PIN-код"
                color: authView.mutedCol
                font.family: authView.fontFam
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }
        }

        // 4 PIN indicators
        Row {
            id: pinDotsRow
            Layout.alignment: Qt.AlignHCenter
            spacing: 16
            transform: Translate { id: pinDotsShake; x: 0 }

            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: pinDotsShake; property: "x"; to: -10; duration: 55; easing.type: Easing.OutQuad }
                NumberAnimation { target: pinDotsShake; property: "x"; to: 10; duration: 55; easing.type: Easing.InOutQuad }
                NumberAnimation { target: pinDotsShake; property: "x"; to: -6; duration: 50; easing.type: Easing.InOutQuad }
                NumberAnimation { target: pinDotsShake; property: "x"; to: 0; duration: 50; easing.type: Easing.OutQuad }
            }

            Repeater {
                model: 4
                delegate: Rectangle {
                    required property int index
                    readonly property bool filled: authView.enteredPin.length > index
                    width: 18
                    height: 18
                    radius: 9
                    color: filled ? authView.accentCol : "transparent"
                    border.width: 2
                    border.color: authView.errorText.length > 0
                                  ? "#FB7185"
                                  : (filled ? authView.accentCol : authView.mutedCol)
                    scale: filled ? 1.12 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                }
            }
        }

        Label {
            visible: authView.errorText.length > 0
            text: authView.errorText
            color: "#FB7185"
            font.family: authView.fontFam
            font.pixelSize: 13
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }

        // Numeric keypad (strictly equal 3 columns)
        GridLayout {
            id: keypadGrid
            Layout.fillWidth: true
            columns: 3
            columnSpacing: 12
            rowSpacing: 12
            readonly property real keyWidth: Math.max(76, Math.floor((width - columnSpacing * 2) / 3))

            Repeater {
                model: ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
                delegate: Button {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: keypadGrid.keyWidth
                    implicitWidth: keypadGrid.keyWidth
                    implicitHeight: 58
                    text: modelData
                    onClicked: authView.appendDigit(modelData)

                    background: Rectangle {
                        radius: 16
                        color: authView.surfaceCol
                        border.width: 1
                        border.color: Qt.rgba(authView.textCol.r, authView.textCol.g, authView.textCol.b, 0.14)
                    }

                    contentItem: Label {
                        text: modelData
                        color: authView.textCol
                        font.family: authView.fontFam
                        font.pixelSize: 22
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Button {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: keypadGrid.keyWidth
                implicitWidth: keypadGrid.keyWidth
                implicitHeight: 58
                text: "Очистить"
                onClicked: {
                    authView.enteredPin = ""
                    authView.errorText = ""
                }

                background: Rectangle {
                    radius: 16
                    color: Qt.rgba(authView.textCol.r, authView.textCol.g, authView.textCol.b, 0.08)
                }

                contentItem: Label {
                    text: "Очистить"
                    color: authView.mutedCol
                    font.family: authView.fontFam
                    font.pixelSize: 13
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: keypadGrid.keyWidth
                implicitWidth: keypadGrid.keyWidth
                implicitHeight: 58
                text: "0"
                onClicked: authView.appendDigit("0")

                background: Rectangle {
                    radius: 16
                    color: authView.surfaceCol
                    border.width: 1
                    border.color: Qt.rgba(authView.textCol.r, authView.textCol.g, authView.textCol.b, 0.14)
                }

                contentItem: Label {
                    text: "0"
                    color: authView.textCol
                    font.family: authView.fontFam
                    font.pixelSize: 22
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: keypadGrid.keyWidth
                implicitWidth: keypadGrid.keyWidth
                implicitHeight: 58
                text: "⌫"
                onClicked: authView.backspaceDigit()

                background: Rectangle {
                    radius: 16
                    color: Qt.rgba(authView.textCol.r, authView.textCol.g, authView.textCol.b, 0.08)
                }

                contentItem: Label {
                    text: "⌫"
                    color: authView.textCol
                    font.family: authView.fontFam
                    font.pixelSize: 20
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}