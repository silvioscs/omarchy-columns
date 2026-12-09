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
  readonly property int preferredColumnWidth: Style.space(230)
  readonly property int desiredContentWidth: root.columns.length * root.preferredColumnWidth
    + Math.max(0, root.columns.length - 1) * root.columnGap
  property int desiredListHeight: Style.spacing.popupRowHeight + Style.space(8)
  readonly property int filterFooterHeight: root.filter !== "" ? Style.space(30) : 0
  readonly property int desiredContentHeight: root.desiredListHeight + root.filterFooterHeight

  // Replacing these parallel arrays updates bindings; syncColumns applies
  // only the changed suffix to the delegate model.
  property var columns: [root.homePath]
  property var selection: [""]
  property int activeColumn: 0
  property string filter: ""
  // Set when a folder is opened with Right so the new column can highlight its
  // first entry as soon as its directory page finishes loading.
  property int pendingSelectFirst: -1

  readonly property real columnWidth: Math.min(root.preferredColumnWidth, columnsFlick.width)

  function syncColumns() {
    var common = 0
    while (common < columnModel.count && common < root.columns.length
           && columnModel.get(common).directoryPath === root.columns[common]) common++
    if (columnModel.count > common) columnModel.remove(common, columnModel.count - common)
    for (var i = common; i < root.columns.length; i++)
      columnModel.append({ directoryPath: root.columns[i] })
  }

  function updateContentHeight() {
    var height = Style.spacing.popupRowHeight + Style.space(8)
    for (var i = 0; i < columnRepeater.count; i++) {
      var pane = columnRepeater.itemAt(i)
      if (pane) height = Math.max(height, pane.implicitHeight)
    }
    root.desiredListHeight = height
  }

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
    if (!pane || pane.loading) return null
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
    var name = pane.entries[rowIndex].name
    // Selecting a different branch invalidates every descendant column.
    if (root.selection[column] !== name) {
      root.pendingSelectFirst = -1
      root.columns = root.columns.slice(0, column + 1)
      root.selection = root.selection.slice(0, column + 1)
    }
    if (column !== root.activeColumn) root.filter = ""
    root.activeColumn = column
    setSelection(column, name)
  }

  function clickRow(column, rowIndex) {
    var pane = columnRepeater.itemAt(column)
    if (!pane || rowIndex < 0 || rowIndex >= pane.entries.length) return
    var entry = pane.entries[rowIndex]
    selectRow(column, rowIndex)
    if (entry.isDir) enterFolder(entry)
  }

  function activateRow(column, rowIndex) {
    var pane = columnRepeater.itemAt(column)
    if (!pane || rowIndex < 0 || rowIndex >= pane.entries.length) return
    var entry = pane.entries[rowIndex]
    selectRow(column, rowIndex)
    commitEntry(entry)
  }

  function pageColumn(column, previous) {
    var pane = columnRepeater.itemAt(column)
    if (!pane || pane.loading) return
    var cursor = previous ? pane.firstCursor : pane.lastCursor
    var query = pane.displayedFilter
    root.pendingSelectFirst = -1
    root.columns = root.columns.slice(0, column + 1)
    root.selection = root.selection.slice(0, column + 1)
    root.activeColumn = column
    root.filter = query
    pane.requestPage(previous ? "previous" : "next", cursor)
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
    if (direction > 0 && row === pane.entries.length - 1 && pane.hasNextPage) {
      pane.nextPage()
      return
    }
    if (direction < 0 && row === 0 && pane.hasPreviousPage) {
      pane.previousPage()
      return
    }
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
    enterFolder(entry)
  }

  function enterFolder(entry) {
    var nextColumn = root.activeColumn + 1
    if (root.columns[nextColumn] === entry.path) {
      root.activeColumn = nextColumn
      root.filter = ""
      return
    }
    root.pendingSelectFirst = nextColumn
    // Stop the ancestor's worker before clearing its filter. Its bounded
    // displayed page remains available as mouse navigation context.
    root.activeColumn = nextColumn
    root.filter = ""
    root.selection = root.selection.slice(0, nextColumn).concat([""])
    root.columns = root.columns.slice(0, nextColumn).concat([entry.path])
    Qt.callLater(function() { root.applyPendingSelectFirst(nextColumn) })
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
    commitEntry(entry)
  }

  function commitEntry(entry) {
    root.close()
    // The directory MIME association follows Folio, Nautilus, or another
    // configured manager. Pass the exact destination as one argument.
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
  onColumnsChanged: {
    syncColumns()
    Qt.callLater(root.ensureColumnVisible)
    Qt.callLater(root.updateContentHeight)
  }
  Component.onCompleted: syncColumns()

  ListModel { id: columnModel }

  KeyboardPanel {
    id: popup
    anchorItem: root.anchorItem
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyArea
    contentWidth: popup.fittedContentWidth(
      root.desiredContentWidth + popup.padding * 2
        + Border.left(popup.borderSpec) + Border.right(popup.borderSpec)
    )
    contentHeight: popup.fittedContentHeight(root.desiredContentHeight)

    FocusScope {
      id: keyArea
      anchors.fill: parent
      focus: true
      Keys.priority: Keys.BeforeItem
      Keys.onPressed: function(event) { root.handleKey(event) }

      Flickable {
        id: columnsFlick
        objectName: "columnsViewport"
        anchors.fill: parent
        anchors.bottomMargin: root.filterFooterHeight
        contentWidth: columnsRow.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentWidth > width
        clip: true
        onWidthChanged: Qt.callLater(root.ensureColumnVisible)
        onContentWidthChanged: Qt.callLater(root.ensureColumnVisible)

        Behavior on contentX {
          NumberAnimation {
            duration: Style.duration(160)
            easing.type: Easing.Bezier
            easing.bezierCurve: Style.easeOut
          }
        }

        Row {
          id: columnsRow
          width: implicitWidth
          height: columnsFlick.height
          spacing: root.columnGap

          Repeater {
            id: columnRepeater
            // Incremental changes retain panes and their asynchronous listings.
            model: columnModel
            onItemAdded: function(index, item) {
              Qt.callLater(root.updateContentHeight)
              Qt.callLater(root.ensureColumnVisible)
            }
            onItemRemoved: Qt.callLater(root.updateContentHeight)

            delegate: ColumnPane {
              required property int index
              required property string directoryPath

              width: root.columnWidth
              height: columnsRow.height
              path: directoryPath
              columnIndex: index
              active: index === root.activeColumn
              browsing: root.opened
              resident: root.opened && (active ||
                ((index + 1) * (root.columnWidth + root.columnGap) >= columnsFlick.contentX - root.columnWidth
                && index * (root.columnWidth + root.columnGap) <= columnsFlick.contentX + columnsFlick.width + root.columnWidth))
              selectedName: root.selection[index] || ""
              filter: index === root.activeColumn ? root.filter : ""
              emptyText: strings.t("panel.empty", "Empty folder")
              loadingText: strings.t("panel.loading", "Loading…")
              errorText: strings.t("panel.error", "Unable to read folder")
              previousText: strings.t("panel.previous", "Previous")
              nextText: strings.t("panel.next", "Next")

              Component.onCompleted: root.applyPendingSelectFirst(index)
              onEntriesChanged: {
                root.applyPendingSelectFirst(index)
                if (active && entries.length > 0 && indexOf(root.selection[index]) < 0)
                  root.setSelection(index, entries[0].name)
                Qt.callLater(root.updateContentHeight)
              }
              onImplicitHeightChanged: Qt.callLater(root.updateContentHeight)
              onRowClicked: function(rowIndex) { root.clickRow(columnIndex, rowIndex) }
              onRowActivated: function(rowIndex) { root.activateRow(columnIndex, rowIndex) }
              onPageRequested: function(previous) { root.pageColumn(columnIndex, previous) }
            }
          }
        }
      }

      // Reserve a footer while filtering so even a one-row result stays clear.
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
