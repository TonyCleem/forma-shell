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
    horizontalPadding: 6
    contentHeight: Metrics.islandHeight

    component ControlButton: Item {
        id: control

        property string glyph: ""
        property bool usable: true
        signal activated()

        width: Metrics.mediaControl
        height: Metrics.islandHeight

        Rectangle {
            anchors.centerIn: parent
            width: 18
            height: 22
            radius: 6
            color: pointer.pressed
                   ? Theme.surfacePressed
                   : (pointer.containsMouse && control.usable ? Theme.surfaceHover : "transparent")

            Behavior on color {
                ColorAnimation {
                    duration: Theme.reduceMotion ? 0 : Motion.fast
                    easing.type: Motion.easeOut
                }
            }
        }

        Icon {
            anchors.centerIn: parent
            name: control.glyph
            size: 14
            color: control.usable
                   ? (pointer.containsMouse ? Theme.primary : Theme.foreground)
                   : Theme.withAlpha(Theme.foregroundMuted, Theme.opacityDisabled)
        }

        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            enabled: control.usable
            cursorShape: Qt.PointingHandCursor
            onClicked: control.activated()
        }
    }

    Row {
        id: row
        width: root.implicitWidth - root.horizontalPadding * 2
        height: Metrics.islandHeight
        spacing: 0

        Item {
            width: Metrics.mediaCover
            height: Metrics.islandHeight

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: Metrics.mediaCover
                height: Metrics.mediaCover

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.withAlpha(Theme.accent, Theme.opacityStrong) }
                        GradientStop { position: 1.0; color: Theme.withAlpha(Theme.primary, Theme.opacityMedium) }
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "music"
                        size: 12
                        color: Theme.withAlpha(Theme.onPrimary, Theme.opacityStrong)
                    }
                }

                ClippingWrapperRectangle {
                    anchors.fill: parent
                    radius: width / 2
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

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: Metrics.borderWidth
                    border.color: Theme.withAlpha(Theme.primary, MediaService.hasPlayer ? Theme.opacityBorder : Theme.opacityFaint)
                }
            }
        }

        Item {
            width: 7
            height: 1
        }

        Text {
            id: titleText
            width: root.compact ? 32 : 68
            height: Metrics.islandHeight
            text: MediaService.hasPlayer && MediaService.title.length > 0
                  ? MediaService.title
                  : "No media"
            color: MediaService.hasPlayer ? Theme.foreground : Theme.foregroundMuted
            font.family: Typography.family
            font.pixelSize: Typography.titleSize
            font.weight: Typography.medium
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            elide: Text.ElideRight
            textFormat: Text.PlainText

            MouseArea {
                id: titleHover
                anchors.fill: parent
                hoverEnabled: true
            }
        }

        Row {
            width: Metrics.mediaControl * 3 + 2 * 2
            height: Metrics.islandHeight
            spacing: 2

            ControlButton {
                glyph: "previous"
                usable: MediaService.canPrevious
                onActivated: MediaService.previous()
            }

            ControlButton {
                glyph: MediaService.isPlaying ? "pause" : "play"
                usable: MediaService.canControl
                onActivated: MediaService.togglePlaying()
            }

            ControlButton {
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
}
