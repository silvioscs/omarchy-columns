import QtQuick
// Only the host surface is replaced. Production Panel and ColumnPane run
// unchanged, including FolderListModel's real asynchronous directory reads.
Item {
  property var anchorItem
  property var owner
  property var bar
  property bool open
  property var focusTarget
  property int padding: 12
  property var borderSpec: ({})
  property int contentWidth
  property int contentHeight
  width: contentWidth - 28
  height: contentHeight - 28
  function fittedContentWidth(n) { return Math.min(n, 700) }
  function fittedContentHeight(n) { return Math.min(n + 28, 400) }
}
