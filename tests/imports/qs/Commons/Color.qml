pragma Singleton
import QtQuick
QtObject {
  readonly property color foreground: "white"
  readonly property color accent: "blue"
  readonly property color urgent: "red"
  readonly property var popups: ({ text: "white" })
}
