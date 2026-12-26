import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons

// Floating application dock, ported from a personal Quickshell config. It is a
// first-party service: it owns one bottom layer-shell surface per monitor and
// stays out of the panel loader, because a dock is always-on chrome rather than
// something the shell summons.
//
// Behavior is deliberately GNOME-Dash-like: the dock is visible on an empty
// workspace, hides 500 ms after a window appears, and slides back when the
// pointer touches the bottom trigger strip. `dock_minimize` is the special
// workspace a running tile is parked on when it is clicked while focused.
Item {
  id: root

  // Injected by ub-shell (the first-party service loader).
  property var shell: null
  property var manifest: null

  // Fallback used when shell.json carries no `dock` block, mirroring the
  // built-in bar config in shell.qml. Keep in sync with config/ubuntu/shell.json.
  readonly property var builtinDockConfig: ({
    showOnFloating: true,
    apps: [
      { name: "Apps", glyph: "\uf31b", cmd: "ub menu summon apps", order: -1, action: true },
      { name: "Kitty", icon: "kitty", cmd: "kitty", order: 0 },
      { name: "Files", icon: "org.gnome.Nautilus", cmd: "nautilus", order: 1 },
      { name: "Firefox", icon: "firefox", cmd: "firefox", order: 2 },
      { name: "Obsidian", icon: "obsidian", cmd: "obsidian", order: 3 }
    ]
  })

  // The dock's subtree of shell.json. A user config wins over the bundled
  // default, but an absent `apps` list falls back rather than yielding an
  // invisible dock on first run.
  readonly property var dockConfig: {
    var configured = shell && shell.shellConfig && Util.isPlainObject(shell.shellConfig.dock)
      ? shell.shellConfig.dock : null
    if (!configured) return root.builtinDockConfig
    var apps = Array.isArray(configured.apps) && configured.apps.length > 0
      ? configured.apps : root.builtinDockConfig.apps
    return {
      showOnFloating: configured.showOnFloating !== undefined
        ? configured.showOnFloating === true : root.builtinDockConfig.showOnFloating,
      apps: apps
    }
  }

  // True when a workspace holding only floating windows still counts as empty,
  // so the dock stays out until a tiled window appears.
  readonly property bool showOnFloating: dockConfig.showOnFloating === true

  // Normalized entries, sorted by `order`. Fields:
  //   name/cmd  - required launch identity
  //   icon      - theme icon name or absolute path (Image tile)
  //   glyph     - Nerd Font codepoint rendered instead of an icon (Text tile)
  //   action    - a command rather than an app: never "running", never minimized
  //   appId     - Wayland appId substring used to find the app's windows
  //   match     - title substring used instead of appId
  //   minimizable - false focuses without parking the window
  readonly property var orderedApps: {
    var apps = []
    var source = root.dockConfig.apps || []
    for (var i = 0; i < source.length; i++) {
      var app = source[i]
      if (!app || !app.cmd) continue
      apps.push({
        name: String(app.name || app.cmd),
        icon: String(app.icon || ""),
        glyph: String(app.glyph || ""),
        cmd: String(app.cmd),
        order: isFinite(Number(app.order)) ? Number(app.order) : 0,
        action: app.action === true,
        appId: String(app.appId || ""),
        match: String(app.match || ""),
        minimizable: app.minimizable !== false
      })
    }
    apps.sort(function(a, b) { return a.order - b.order })
    return apps
  }

  // Geometry follows the theme's spacing/font scale so the dock keeps its
  // proportions with the bar, menu, and panels.
  readonly property int gap: Style.space(8)
  readonly property int dockHeight: Style.space(72)
  readonly property int tileSize: Style.space(64)
  readonly property int iconSize: Style.space(48)
  readonly property int tileSpacing: Style.space(12)
  readonly property int edgePadding: Style.space(12)
  readonly property int dockRadius: Style.space(28)
  readonly property int tileRadius: Style.space(16)
  readonly property int indicatorSize: Math.max(2, Style.space(5))
  readonly property int surfaceHeight: Style.space(120)
  readonly property int triggerHeight: Math.max(1, Style.space(4))
  readonly property int triggerExtraWidth: Style.space(80)
  readonly property int hideOffset: Style.space(20)

  // First-party services receive the full shell, so the dock can reuse the
  // shared AppLibrary icon lookup and its filesystem fallback index.
  readonly property var appLibrary: root.shell && root.shell.appLibrary
    ? root.shell.appLibrary : null

  // Absolute paths, pre-formed URLs, and theme icon names all resolve the way
  // AppLibrary resolves menu icons, so a missing path degrades to the generic
  // executable icon instead of a blank tile. Use the shared implementation
  // first: Qt's themed lookup misses icons installed after the shell started,
  // while AppLibrary's icon index finds them on disk and re-evaluates bindings
  // once the scan completes.
  function iconSource(icon) {
    if (root.appLibrary) return root.appLibrary.iconSource(icon)
    var value = String(icon || "")
    if (value.length === 0) return Quickshell.iconPath("application-x-executable", true)
    if (value.indexOf("file://") === 0 || value.indexOf("image://") === 0) return value
    if (value.charAt(0) === "/") return Util.fileUrl(value)
    var themed = Quickshell.iconPath(value, true)
    if (themed.length > 0) return themed
    return Quickshell.iconPath("application-x-executable", true)
  }

  function toplevelAddress(toplevel) {
    if (!toplevel) return ""
    var addr = toplevel.lastIpcObject?.address
    if (!addr || addr === "0") addr = "0x" + toplevel.address
    return (addr && addr !== "0x0") ? addr : ""
  }

  function getToplevelsForApp(app) {
    var results = []
    if (app.action) return results
    for (const tl of Hyprland.toplevels.values) {
      var matched = false
      if (app.match) {
        matched = String(tl.title || "").toLowerCase().indexOf(app.match.toLowerCase()) !== -1
      } else if (app.appId) {
        matched = String(tl.wayland?.appId ?? "").toLowerCase().indexOf(app.appId.toLowerCase()) !== -1
      } else {
        var exe = app.cmd.split(/\s+/)[0].split("/").pop().replace(/\.[^/.]+$/, "").toLowerCase()
        var appId = String(tl.wayland?.appId ?? "").toLowerCase()
        var cls = String(tl.lastIpcObject?.class ?? "").toLowerCase()
        if (appId.indexOf(exe) !== -1 || cls.indexOf(exe) !== -1 || (cls && exe.indexOf(cls) !== -1)) matched = true
      }
      if (matched) results.push({ toplevel: tl })
    }
    return results
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: dockWindow
      required property var modelData
      screen: modelData

      anchors.bottom: true
      anchors.left: true
      anchors.right: true
      implicitHeight: root.surfaceHeight
      color: "transparent"
      exclusiveZone: -1

      WlrLayershell.namespace: "ub-dock"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore

      mask: Region {
        Region { item: triggerStrip }
        Region { item: dockBar }
      }

      property bool dockVisible: true
      property bool workspaceEmpty: true
      property string clientsJson: ""
      readonly property bool mouseOverDockArea: triggerHover.hovered || dockHover.hovered

      function showDockBar() {
        hideTimer.stop()
        dockVisible = true
      }

      function scheduleHide() {
        if (!workspaceEmpty) hideTimer.restart()
      }

      function checkWorkspaceEmpty() {
        var wsId = Hyprland.focusedWorkspace?.id
        if (wsId == null) return true
        try {
          var clients = JSON.parse(clientsJson || "[]")
          for (var i = 0; i < clients.length; i++) {
            var client = clients[i]
            if (client.workspace?.id !== wsId) continue
            if (root.showOnFloating && client.floating) continue
            return false
          }
        } catch (e) {}
        return true
      }

      function updateWorkspaceEmpty() {
        var wsId = Hyprland.focusedWorkspace?.id
        if (wsId == null) return

        var hasToplevels = false
        for (const tl of Hyprland.toplevels.values) {
          if (tl.workspace?.id === wsId) {
            hasToplevels = true
            break
          }
        }

        if (!hasToplevels) {
          if (workspaceEmpty !== true) workspaceEmpty = true
          return
        }

        if (!root.showOnFloating) {
          if (workspaceEmpty !== false) workspaceEmpty = false
          return
        }

        if (!clientsProcess.running) {
          clientsJson = ""
          clientsProcess.running = true
        }
      }

      // Click behavior, ported from the source dock: a running app on this
      // workspace is parked on `dock_minimize`, one parked there is brought
      // back, and an app with no windows is launched.
      function activateApp(app, toplevels) {
        if (app.action || toplevels.length === 0) {
          Quickshell.execDetached(app.cmd.split(/\s+/))
          return
        }

        var ws = Hyprland.focusedWorkspace?.id

        if (app.minimizable) {
          var anyOnCurrent = false
          var anyOnSpecial = false
          for (var i = 0; i < toplevels.length; i++) {
            var tws = toplevels[i].toplevel.workspace?.id
            if (tws === ws) anyOnCurrent = true
            if (tws != null && tws < 0) anyOnSpecial = true
          }

          if (anyOnCurrent) {
            for (var j = 0; j < toplevels.length; j++) {
              var tl = toplevels[j].toplevel
              if (tl.workspace?.id !== ws) continue
              var addr = root.toplevelAddress(tl)
              if (addr) {
                Hyprland.dispatch("focuswindow", "address:" + addr)
                Hyprland.dispatch("movetospecialworkspace", "dock_minimize")
              }
            }
            if (!workspaceEmpty) dockVisible = false
            return
          }

          if (anyOnSpecial) {
            for (var k = 0; k < toplevels.length; k++) {
              var tl2 = toplevels[k].toplevel
              if (tl2.workspace?.id == null || tl2.workspace.id >= 0) continue
              var addr2 = root.toplevelAddress(tl2)
              if (addr2) {
                Hyprland.dispatch("focuswindow", "address:" + addr2)
                Hyprland.dispatch("movetoworkspace", "" + (ws ?? 1))
              }
            }
            var restored = toplevels[0].toplevel
            var addr3 = root.toplevelAddress(restored)
            if (addr3) Hyprland.dispatch("focuswindow", "address:" + addr3)
            else if (restored.lastIpcObject?.class) Hyprland.dispatch("focuswindow", "class:" + restored.lastIpcObject.class)
            return
          }
        }

        var first = toplevels[0].toplevel
        var addr4 = root.toplevelAddress(first)
        if (addr4) Hyprland.dispatch("focuswindow", "address:" + addr4)
        else if (first.lastIpcObject?.class) Hyprland.dispatch("focuswindow", "class:" + first.lastIpcObject.class)
        if (!workspaceEmpty) dockVisible = false
      }

      Process {
        id: clientsProcess
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
          onStreamFinished: dockWindow.clientsJson = text
        }
      }

      onWorkspaceEmptyChanged: {
        if (workspaceEmpty) showDockBar()
        else scheduleHide()
      }

      onClientsJsonChanged: {
        if (clientsJson.length === 0) return
        var empty = checkWorkspaceEmpty()
        if (empty !== workspaceEmpty) workspaceEmpty = empty
      }

      Component.onCompleted: updateWorkspaceEmpty()

      Connections {
        target: Hyprland
        function onRawEvent(event) {
          if (["workspace", "workspacev2", "activewindow", "activewindowv2",
               "createworkspace", "createworkspacev2",
               "destroyworkspace", "destroyworkspacev2"].indexOf(event.name) !== -1) {
            updateWorkspaceEmpty()
          }
        }
      }

      Timer {
        id: hideTimer
        interval: 500
        repeat: false
        onTriggered: {
          if (dockWindow.workspaceEmpty || dockWindow.mouseOverDockArea) return
          dockWindow.dockVisible = false
        }
      }

      // Hover strip along the bottom edge. It is the only part of the surface
      // that is interactive while the dock is parked off-screen.
      Rectangle {
        id: triggerStrip
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: dockBar.horizontalCenter
        width: dockBar.width + root.triggerExtraWidth
        height: root.triggerHeight
        color: "transparent"

        HoverHandler {
          id: triggerHover
          onHoveredChanged: hovered ? dockWindow.showDockBar() : dockWindow.scheduleHide()
        }
      }

      Rectangle {
        id: dockBar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.gap - root.dockHeight - root.hideOffset

        implicitWidth: row.implicitWidth + root.edgePadding * 2
        implicitHeight: root.dockHeight

        color: Color.dock.background
        radius: root.dockRadius
        border.color: Color.dock.border
        border.width: 1

        states: State {
          name: "visible"
          when: dockWindow.dockVisible
          PropertyChanges {
            target: dockBar
            anchors.bottomMargin: root.gap
          }
        }

        transitions: Transition {
          NumberAnimation {
            property: "anchors.bottomMargin"
            duration: 200
            easing.type: Easing.InOutQuad
          }
        }

        HoverHandler {
          id: dockHover
          onHoveredChanged: hovered ? hideTimer.stop() : dockWindow.scheduleHide()
        }

        RowLayout {
          id: row
          anchors.centerIn: parent
          spacing: root.tileSpacing

          Repeater {
            model: root.orderedApps

            delegate: Item {
              implicitWidth: root.tileSize
              implicitHeight: root.tileSize

              readonly property var toplevels: root.getToplevelsForApp(modelData)
              readonly property bool isRunning: toplevels.length > 0

              HoverHandler {
                id: tileHover
              }

              Rectangle {
                anchors.fill: parent
                anchors.margins: Style.space(2)
                radius: root.tileRadius
                color: Color.dock.hover
                opacity: tileHover.hovered ? 1 : 0

                Behavior on opacity {
                  NumberAnimation { duration: 100 }
                }
              }

              TapHandler {
                acceptedButtons: Qt.LeftButton
                onSingleTapped: dockWindow.activateApp(modelData, toplevels)
              }

              Text {
                visible: modelData.glyph !== ""
                anchors.centerIn: parent
                text: modelData.glyph
                color: Color.dock.text
                font.family: Style.font.family
                font.pixelSize: root.iconSize
                textFormat: Text.PlainText
              }

              Image {
                visible: modelData.glyph === ""
                anchors.centerIn: parent
                width: root.iconSize
                height: root.iconSize
                source: visible ? root.iconSource(modelData.icon) : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
              }

              Rectangle {
                visible: isRunning
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -Style.space(2)
                width: root.indicatorSize
                height: root.indicatorSize
                radius: root.indicatorSize / 2
                color: Color.dock.indicator
              }
            }
          }
        }
      }
    }
  }
}
