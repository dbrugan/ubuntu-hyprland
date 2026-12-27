import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Ui
import qs.Commons

// Session bar button and popup: lock, logout, reboot, shutdown. Every row
// runs the existing ub-system-* command so there is no duplicate shutdown
// plumbing — the commands close windows and shut down the session themselves.
Panel {
  id: root
  moduleName: "ubuntu.session"
  ipcTarget: "ubuntu.session"
  manageIpc: false

  function run(command) {
    root.bar.run(command)
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconName: "actions/system-shutdown-symbolic"
    tooltipText: "Lock · Log out · Reboot · Shut down"
    onPressed: function(b) {
      if (root.opened) root.close()
      else root.open()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) root.cursorActive = true
        if (dy !== 0) root.selectedIndex = Math.max(0, Math.min(3, root.selectedIndex + dy))
      }
      onActivateRequested: if (root.cursorActive) root.activateSelected()
      onCloseRequested: root.close()
    }

    property int selectedIndex: 0
    property bool cursorActive: false

    function activateSelected() {
      if (root.selectedIndex === 0) root.run("ub-system-lock")
      else if (root.selectedIndex === 1) root.run("ub-system-logout")
      else if (root.selectedIndex === 2) root.run("ub-system-reboot")
      else if (root.selectedIndex === 3) root.run("ub-system-shutdown")
      root.close()
    }

    Column {
      id: column
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      spacing: Style.space(10)

      BorderSurface {
        id: headerBackground
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: header.implicitHeight + Style.space(2)
        color: Style.normalFillFor(root.barForeground)
        borderSpec: Border.controlSpec("normal", root.barForeground, Color.accent)
        radius: Style.cornerRadius
        z: -1

        Item {
          id: header
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          anchors.leftMargin: Style.spacing.controlPaddingX
          anchors.rightMargin: Style.spacing.controlPaddingX
          anchors.topMargin: Style.spacing.controlPaddingY
          anchors.bottomMargin: Style.spacing.controlPaddingY

          Text {
            text: "Session"
            color: root.barForeground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.title
            font.bold: true
          }
        }
      }

      SessionRow {
        index: 0
        name: "Lock"
        iconName: "actions/system-lock-screen-symbolic"
        tooltip: "Lock the screen and turn off the display"
        active: root.selectedIndex === 0 && root.cursorActive
        onActivate: root.run("ub-system-lock")
      }

      SessionRow {
        index: 1
        name: "Log out"
        iconName: "actions/system-log-out-symbolic"
        tooltip: "Close windows and end the session"
        active: root.selectedIndex === 1 && root.cursorActive
        onActivate: root.run("ub-system-logout")
      }

      SessionRow {
        index: 2
        name: "Reboot"
        iconName: "actions/system-reboot-symbolic"
        tooltip: "Reboot after closing application windows"
        active: root.selectedIndex === 2 && root.cursorActive
        onActivate: root.run("ub-system-reboot")
      }

      SessionRow {
        index: 3
        name: "Shut down"
        iconName: "actions/system-shutdown-symbolic"
        tooltip: "Power off after closing application windows"
        active: root.selectedIndex === 3 && root.cursorActive
        onActivate: root.run("ub-system-shutdown")
      }
    }
  }

  // One row of the session menu: an icon, a label, and hover/cursor state.
  // Activating runs its command and closes the panel.
  component SessionRow: BorderSurface {
    id: sessionRow

    property int index: 0
    property string name: ""
    property string iconName: ""
    property string tooltip: ""
    property bool active: false

    signal activate()

    property real size: Style.space(28)
    property bool hovered: false

    implicitWidth: row.implicitWidth
    implicitHeight: size

    color: active || hovered
      ? Style.selectedFillFor(root.barForeground, Color.accent)
      : "transparent"
    borderSpec: active || hovered
      ? Border.controlSpec("hover-cursor", root.barForeground, Color.accent)
      : Border.none()
    radius: Style.cornerRadius

    Behavior on color { ColorAnimation { duration: 60 } }

    RowLayout {
      id: row
      anchors.fill: parent
      anchors.leftMargin: Style.spacing.controlPaddingX
      anchors.rightMargin: Style.spacing.controlPaddingX
      spacing: Style.spacing.controlGap

      YaruIcon {
        name: sessionRow.iconName
        size: sessionRow.size
        color: sessionRow.active ? Color.accent : root.barForeground
        Layout.alignment: Qt.AlignVCenter
      }

      Text {
        text: sessionRow.name
        color: sessionRow.active ? Color.accent : root.barForeground
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.body
        Layout.alignment: Qt.AlignVCenter
      }

      Item { Layout.fillWidth: true }

      Text {
        text: sessionRow.tooltip
        visible: sessionRow.active
        color: sessionRow.active ? Color.accent : Qt.darker(root.barForeground, 1.4)
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.caption
        Layout.alignment: Qt.AlignVCenter
      }
    }

    HoverHandler {
      onHoveredChanged: {
        sessionRow.hovered = hovered
        if (hovered) {
          root.cursorActive = true
          root.selectedIndex = sessionRow.index
        } else {
          root.cursorActive = false
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton
      onClicked: sessionRow.activate()
    }
  }
}
