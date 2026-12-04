import QtQuick
import Qt.labs.folderlistmodel
import qs.Commons
import qs.Commons as Commons

// One directory column: a flat, sorted listing of a folder, with its own
// selection and filter. The panel owns navigation; this item only knows how to
// read a directory and how to draw the rows.
Item {
  id: root

  property string path: ""
  property int columnIndex: -1
  property string selectedName: ""
  property string filter: ""
  property bool active: false
  property string emptyText: "Empty folder"

  // Filtered entries, in the order FolderListModel returns them: directories
  // first, then files, both case-insensitive A-Z.
  property var entries: []

  readonly property int rowHeight: Style.spacing.popupRowHeight
  implicitHeight: Math.max(1, root.entries.length) * root.rowHeight + Style.space(8)

  signal rowClicked(int rowIndex)
  signal rowActivated(int rowIndex)

  function indexOf(name) {
    if (!name) return -1
    for (var i = 0; i < root.entries.length; i++)
      if (root.entries[i].name === name) return i
    return -1
  }

  function rebuild() {
    var next = []
    if (folderModel.status === FolderListModel.Ready) {
      var needle = String(root.filter || "").toLowerCase()
      for (var i = 0; i < folderModel.count; i++) {
        var name = String(folderModel.get(i, "fileName") || "")
        if (!name) continue
        if (needle !== "" && name.toLowerCase().indexOf(needle) === -1) continue
        var fullPath = String(folderModel.get(i, "filePath") || "")
        if (fullPath === "")
          fullPath = root.path === "/" ? "/" + name : root.path + "/" + name
        next.push({
          name: name,
          path: fullPath,
          isDir: folderModel.get(i, "fileIsDir") === true
        })
      }
    }
    root.entries = next
  }

  function ensureVisible() {
    var row = root.indexOf(root.selectedName)
    if (row >= 0) list.positionViewAtIndex(row, ListView.Contain)
  }

  onFilterChanged: rebuild()
  onPathChanged: {
    entries = []
    rebuild()
  }
  // A child timer is canceled with its pane when navigation removes it.
  onSelectedNameChanged: revealSelection.restart()
  onEntriesChanged: revealSelection.restart()
  onHeightChanged: revealSelection.restart()

  Timer {
    id: revealSelection
    interval: 0
    onTriggered: root.ensureVisible()
  }

  FolderListModel {
    id: folderModel

    folder: Util.fileUrl(root.path)
    showFiles: true
    showDirs: true
    showDirsFirst: true
    showHidden: false
    showDot: false
    showDotDot: false
    sortField: FolderListModel.Name
    sortCaseSensitive: false

    onFolderChanged: root.rebuild()
    onCountChanged: root.rebuild()
    onStatusChanged: root.rebuild()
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
    clip: true
    model: root.entries
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: 200

    delegate: Rectangle {
      id: row
      required property int index
      required property var modelData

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

      MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
          if (mouse.button === Qt.LeftButton) root.rowClicked(row.index)
        }
        onDoubleClicked: function(mouse) {
          if (mouse.button === Qt.LeftButton) root.rowActivated(row.index)
        }
      }
    }
  }

  Text {
    anchors.centerIn: parent
    width: parent.width - Style.space(16)
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
    visible: root.entries.length === 0 && folderModel.status === FolderListModel.Ready
    textFormat: Text.PlainText
    text: root.emptyText
    color: Util.alpha(Commons.Color.popups.text, 0.45)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
