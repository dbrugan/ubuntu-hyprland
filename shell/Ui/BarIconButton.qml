import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

WidgetButton {
  id: root

  property Component iconComponent: null
  // Yaru artwork, rendered through the icon canvas' Loader and tinted to the
  // button color (see Ui/YaruIcon.qml). `iconName` is a Yaru-relative path
  // such as "status/audio-volume-high-symbolic"; `iconSource` takes an
  // explicit URL for anything outside the Yaru tree. Both fall back to the
  // `text` glyph when empty, so existing glyph buttons are untouched.
  property url iconSource: ""
  property string iconName: ""
  readonly property url resolvedIconSource: root.iconSource.toString() !== ""
    ? root.iconSource
    : (root.iconName !== "" ? Yaru.iconUrl(root.iconName) : "")
  property real slotSize: Style.bar.iconSlot
  property real opticalSize: Style.bar.iconCanvas
  property bool debugOpticalBounds: Quickshell.env("OMARCHY_DEBUG_BAR_ICONS") === "1"
  readonly property real opticalCenterErrorX: glyph.visible ? glyph.paintedCenterX - opticalCanvas.width / 2 : 0
  readonly property real glyphPaintedWidth: glyph.visible ? glyph.tightWidth : 0
  readonly property real glyphBaselineY: glyph.visible ? glyph.baselineY : 0
  readonly property int glyphFontSize: glyph.visible ? glyph.renderedFontSize : 0

  labelVisible: false
  iconComponent: resolvedIconSource.toString() !== "" ? yaruIconComponent : null
  hasVisualContent: text !== "" || iconComponent !== null

  Component {
    id: yaruIconComponent

    YaruIcon {
      anchors.fill: parent
      source: root.resolvedIconSource
      color: root.active && root.useActiveColor ? root.activeColor : root.foreground
    }
  }
  fontSize: Style.bar.iconFont
  fixedWidth: vertical ? -1 : slotSize
  fixedHeight: vertical ? slotSize : -1

  Item {
    id: opticalCanvas
    anchors.centerIn: parent
    width: root.opticalSize
    height: root.opticalSize

    OpticalGlyph {
      id: glyph
      anchors.fill: parent
      visible: root.iconComponent === null
      text: root.text
      fontFamily: root.fontFamily
      fontSize: root.fontSize
      color: root.active && root.useActiveColor ? root.activeColor : root.foreground
      rotation: root.textRotation
      debugBounds: root.debugOpticalBounds
    }

    Loader {
      anchors.fill: parent
      visible: root.iconComponent !== null
      sourceComponent: root.iconComponent
    }

    Rectangle {
      visible: root.debugOpticalBounds && root.iconComponent !== null
      anchors.fill: parent
      color: "transparent"
      border.width: 1
      border.color: "#4488ff"
    }
  }

  Rectangle {
    visible: root.debugOpticalBounds
    anchors.fill: parent
    color: "transparent"
    border.width: 1
    border.color: "#ff4455"
  }
}
