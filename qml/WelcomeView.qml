pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Item {
    id: seekOverlay
    property string side: "right" // "left" | "right"
    property int stepSeconds: 5
    property color textColor: "#FFFFFF"
    property string fontFamily: "sans-serif"
    property int fontSize: 16
    property bool active: false

    anchors.fill: parent
    visible: active || overlayAnim.running
    opacity: active ? 1.0 : 0.0

    Behavior on opacity {
        NumberAnimation {
            id: overlayAnim
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#73000000"
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 8

        Canvas {
            id: arrowCanvas
            Layout.alignment: Qt.AlignHCenter
            width: 44
            height: 32
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.strokeStyle = seekOverlay.textColor
                ctx.lineWidth = 3
                ctx.lineCap = "round"
                ctx.lineJoin = "round"

                if (seekOverlay.side === "left") {
                    for (let i = 0; i < 2; ++i) {
                        const ox = 10 + i * 14
                        ctx.beginPath()
                        ctx.moveTo(ox + 10, 6)
                        ctx.lineTo(ox, 16)
                        ctx.lineTo(ox + 10, 26)
                        ctx.stroke()
                    }
                } else {
                    for (let i = 0; i < 2; ++i) {
                        const ox = 10 + i * 14
                        ctx.beginPath()
                        ctx.moveTo(ox, 6)
                        ctx.lineTo(ox + 10, 16)
                        ctx.lineTo(ox, 26)
                        ctx.stroke()
                    }
                }
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: (seekOverlay.side === "left" ? "-" : "+") + seekOverlay.stepSeconds + " сек"
            color: seekOverlay.textColor
            font.family: seekOverlay.fontFamily
            font.pixelSize: seekOverlay.fontSize
            font.bold: true
        }
    }
}