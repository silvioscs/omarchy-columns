import QtQuick
Item {
  property string moduleName
  property bool opened: false
  property var bar: null
  function open() { opened = true }
  function close() { opened = false }
}
