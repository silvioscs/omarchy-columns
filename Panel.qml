import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Column-view browser. The bar label lives in BarWidget.qml; this is
// the popup, the navigation state machine, and the action that hands the
// destination to the desktop.
Panel {
  id: root
  moduleName: "omarchy-columns"

  // Injected by BarWidget.injectPanel().
  property var anchorItem: null
  property var hostWidget: null

  Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  readonly property string homePath: Quickshell.env("HOME") || "/"
  readonly property int columnGap: Style.space(6)
  readonly property int desiredContentWidth: Style.space(570)
  readonly property int desiredContentHeight: Style.space(430)

  // The column list and its selection are parallel arrays. Replacing them,
  // rather than mutating in place, is what makes the Repeater and the row
  // highlights update.
  property var columns: [root.homePath]
  property var selection: [""]
  property int activeColumn: 0
  property string filter: ""
  // Set when a folder is opened with Right so the new column can highlight its
  // first entry as soon as FolderListModel finishes loading it.
  property int pendingSelectFirst: -1

  readonly property real columnWidth: Math.max(
    Style.space(120),
    Math.floor((columnsFlick.width - root.columnGap * 2) / 3)
  )

  function activePane() {
    return columnRepeater.itemAt(root.activeColumn)
  }

  function setSelection(column, name) {
    var next = root.selection.slice()
    while (next.length <= column) next.push("")
    next[column] = name
    root.selection = next
  }

  function selectedEntry() {
    var pane = activePane()
    if (!pane) return null
    var row = pane.indexOf(root.selection[root.activeColumn])
    return row >= 0 ? pane.entries[row] : null
  }

  function resetBrowser() {
    root.columns = [root.homePath]
    root.selection = [""]
    root.activeColumn = 0
    root.filter = ""
    root.pendingSelectFirst = -1
    Qt.callLater(root.ensureColumnVisible)
  }

  function applyPendingSelectFirst(column) {
    if (root.pendingSelectFirst !== column) return
    var pane = columnRepeater.itemAt(column)
    if (!pane || pane.entries.length === 0) return
    root.pendingSelectFirst = -1
    setSelection(column, pane.entries[0].name)
  }

  function ensureColumnVisible() {
    if (!columnsFlick) return
    var x = root.activeColumn * (root.columnWidth + root.columnGap)
    var left = columnsFlick.contentX
    var right = left + columnsFlick.width
    var target = left
    if (x < left) target = x
    else if (x + root.columnWidth > right) target = x + root.columnWidth - columnsFlick.width
    var maximum = Math.max(0, columnsFlick.contentWidth - columnsFlick.width)
    columnsFlick.contentX = Math.max(0, Math.min(target, maximum))
  }

  function selectRow(column, rowIndex) {
    var pane = columnRepeater.itemAt(column)
    if (!pane || rowIndex < 0 || rowIndex >= pane.entries.length) return
    if (column !== root.activeColumn) root.filter = ""
    root.activeColumn = column
    setSelection(column, pane.entries[rowIndex].name)
  }

  function activateRow(column, rowIndex) {
    selectRow(column, rowIndex)
    commit()
  }

  function moveCursor(delta) {
    var pane = activePane()
    if (!pane || pane.entries.length === 0) return
    var row = pane.indexOf(root.selection[root.activeColumn])
    if (row < 0) row = delta >= 0 ? 0 : pane.entries.length - 1
    else row = Math.max(0, Math.min(pane.entries.length - 1, row + delta))
    setSelection(root.activeColumn, pane.entries[row].name)
  }

  function movePage(direction) {
    var pane = activePane()
    if (!pane || pane.entries.length === 0) return
    var step = Math.max(3, Math.floor(pane.height / pane.rowHeight) - 1)
    var row = pane.indexOf(root.selection[root.activeColumn])
    if (row < 0) row = direction > 0 ? 0 : pane.entries.length - 1
    else row = Math.max(0, Math.min(pane.entries.length - 1, row + direction * step))
    setSelection(root.activeColumn, pane.entries[row].name)
  }

  function jumpTo(edge) {
    var pane = activePane()
    if (!pane || pane.entries.length === 0) return
    setSelection(root.activeColumn, pane.entries[edge === "start" ? 0 : pane.entries.length - 1].name)
  }

  function appendFilter(text) {
    if (!text) return
    if (root.activeColumn < root.columns.length - 1) {
      root.columns = root.columns.slice(0, root.activeColumn + 1)
      root.selection = root.selection.slice(0, root.activeColumn + 1)
    }
    root.filter = root.filter + text
    Qt.callLater(root.selectFirstMatch)
  }

  function selectFirstMatch() {
    var pane = activePane()
    if (!pane) return
    setSelection(root.activeColumn, pane.entries.length > 0 ? pane.entries[0].name : "")
  }

  function parentPath(path) {
    if (!path || path === "/") return "/"
    var parts = String(path).split("/")
    parts.pop()
    var parent = parts.join("/")
    return parent === "" ? "/" : parent
  }

  function baseName(path) {
    var parts = String(path || "").split("/")
    while (parts.length > 0 && parts[parts.length - 1] === "") parts.pop()
    return parts.length > 0 ? parts[parts.length - 1] : ""
  }

  function enterSelectedFolder() {
    var entry = selectedEntry()
    if (!entry || !entry.isDir) return
    root.filter = ""
    root.columns = root.columns.slice(0, root.activeColumn + 1).concat([entry.path])
    root.selection = root.selection.slice(0, root.activeColumn + 1).concat([""])
    root.activeColumn = root.activeColumn + 1
    root.pendingSelectFirst = root.activeColumn
  }

  function goBack() {
    if (root.activeColumn > 0) {
      root.filter = ""
      root.pendingSelectFirst = -1
      root.columns = root.columns.slice(0, root.activeColumn)
      root.selection = root.selection.slice(0, root.activeColumn)
      root.activeColumn = root.activeColumn - 1
      return
    }

    var current = root.columns[0] || root.homePath
    var parent = parentPath(current)
    if (parent !== current) {
      root.filter = ""
      root.pendingSelectFirst = -1
      root.columns = [parent]
      // Keep the folder we came from highlighted in the parent column.
      root.selection = [baseName(current)]
      root.activeColumn = 0
    }
  }

  function commit() {
    var entry = selectedEntry()
    if (!entry) return
    root.close()
    if (entry.isDir)
      Util.execArgv(["uwsm-app", "--", "nautilus", "--new-window", entry.path])
    else
      Util.execArgv(["uwsm-app", "--", "xdg-open", entry.path])
  }

  function handleKey(event) {
    if (event.key === Qt.Key_Escape) {
      if (root.filter !== "") root.filter = ""
      else root.close()
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_Down) {
      moveCursor(1)
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_Up) {
      moveCursor(-1)
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_Right) {
      enterSelectedFolder()
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_Left || event.key === Qt.Key_Backspace) {
      goBack()
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      commit()
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_Home) {
      jumpTo("start")
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_End) {
      jumpTo("end")
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_PageUp) {
      movePage(-1)
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_PageDown) {
      movePage(1)
      event.accepted = true
      return
    }

    var blocked = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)
    if (!blocked && event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
      appendFilter(event.text)
      event.accepted = true
    }
  }


  onOpenedChanged: {
    if (opened) resetBrowser()
  }
  onActiveColumnChanged: Qt.callLater(root.ensureColumnVisible)
  onColumnsChanged: Qt.callLater(root.ensureColumnVisible)

  KeyboardPanel {
    id: popup
    anchorItem: root.anchorItem
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyArea
    contentWidth: popup.fittedContentWidth(
      root.desiredContentWidth + popup.padding * 2 + Style.space(4)
    )
    contentHeight: popup.fittedContentHeight(root.desiredContentHeight, Style.space(680))

    FocusScope {
      id: keyArea
      anchors.fill: parent
      focus: true
      Keys.priority: Keys.BeforeItem
      Keys.onPressed: function(event) { root.handleKey(event) }

      Flickable {
        id: columnsFlick
        anchors.fill: parent
        contentWidth: columnsRow.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentWidth > width
        clip: true

        Behavior on contentX {
          NumberAnimation {
            duration: Style.duration(160)
            easing.type: Easing.Bezier
            easing.bezierCurve: Style.easeOut
          }
        }

        Row {
          id: columnsRow
          height: columnsFlick.height
          spacing: root.columnGap

          Repeater {
            id: columnRepeater
            model: root.columns

            delegate: ColumnPane {
              required property int index
              required property string modelData

              width: root.columnWidth
              height: columnsRow.height
              path: modelData
              columnIndex: index
              active: index === root.activeColumn
              selectedName: root.selection[index] || ""
              filter: index === root.activeColumn ? root.filter : ""
              emptyText: strings.t("panel.empty", "Empty folder")

              Component.onCompleted: root.applyPendingSelectFirst(index)
              onEntriesChanged: root.applyPendingSelectFirst(index)
              onRowClicked: function(rowIndex) { root.selectRow(columnIndex, rowIndex) }
              onRowActivated: function(rowIndex) { root.activateRow(columnIndex, rowIndex) }
            }
          }
        }
      }

      // The only piece of chrome in the popup: what is being filtered. It
      // floats over the bottom of the active column so the fixed popup size
      // never changes while typing.
      Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: Style.space(8)
        anchors.bottomMargin: Style.space(8)
        height: filterLabel.implicitHeight + Style.space(6)
        width: Math.min(parent.width - Style.space(16), filterLabel.implicitWidth + Style.space(16))
        radius: height / 2
        visible: root.filter !== ""
        color: Util.alpha(Commons.Color.popups.text, 0.10)
        border.width: 1
        border.color: Util.alpha(Commons.Color.popups.text, 0.18)
        z: 20

        Text {
          id: filterLabel
          anchors.centerIn: parent
          width: parent.width - Style.space(12)
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: strings.t("panel.filter", "Filter") + ": " + root.filter
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }
}
