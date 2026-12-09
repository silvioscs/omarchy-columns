import QtQuick
import qs.Commons
import qs.Commons as Commons

// Only a bounded page is retained. Directory enumeration and filtering run
// in a cancellable process, never in the shared desktop shell thread.
Item {
  id: root

  property string path: ""
  property int columnIndex: -1
  property string selectedName: ""
  property string filter: ""
  property bool active: false
  property bool browsing: true
  property bool resident: true
  property string emptyText: "Empty folder"
  property string loadingText: "Loading…"
  property string errorText: "Unable to read folder"
  property string previousText: "Previous page"
  property string nextText: "Next page"
  property var entries: []
  property bool loading: false
  property bool loaded: false
  property string displayedFilter: ""
  property string error: ""
  property bool hasPreviousPage: false
  property bool hasNextPage: false
  property var firstCursor: null
  property var lastCursor: null
  property var scanRequest: null
  property int generation: 0
  readonly property int pageFooterHeight: hasPreviousPage || hasNextPage ? Style.space(28) : 0

  readonly property int rowHeight: Style.spacing.popupRowHeight
  implicitHeight: Math.max(1, root.entries.length) * root.rowHeight + Style.space(8) + root.pageFooterHeight

  signal rowClicked(int rowIndex)
  signal rowActivated(int rowIndex)
  signal pageRequested(bool previous)

  function indexOf(name) {
    if (!name) return -1
    for (var i = 0; i < root.entries.length; i++)
      if (root.entries[i].name === name) return i
    return -1
  }

  function cancel() {
    root.generation++
    requestTimer.stop()
    worker.active = false
    root.loading = false
  }

  function requestPage(direction, cursor) {
    cancel()
    root.error = ""
    root.scanRequest = { path: root.path, filter: root.filter,
      direction: direction || "next", cursor: cursor || null, serial: root.generation }
    if (root.active && root.resident && root.browsing) {
      root.loading = true
      requestTimer.restart()
    }
  }

  function nextPage() {
    if (root.hasNextPage && !root.loading) requestPage("next", root.lastCursor)
  }

  function previousPage() {
    if (root.hasPreviousPage && !root.loading) requestPage("previous", root.firstCursor)
  }

  function acceptPage(request, result) {
    if (request.serial !== root.generation || !root.active || !root.browsing || !root.resident) return
    root.loading = false
    root.loaded = true
    root.error = result.error || ""
    root.hasPreviousPage = result.hasPrevious === true
    root.hasNextPage = result.hasNext === true
    root.firstCursor = result.first || null
    root.lastCursor = result.last || null
    root.displayedFilter = request.filter
    // The helper's page and this loop are both bounded to 128 entries.
    root.entries = result.entries.map(function(entry) {
      return { name: entry.name, isDir: entry.isDir,
        path: root.path === "/" ? "/" + entry.name : root.path + "/" + entry.name }
    })
  }

  function ensureVisible() {
    var row = root.indexOf(root.selectedName)
    if (row >= 0) list.positionViewAtIndex(row, ListView.Contain)
  }

  onFilterChanged: {
    if (!active) return
    if (loaded && filter === displayedFilter) cancel()
    else requestPage("next", null)
  }
  onPathChanged: { entries = []; loaded = false; requestPage("next", null) }
  onActiveChanged: {
    if (active && (!loaded || filter !== displayedFilter)) requestPage("next", null)
    else cancel()
  }
  onBrowsingChanged: {
    if (browsing && active) requestPage("next", null)
    else if (!browsing) { cancel(); entries = []; loaded = false }
  }
  onResidentChanged: {
    if (!resident) { cancel(); entries = []; loaded = false }
    else if (active && browsing) requestPage("next", null)
  }
  Component.onCompleted: if (active && browsing && resident) requestPage("next", null)
  // A child timer is canceled with its pane when navigation removes it.
  onSelectedNameChanged: revealSelection.restart()
  onEntriesChanged: revealSelection.restart()
  onHeightChanged: revealSelection.restart()

  Timer {
    id: revealSelection
    interval: 0
    onTriggered: root.ensureVisible()
  }

  Timer {
    id: requestTimer
    interval: 150
    onTriggered: {
      root.entries = []
      root.loaded = false
      root.hasPreviousPage = false
      root.hasNextPage = false
      worker.active = true
    }
  }

  Loader {
    id: worker
    active: false
    sourceComponent: DirectoryPage {
      property var snapshot: root.scanRequest
      request: snapshot
      onCompleted: function(result) { root.acceptPage(snapshot, result) }
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: Style.space(6)
    color: Util.alpha(Commons.Color.foreground, root.active ? 0.055 : 0.025)
    border.width: root.active ? Style.space(1) : 0
    border.color: Util.alpha(Commons.Color.accent, 0.30)
  }

  ListView {
    id: list
    anchors.fill: parent
    anchors.margins: Style.space(4)
    anchors.bottomMargin: Style.space(4) + root.pageFooterHeight
    clip: true
    model: root.entries
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: 200

    delegate: Rectangle {
      id: row
      required property int index
      required property var modelData
      objectName: "entry-" + modelData.name

      readonly property bool selected: root.selectedName === modelData.name

      width: ListView.view.width
      height: root.rowHeight
      radius: Style.space(4)
      color: selected
        ? Style.selectedFillFor(Commons.Color.foreground, Commons.Color.accent, Commons.Color.urgent)
        : (rowMouse.containsMouse
          ? Style.hoverFillFor(Commons.Color.foreground, Commons.Color.accent, Commons.Color.urgent)
          : "transparent")

      Text {
        anchors.fill: parent
        anchors.leftMargin: Style.space(8)
        anchors.rightMargin: Style.space(8)
        verticalAlignment: Text.AlignVCenter
        text: row.modelData.isDir ? row.modelData.name + "/" : row.modelData.name
        textFormat: Text.PlainText
        elide: Text.ElideMiddle
        color: row.modelData.isDir
          ? Commons.Color.popups.text
          : Util.alpha(Commons.Color.popups.text, 0.72)
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: row.modelData.isDir
      }

      // A child timer completes pointer delivery before resizing the popup,
      // and is automatically canceled if the row is destroyed on close.
      Timer {
        id: clickDelivery
        interval: 0
        onTriggered: if (root.browsing) root.rowClicked(row.index)
      }

      MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.loading
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onClicked: clickDelivery.restart()
        onDoubleClicked: { clickDelivery.stop(); root.rowActivated(row.index) }
      }
    }
  }

  Text {
    anchors.centerIn: parent
    width: parent.width - Style.space(16)
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
    visible: root.entries.length === 0 && (root.loaded || root.loading)
    textFormat: Text.PlainText
    text: root.loading ? root.loadingText : (root.error !== "" ? root.errorText : root.emptyText)
    color: Util.alpha(Commons.Color.popups.text, 0.45)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Row {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: root.pageFooterHeight
    visible: height > 0

    Repeater {
      model: [root.previousText, root.nextText]
      delegate: Rectangle {
        required property int index
        required property string modelData
        width: root.width / 2
        height: root.pageFooterHeight
        objectName: index === 0 ? "previous-page" : "next-page"
        color: "transparent"
        opacity: (index === 0 ? root.hasPreviousPage : root.hasNextPage) ? 1 : 0.35
        Text {
          anchors.centerIn: parent
          width: parent.width - Style.space(8)
          textFormat: Text.PlainText
          text: parent.modelData
          elide: Text.ElideRight
          horizontalAlignment: Text.AlignHCenter
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
        MouseArea {
          anchors.fill: parent
          enabled: !root.loading && (parent.index === 0 ? root.hasPreviousPage : root.hasNextPage)
          cursorShape: Qt.PointingHandCursor
          onClicked: root.pageRequested(parent.index === 0)
        }
      }
    }
  }
}
