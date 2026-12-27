import QtQuick
import qs.Commons
import qs.Ui

// The notification bell. Left-click toggles the notification center, and
// right-click flips do-not-disturb. Bell icon, unread badge, and center state
// all come from the shared ubuntu.notifications service instance, so every
// monitor's bell stays in sync with the toasts, the center, and IPC.
BarWidget {
  id: root
  moduleName: "ubuntu.notifications"

  readonly property var service: bar?.shell?.firstPartyServiceFor("ubuntu.notifications")

  // Panel-router contract (Bar.findPanelWidget): exposing open/close/toggle
  // plus `opened` lets `ub-shell shell toggle ubuntu.notifications` and the
  // panel hotkeys drive the same service state the bell button flips.
  function open() { if (service) service.setCenterOpen(true) }
  function close() { if (service) service.setCenterOpen(false) }
  function toggle() { if (service) service.toggleCenter() }
  readonly property bool opened: service ? service.centerOpen : false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconName: root.service && root.service.doNotDisturb
      ? "status/notifications-disabled-symbolic"
      : "apps/preferences-system-notifications-symbolic"
    tooltipText: root.service && root.service.doNotDisturb
      ? "Notifications silenced — right-click to let them through"
      : "Notifications — right-click silences them"
    onPressed: function(b) {
      if (!root.service) return
      if (b === Qt.RightButton) root.service.setDoNotDisturb(!root.service.doNotDisturb)
      else root.toggle()
    }
  }

  // Unread badge: a small accent pill carrying the count, pinned over the
  // bell's top-right corner.
  Rectangle {
    visible: root.service && root.service.unread > 0
    anchors.top: button.top
    anchors.right: button.right
    anchors.topMargin: Style.space(1)
    anchors.rightMargin: Style.space(1)
    width: Math.max(height, badgeText.implicitWidth + Style.spaceReal(6))
    height: badgeText.implicitHeight + Style.spaceReal(4)
    radius: height / 2
    color: Color.accent

    Text {
      id: badgeText
      anchors.centerIn: parent
      text: root.service && root.service.unread > 99 ? "99+" : String(root.service ? root.service.unread : 0)
      color: Color.background
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.caption
      font.bold: true
    }
  }
}
