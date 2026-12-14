pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: seekOverlay

    property int seekStepMs: 5000
    property int currentPositionMs: 0
    property int durationMs: 0
    property bool canSeek: true
    property color textColor: "#FFFFFF"
    property string fontFamily: "sans-serif"
    property int fontSize: 16

    property string _side: "right"
    property bool _activeBadge: false
    property bool _holdingSpeed: false

    signal singleTapRequested()
    signal seekRequested(int newPosMs)
    signal speedHoldChanged(bool holding)

    function triggerSeek(deltaMs) {
        if (!canSeek) return
        const base = Math.max(0, currentPositionMs)
        let target = base + deltaMs
        if (durationMs > 0) {
            target = Math.max(0, Math.min(durationMs, target))
        } else {
            target = Math.max(0, target)
        }
        _side = deltaMs < 0 ? "left" : "right"
        _activeBadge = true
        badgeHideTimer.restart()
        seekRequested(Math.round(target))
    }

    function setHolding(holding) {
        const next = Boolean(holding)
        if (_holdingSpeed === next) return
        _holdingSpeed = next
        speedHoldChanged(_holdingSpeed)
    }

    onVisibleChanged: {
        if (!visible) {
            setHolding(false)
            _activeBadge = false
            badgeHideTimer.stop()
        }
    }

    onEnabledChanged: {
        if (!enabled) {
            setHolding(false)
            _activeBadge = false
            badgeHideTimer.stop()
        }
    }

    on_SideChanged: arrowsCanvas.requestPaint()
    onTextColorChanged: arrowsCanvas.requestPaint()

    Timer {
        id: badgeHideTimer
        interval: 450
        repeat: false
        onTriggered: seekOverlay._activeBadge = false
    }

    Timer {
        id: holdTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (tapHandler.pressed) {
                seekOverlay.setHolding(true)
            }
        }
    }

    TapHandler {
        id: tapHandler
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onSingleTapped: function(eventPoint, button) {
            seekOverlay.singleTapRequested()
        }
        onDoubleTapped: function(eventPoint, button) {
            holdTimer.stop()
            seekOverlay.setHolding(false)
            const isLeft = eventPoint.position.x < seekOverlay.width * 0.5
            const step = Math.max(500, seekOverlay.seekStepMs)
            seekOverlay.triggerSeek(isLeft ? -step : step)
        }
        onPressedChanged: {
            if (pressed) {
                holdTimer.restart()
            } else {
                holdTimer.stop()
                seekOverlay.setHolding(false)
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: seekOverlay._activeBadge || badgeAnim.running
        opacity: seekOverlay._activeBadge ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation {
                id: badgeAnim
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#66000000"
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 8

            Canvas {
                id: arrowsCanvas
                Layout.alignment: Qt.AlignHCenter
                width: 48
                height: 32

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.strokeStyle = seekOverlay.textColor
                    ctx.lineWidth = 3
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"

                    const isLeft = seekOverlay._side === "left"
                    for (let i = 0; i < 2; ++i) {
                        const baseX = 10 + i * 16
                        ctx.beginPath()
                        if (isLeft) {
                            ctx.moveTo(baseX + 10, 6)
                            ctx.lineTo(baseX, 16)
                            ctx.lineTo(baseX + 10, 26)
                        } else {
                            ctx.moveTo(baseX, 6)
                            ctx.lineTo(baseX + 10, 16)
                            ctx.lineTo(baseX, 26)
                        }
                        ctx.stroke()
                    }
                }
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: (seekOverlay._side === "left" ? "-" : "+")
                      + Math.max(1, Math.round(seekOverlay.seekStepMs / 1000))
                      + " сек"
                color: seekOverlay.textColor
                font.family: seekOverlay.fontFamily
                font.pixelSize: seekOverlay.fontSize
                font.bold: true
            }
        }
    }
}