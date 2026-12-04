pragma Singleton
import QtQuick
QtObject {
  property var launched: []
  function alpha(c, a) { return c }
  function fileUrl(path) {
    return "file://" + String(path).split("/").map(encodeURIComponent).join("/")
  }
  function execArgv(args) { launched = args }
}
