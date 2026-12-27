// The notification center. Owned by the notification service like the toast
// stack, and shown while `service.centerOpen` is true — the bell bar widget
// (../BarWidget.qml) and IPC both flip that one flag, so every monitor's
// copy and the bell badge stay in sync.
//
// The window is exactly the card: layer-shell anchors place it against the
// screen edge the bar occupies, offset past the bar by its margins, and
// everything outside the surface keeps receiving input as usual. Like toasts
// it is a passive overlay — no keyboard focus, no exclusive zone.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Ui

import "../NotificationLogic.js" as NotificationLogic

PanelWindow {
  id: root

  required property var service

  readonly property var placement: NotificationLogic.popupPlacement(
    service.barPosition, service.barClearance, Style.gapsOut)
  readonly property int panelWidth: Style.space(380)
  readonly property int panelMaxHeight: Style.space(560)
  readonly property color foreground: service.shell && service.shell.bar
    ? service.shell.bar.barForeground : Color.foreground
  readonly property string fontFamily: service.shell && service.shell.bar
    ? service.shell.bar.fontFamily : Style.font.family
  readonly property int panelPadding: Style.spacing.popupPadding
  readonly property var cardBorderSpec: Border.surfaceSpec(
    "popups", "border", Color.popups.border, Math.max(1, Style.space(2)))
  readonly property real verticalInset: panelPadding * 2
    + Border.top(cardBorderSpec) + Border.bottom(cardBorderSpec)

  // Shared reveal state: 0 = hidden, 1 = shown. The window stays mapped
  // until the close animation finishes, so the fade has a surface to fade
  // on; `visible` is derived from it.
  property real reveal: 0
  readonly property bool centerOpen: service.centerOpen

  anchors {
    top: true
    right: true
  }
  margins {
    top: placement.margins.top
    right: placement.margins.right
  }

  WlrLayershell.namespace: "ub-notification-center"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"

  visible: centerOpen || reveal > 0
  implicitWidth: panelWidth
  implicitHeight: Math.min(panelMaxHeight, contentColumn.implicitHeight + verticalInset)

  readonly property real maxListHeight: panelMaxHeight - verticalInset
    - headerRow.implicitHeight - contentColumn.spacing

  NumberAnimation {
    id: revealOpen
    target: root
    property: "reveal"
    to: 1
    duration: 150
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: revealClose
    target: root
    property: "reveal"
    to: 0
    duration: 99
    easing.type: Easing.InCubic
  }

  onCenterOpenChanged: {
    if (centerOpen) {
      revealClose.stop()
      revealOpen.restart()
    } else {
      revealOpen.stop()
      revealClose.restart()
    }
  }

  BorderSurface {
    id: card

    anchors.fill: parent
    color: Color.popups.background
    borderSpec: root.cardBorderSpec
    radius: Style.cornerRadius
    opacity: root.reveal
    scale: 0.96 + 0.04 * root.reveal
    transformOrigin: Item.TopRight

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
    }

    ColumnLayout {
      id: contentColumn
      anchors.fill: parent
      anchors.topMargin: card.contentTopInset
      anchors.rightMargin: card.contentRightInset
      anchors.bottomMargin: card.contentBottomInset
      anchors.leftMargin: card.contentLeftInset
      spacing: Style.space(8)

      RowLayout {
        id: headerRow
        Layout.fillWidth: true
        Layout.topMargin: root.panelPadding
        Layout.leftMargin: root.panelPadding
        Layout.rightMargin: root.panelPadding
        spacing: Style.space(6)

        Text {
          Layout.fillWidth: true
          text: "Notifications"
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
          elide: Text.ElideRight
        }

        Button {
          iconName: service.doNotDisturb
            ? "status/notifications-disabled-symbolic"
            : "apps/preferences-system-notifications-symbolic"
          text: "DND"
          active: service.doNotDisturb
          foreground: root.foreground
          fontFamily: root.fontFamily
          fontSize: Style.font.bodySmall
          onClicked: service.setDoNotDisturb(!service.doNotDisturb)
        }

        Button {
          iconName: "actions/edit-clear-all-symbolic"
          text: "Clear"
          enabled: service.hasHistory
          foreground: root.foreground
          fontFamily: root.fontFamily
          fontSize: Style.font.bodySmall
          onClicked: service.clearHistory()
        }

        Button {
          iconName: "ui/window-close-symbolic"
          foreground: root.foreground
          fontFamily: root.fontFamily
          fontSize: Style.font.bodySmall
          onClicked: service.setCenterOpen(false)
        }
      }

      Text {
        Layout.fillWidth: true
        Layout.leftMargin: root.panelPadding
        Layout.rightMargin: root.panelPadding
        Layout.bottomMargin: root.panelPadding
        visible: !service.hasHistory
        text: "No notifications yet"
        horizontalAlignment: Text.AlignHCenter
        color: root.foreground
        opacity: 0.5
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
      }

      ListView {
        id: list

        Layout.fillWidth: true
        Layout.leftMargin: root.panelPadding
        Layout.rightMargin: root.panelPadding
        Layout.bottomMargin: root.panelPadding
        Layout.preferredHeight: Math.min(contentHeight, root.maxListHeight)
        visible: service.hasHistory
        clip: true
        spacing: Style.space(6)
        model: service.historyModel
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
          id: centerSlot

          required property int originalId
          required property string app
          required property string appIcon
          required property string summary
          required property string body
          required property string image
          required property string glyph
          required property string execArgv
          required property int urgency
          required property double timestamp

          readonly property var entry: ({
            originalId: centerSlot.originalId,
            app: centerSlot.app,
            appIcon: centerSlot.appIcon,
            summary: centerSlot.summary,
            body: centerSlot.body,
            image: centerSlot.image,
            glyph: centerSlot.glyph,
            execArgv: centerSlot.execArgv,
            urgency: centerSlot.urgency,
            timestamp: centerSlot.timestamp
          })

          width: ListView.view.width
          height: card.implicitHeight

          NotificationCard {
            id: card

            width: parent.width
            app: centerSlot.app
            appIcon: centerSlot.appIcon
            summary: centerSlot.summary
            body: centerSlot.body
            image: centerSlot.image
            glyph: centerSlot.glyph
            urgency: centerSlot.urgency
            timestamp: centerSlot.timestamp
            cornerRadius: Style.cornerRadius
            fontFamily: root.fontFamily

            onCloseRequested: service.dismissHistoryEntry(centerSlot.entry)
            onCardClicked: service.invokeHistoryDefault(centerSlot.entry)
          }
        }
      }
    }
  }
}
