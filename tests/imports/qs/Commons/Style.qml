pragma Singleton
import QtQuick
QtObject {
  readonly property var spacing: ({ popupRowHeight: 28 })
  readonly property var font: ({ family: "sans-serif", body: 12, bodySmall: 11 })
  readonly property var easeOut: [0.16, 1, 0.3, 1, 1, 1]
  function space(n) { return n }
  function duration(n) { return 0 }
  function selectedFillFor(a, b, c) { return "#445566" }
  function hoverFillFor(a, b, c) { return "#334455" }
}
