pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: infoPopup

    property string dialogTitle: ""
    property string dialogBody: ""

    function resolveCtx(name) {
        try {
            return eval("typeof " + name + " !== 'undefined' ? " + name + " : null")
        } catch (e) {
            return null
        }
    }

    function readProp(ctxName, propName, fallback) {
        try {
            const obj = resolveCtx(ctxName)
            if (!obj || obj === null) return fallback
            const val = obj[propName]
            return (val !== undefined && val !== null) ? val : fallback
        } catch (e) {
            return fallback
        }
    }

    readonly property bool isAndroid: Boolean(readProp("platformHelper", "isAndroid", Qt.platform.os === "android"))
    readonly property color bgSurface: readProp("themeManager", "surfaceColor", "#161B26")
    readonly property color textPrimary: readProp("themeManager", "textColor", "#F8FAFC")
    readonly property color textMuted: readProp("themeManager", "mutedText", "#94A3B8")
    readonly property color accentPrimary: readProp("themeManager", "accentColor", "#2563EB")
    readonly property string fontFamily: isAndroid
        ? (Qt.application.font.family || "sans-serif")
        : String(readProp("themeManager", "fontFamily", "Segoe UI"))
    readonly property int fontSizePt: {
        const ptVal = Number(readProp("settingsManager", "fontSizePt",
                                      readProp("themeManager", "fontSizePt", 12)))
        return isFinite(ptVal) && ptVal > 0 ? Math.max(9, Math.min(24, Math.round(ptVal))) : 12
    }
    readonly property color borderColor: Qt.rgba(textPrimary.r, textPrimary.g, textPrimary.b, 0.14)

    function pt(scale) {
        return Math.max(9, Math.round(infoPopup.fontSizePt * scale))
    }

    anchors.centerIn: Overlay.overlay
    width: Math.min(parent ? parent.width - 32 : 380, 560)
    height: Math.min(parent ? parent.height - 64 : 600, 640)
    modal: true
    padding: 20
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle {
        color: "#B3000000"
    }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutQuad }
            NumberAnimation { property: "scale"; from: 0.94; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
        }
    }

    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 140; easing.type: Easing.InQuad }
    }

    background: Rectangle {
        radius: 24
        color: infoPopup.bgSurface
        border.color: infoPopup.borderColor
        border.width: 1
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 4
                Layout.preferredHeight: 22
                radius: 2
                color: infoPopup.accentPrimary
            }

            Label {
                text: infoPopup.dialogTitle
                color: infoPopup.textPrimary
                font.family: infoPopup.fontFamily
                font.pointSize: infoPopup.pt(1.2)
                font.bold: true
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: infoPopup.borderColor
        }

        Flickable {
            id: bodyFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: Math.max(height, bodyText.implicitHeight + 12)
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            TextEdit {
                id: bodyText
                width: bodyFlick.width
                readOnly: true
                selectByMouse: true
                text: infoPopup.dialogBody
                color: infoPopup.textPrimary
                selectionColor: infoPopup.accentPrimary
                font.family: infoPopup.fontFamily
                font.pointSize: infoPopup.pt(0.98)
                wrapMode: TextEdit.Wrap
            }
        }

        Button {
            id: closeBtn
            text: "Понятно"
            implicitHeight: 48
            Layout.fillWidth: true
            Accessible.role: Accessible.Button
            Accessible.name: text

            background: Rectangle {
                radius: 16
                color: infoPopup.accentPrimary
                scale: closeBtn.pressed ? 0.97 : 1.0
                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutQuad } }
            }

            contentItem: Label {
                text: closeBtn.text
                color: "#FFFFFF"
                font.family: infoPopup.fontFamily
                font.pointSize: infoPopup.pt(1.02)
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            onClicked: infoPopup.close()
        }
    }
}
