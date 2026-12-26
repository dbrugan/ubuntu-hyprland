import QtQuick
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

// GNOME-style dynamic workspace indicator: one dot per workspace id in
// 1..maxId, so the strip grows and shrinks with the live workspace set, and
// the focused dot stretches into a pill. Dots for ids with no live
// workspace render dimmed, which is how a closed gap reads until its
// workspace comes back.
BarWidget {
  id: root
  moduleName: "ubuntu.workspaces"

  function workspaceById(id) {
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      if (values[i].id === id) return values[i]
    }

    return null
  }

  // The dynamic range: every id from 1 up to the highest live one. Hyprland
  // keeps special workspaces negative, so they never extend the range.
  function maxWorkspaceId() {
    var max = 1
    var values = Hyprland.workspaces.values

    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id > max) max = id
    }

    return max
  }

  function workspaceIds() {
    var ids = []
    for (var id = 1; id <= maxWorkspaceId(); id++) ids.push(id)
    return ids
  }

  // Route focus through the Lua dispatcher the keybindings use, so
  // workspace rules and focus hooks keep applying. "e+1"/"e-1" step between
  // existing workspaces, matching SUPER+TAB.
  function focusWorkspace(id) {
    if (!root.bar) return
    root.bar.run("hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ workspace = \"" + id + "\" })"))
  }

  function focusRelativeWorkspace(step) {
    if (!root.bar) return
    var relative = step < 0 ? "e-1" : "e+1"
    root.bar.run("hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ workspace = \"" + relative + "\" })"))
  }

  readonly property color dotColor: root.bar ? root.bar.barForeground : Color.foreground
  readonly property real dotSize: Style.spaceReal(8)
  readonly property real pillLength: Style.spaceReal(24)
  readonly property real dotSpacing: Style.spaceReal(4)
  readonly property real sidePadding: Style.spaceReal(5)

  implicitWidth: root.vertical
    ? root.barSize
    : horizontalRow.implicitWidth + sidePadding * 2
  implicitHeight: root.vertical
    ? verticalColumn.implicitHeight + sidePadding * 2
    : root.barSize

  // Quickshell 0.3.2 does not always refresh the workspace list on raw
  // compositor events, and the range is derived from that list, so nudge it
  // here the way the reference bar does.
  Connections {
    target: Hyprland
    function onRawEvent(event) { Hyprland.refreshWorkspaces() }
  }

  // Hover backdrop. The dots are plain shapes rather than WidgetButtons, so
  // the widget paints its own hover affordance over the whole strip.
  Rectangle {
    anchors.fill: parent
    radius: Math.min(width, height) / 2
    color: hover.hovered ? Style.hoverFillFor(root.dotColor, Color.accent) : "transparent"

    Behavior on color {
      ColorAnimation { duration: 140; easing.type: Easing.OutCubic }
    }
  }

  HoverHandler { id: hover }

  // Wheel-only overlay, topmost so the strip scrolls workspaces from anywhere
  // over it. Qt.NoButton keeps it out of the way of the dots' clicks and the
  // bar's module drag.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: function(wheel) {
      root.focusRelativeWorkspace(wheel.angleDelta.y > 0 ? -1 : 1)
    }
  }

  Row {
    id: horizontalRow
    anchors.centerIn: parent
    visible: !root.vertical
    spacing: root.dotSpacing

    Repeater {
      model: root.workspaceIds()

      WorkspaceDot {}
    }
  }

  Column {
    id: verticalColumn
    anchors.centerIn: parent
    visible: root.vertical
    spacing: root.dotSpacing

    Repeater {
      model: root.workspaceIds()

      WorkspaceDot {}
    }
  }

  component WorkspaceDot: Rectangle {
    id: dot

    required property int modelData
    readonly property var workspace: root.workspaceById(modelData)
    readonly property bool focused: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData
    readonly property bool occupied: workspace !== null

    width: focused ? (root.vertical ? root.dotSize : root.pillLength) : root.dotSize
    height: focused ? (root.vertical ? root.pillLength : root.dotSize) : root.dotSize
    radius: root.dotSize / 2
    color: root.dotColor
    opacity: focused ? 1.0 : (occupied ? 0.8 : 0.25)

    Behavior on width {
      NumberAnimation { duration: 150; easing.type: Easing.InOutQuad }
    }

    Behavior on height {
      NumberAnimation { duration: 150; easing.type: Easing.InOutQuad }
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton
      cursorShape: Qt.PointingHandCursor
      hoverEnabled: true
      onClicked: root.focusWorkspace(dot.modelData)
    }
  }
}
