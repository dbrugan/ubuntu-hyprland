import QtQuick
import Qt5Compat.GraphicalEffects
import qs.Commons

// Single-color icon drawn from a Yaru SVG. Yaru's symbolic icons ship with
// their own fill colors, but the bar and panels need icons that track the
// theme foreground exactly, so the source renders as an alpha mask and
// ColorOverlay repaints it: the tint comes out exact regardless of the
// artwork's own strokes.
//
// Use `name` for a Yaru-relative path ("status/audio-volume-high-symbolic")
// or `source` for an explicit URL. Sizing follows the parent when this item
// is anchored to one (bar buttons fill the icon canvas); set `size` when
// the icon stands alone in a row or pill.
Item {
  id: root

  property url source: ""
  property string name: ""
  property color color: Color.foreground
  property real size: 0

  readonly property url effectiveSource: root.source.toString() !== ""
    ? root.source
    : (root.name !== "" ? Yaru.iconUrl(root.name) : "")

  visible: effectiveSource.toString() !== ""
  implicitWidth: size > 0 ? size : (parent ? parent.width : 0)
  implicitHeight: size > 0 ? size : (parent ? parent.height : 0)

  Image {
    id: sourceImage
    anchors.fill: parent
    visible: false
    source: root.effectiveSource
    sourceSize.width: Math.max(1, Math.round(root.width * (Screen.devicePixelRatio || 1)))
    sourceSize.height: Math.max(1, Math.round(root.height * (Screen.devicePixelRatio || 1)))
    smooth: true

    onStatusChanged: if (status === Image.Error && root.visible)
      console.warn("Yaru icon missing:", root.effectiveSource)
  }

  ColorOverlay {
    anchors.fill: parent
    source: sourceImage
    color: root.color
  }
}
