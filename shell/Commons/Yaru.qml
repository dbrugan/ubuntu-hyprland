pragma Singleton

import QtQuick

// Locates Yaru artwork for the shell's iconography. Yaru's symbolic SVGs
// are tinted at draw time (see Ui/YaruIcon.qml), so the theme's own palette
// never matters — only the shapes do, which is why the base Yaru directory
// is used even when the user's icon theme is Yaru-dark.
//
// Paths are the icon-theme-relative directory plus file stem, e.g.
// "status/audio-volume-high-symbolic". Referencing the SVGs by explicit
// path (rather than Quickshell.iconPath) keeps rendering from depending on
// the icon theme being installed or selected.
QtObject {
  readonly property string iconRoot: "/usr/share/icons/Yaru/scalable"

  function iconUrl(name) {
    return "file://" + iconRoot + "/" + String(name || "") + ".svg"
  }
}
