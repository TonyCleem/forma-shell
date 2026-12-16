import QtQuick
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// Fixed-width media capsule. Long titles elide instead of changing the
// geometry; when no MPRIS player exists the slot remains stable and shows a
// clear unavailable state.
SurfacePill {
    id: root

    property var barWindow: null
    property bool compact: false

    implicitWidth: compact ? Metrics.mediaCompactWidth : Metrics.mediaWidth
    horizontalPadding: Metrics.mediaFrameInset
    contentHeight: Metrics.islandHeight

    component ControlButton: Item {
        id: control

        property string glyph: ""
        property bool usable: true
        readonly property bool hovered: pointer.containsMouse && control.usable
        readonly property bool pressed: pointer.pressed && control.usable
        readonly property color iconColor: !control.usable
                                           ? Theme.withAlpha(Theme.foregroundMuted,
                                                             Theme.opacityDisabled)
                                           : (control.hovered || control.pressed
                                              ? Theme.primary : Theme.foreground)
        signal activated()

        width: Metrics.mediaControl
        height: Metrics.islandHeight

        Rectangle {
            anchors.centerIn: parent
            width: Metrics.mediaControlBacking
            height: width
            radius: Metrics.mediaControlRadius
            color: control.pressed
                   ? Theme.surfacePressed
                   : (control.hovered ? Theme.surfaceHover : "transparent")
            opacity: control.hovered || control.pressed ? 1 : 0
            scale: control.pressed ? Metrics.mediaControlPressedScale
                                   : (control.hovered ? 1.0
                                                      : Metrics.mediaControlHoverScale)
            antialiasing: true

            Behavior on color {
                ColorAnimation {
                    duration: Motion.reduceMotion ? 0 : Motion.fast
                    easing.type: Motion.easeOut
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.reduceMotion ? 0 : Motion.fast
                    easing.type: Motion.easeOut
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: Motion.reduceMotion ? 0 : Motion.fast
                    easing.type: Motion.easeOut
                }
            }
        }

        Icon {
            anchors.centerIn: parent
            name: control.glyph
            size: Metrics.mediaControlIcon
            color: control.iconColor

            Behavior on color {
                ColorAnimation {
                    duration: Motion.reduceMotion ? 0 : Motion.fast
                    easing.type: Motion.easeOut
                }
            }
        }

        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            enabled: control.usable
            acceptedButtons: Qt.LeftButton
            cursorShape: control.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: control.activated()
        }
    }

    Row {
        id: row
        width: root.implicitWidth - root.horizontalPadding * 2
        height: Metrics.islandHeight
        spacing: 0

        Item {
            width: Metrics.mediaRingSize
            height: Metrics.islandHeight

            // Circular progress ring around the circular cover. Track is a
            // full circle; accent fills clockwise from 12 o'clock.
            Canvas {
                id: progressRing
                anchors.centerIn: parent
                implicitWidth: Metrics.mediaRingSize
                implicitHeight: implicitWidth
                width: implicitWidth
                height: implicitHeight
                antialiasing: true
                renderStrategy: Canvas.Cooperative

                property real progress: MediaService.progress
                property color color: Theme.primary
                property color trackColor: Theme.withAlpha(Theme.foreground, Theme.opacityTrack)

                onProgressChanged: requestPaint()
                onColorChanged: requestPaint()
                onTrackColorChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);

                    const s = Math.min(width, height);
                    if (s <= 0)
                        return;

                    const stroke = Metrics.mediaRingStroke;
                    const center = s / 2;
                    const radius = Metrics.mediaRingRadius - stroke / 2;
                    const start = -Math.PI / 2;
                    const sweep = Math.PI * 2;

                    ctx.lineWidth = stroke;
                    ctx.lineCap = "round";

                    ctx.beginPath();
                    ctx.strokeStyle = progressRing.trackColor;
                    ctx.arc(center, center, radius, 0, sweep);
                    ctx.stroke();

                    const clamped = Math.max(0, Math.min(1, progressRing.progress));
                    if (clamped > 0.002) {
                        ctx.beginPath();
                        ctx.strokeStyle = progressRing.color;
                        ctx.arc(center, center, radius, start, start + sweep * clamped);
                        ctx.stroke();
                    }
                }

                Component.onCompleted: requestPaint()
            }

            Item {
                anchors.centerIn: parent
                width: Metrics.mediaCover
                height: Metrics.mediaCover

                Rectangle {
                    anchors.fill: parent
                    radius: Metrics.mediaCoverRadius
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.withAlpha(Theme.accent, Theme.opacityStrong) }
                        GradientStop { position: 1.0; color: Theme.withAlpha(Theme.primary, Theme.opacityMedium) }
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "music"
                        size: Metrics.mediaCoverIcon
                        color: Theme.withAlpha(Theme.onPrimary, Theme.opacityStrong)
                    }
                }

                ClippingWrapperRectangle {
                    anchors.fill: parent
                    radius: Metrics.mediaCoverRadius
                    color: "transparent"
                    visible: coverImage.status === Image.Ready

                    Image {
                        id: coverImage
                        source: MediaService.artUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        mipmap: true
                        sourceSize.width: 60
                        sourceSize.height: 60
                    }
                }
            }
        }

        Item {
            width: Metrics.mediaTitleGap
            height: 1
        }

        Text {
            id: titleText
            width: root.compact ? Metrics.mediaTitleCompactWidth : Metrics.mediaTitleWidth
            height: Metrics.islandHeight
            text: MediaService.hasPlayer && MediaService.title.length > 0
                  ? MediaService.title
                  : "No media"
            color: MediaService.hasPlayer ? Theme.foreground : Theme.foregroundMuted
            font.family: Typography.family
            font.pixelSize: Typography.titleSize
            font.weight: Typography.medium
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: titleText.truncated ? Text.AlignHCenter
                                                     : Text.AlignLeft
            elide: Text.ElideRight
            textFormat: Text.PlainText

            MouseArea {
                id: titleHover
                anchors.fill: parent
                hoverEnabled: true
            }
        }

        Item {
            width: Metrics.mediaTitleControlGap
            height: 1
        }

        Row {
            width: Metrics.mediaControl * 3 + Metrics.mediaControlGap * 2
            height: Metrics.islandHeight
            spacing: Metrics.mediaControlGap

            ControlButton {
                id: previousButton
                glyph: "previous"
                usable: MediaService.canPrevious
                onActivated: MediaService.previous()
            }

            ControlButton {
                id: playButton
                glyph: MediaService.isPlaying ? "pause" : "play"
                usable: MediaService.canControl
                onActivated: MediaService.togglePlaying()
            }

            ControlButton {
                id: nextButton
                glyph: "next"
                usable: MediaService.canNext
                onActivated: MediaService.next()
            }
        }
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: titleText
        shown: titleHover.containsMouse && MediaService.hasPlayer
        text: MediaService.subtitle.length > 0
              ? MediaService.title + " · " + MediaService.subtitle
              : MediaService.title
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: root
        shown: previousButton.hovered || playButton.hovered || nextButton.hovered
        text: previousButton.hovered
              ? "Previous track"
              : (nextButton.hovered
                 ? "Next track"
                 : (MediaService.isPlaying ? "Pause" : "Play"))
    }
}
