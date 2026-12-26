import QtQuick
import qs.Commons
import qs.Ui

// Caffeine: keeps the session awake with one click. A dedicated always-on
// bar button (GNOME's caffeine extension shape) instead of the old hidden
// StayAwake indicator, driving the same ubuntu.idle stay-awake state the
// indicator did: while it is on, the idle service never starts the
// screensaver/lock cycle.
BarWidget {
  id: root
  moduleName: "ubuntu.caffeine"

  readonly property var idleService: bar?.shell?.firstPartyServiceFor("ubuntu.idle")
  readonly property bool stayAwake: idleService ? idleService.stayAwake : false

  // setIdleEnabled(true) means "let the session idle again", which flips
  // stay-awake off; passing the current stayAwake value therefore toggles.
  function toggle() {
    if (!idleService) return
    idleService.setIdleEnabled(root.stayAwake)
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconName: root.stayAwake
      ? "status/my-caffeine-on-symbolic"
      : "status/my-caffeine-off-symbolic"
    tooltipText: root.stayAwake
      ? "Allow idle lock and screensaver"
      : "Stay awake"
    onPressed: function(b) { root.toggle() }
  }
}
