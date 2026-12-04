import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui as Ui

// A label on horizontal bars, a compact folder on vertical bars. The popup
// and all navigation live in Panel.qml, loaded once and kept
// alive so reopening is instant.
Ui.BarWidget {
  id: root
  moduleName: "omarchy-columns"

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string label: strings.t("bar.label", "Files")

  // Shape contract used by the shell's summon/hide/toggle routing: the bar
  // host looks for open/close/opened on the bar-widget root.
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false

  function open() {
    if (panelLoader.item) panelLoader.item.open()
  }

  function close() {
    if (panelLoader.item) panelLoader.item.close()
  }

  function togglePanel() {
    if (panelLoader.item) panelLoader.item.toggle()
  }

  readonly property bool popoutSwitchClosing: panelLoader.item
    ? panelLoader.item.popoutSwitchClosing === true
    : false

  function closeForPopoutSwitch() {
    if (panelLoader.item) panelLoader.item.closeForPopoutSwitch()
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  // The panel disables the base Panel IPC so this is the only handler for the
  // target. A keybinding can then run:
  //   omarchy-shell omarchy-columns toggle
  IpcHandler {
    target: "omarchy-columns"

    function open(): void { root.open() }
    function close(): void { root.close() }
    function hide(): void { root.close() }
    function show(): void { root.open() }
    function toggle(): void { root.togglePanel() }
  }

  Ui.WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.vertical ? "\uf07b" : root.label
    labelVisible: true
    // Match the host's cross-axis size; use the shell's normal icon slot on
    // left/right bars. There is no inline expansion to anchor to fixedEdge:
    // KeyboardPanel positions the popup from this button on every bar edge.
    fixedWidth: root.vertical ? root.barSize : -1
    fixedHeight: root.vertical ? Style.bar.iconSlot : -1
    active: root.opened
    tooltipText: strings.t("bar.tooltip", "Browse files by columns")

    onPressed: function(button) {
      if (button === Qt.MiddleButton) root.open()
      else if (button === Qt.LeftButton) root.togglePanel()
      else root.open()
    }
  }
}
