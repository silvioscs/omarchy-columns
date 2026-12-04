import QtQuick
import QtTest
import Quickshell
import qs.Commons
import ".." as Columns

TestCase {
  id: test
  name: "ColumnBrowser"
  when: windowShown
  width: 800
  height: 600
  readonly property string fixture: Quickshell.env("COLUMNS_TEST_ROOT")

  Columns.Panel { id: browser }

  function settle() {
    tryVerify(function() { return browser.activePane() !== null })
    tryVerify(function() { return browser.activePane().entries.length > 0 }, 5000,
      "Loaded directory: " + browser.columns[browser.activeColumn])
  }
  function type(text) {
    for (var i = 0; i < text.length; i++)
      browser.handleKey({ key: 0, text: text[i], modifiers: 0, accepted: false })
  }
  function key(code) {
    browser.handleKey({ key: code, text: "", modifiers: 0, accepted: false })
  }
  function enter(name) {
    type(name)
    tryCompare(browser, "filter", name)
    tryVerify(function() { return browser.selectedEntry() && browser.selectedEntry().name === name })
    key(Qt.Key_Right)
    settle()
    tryVerify(function() { return browser.selectedEntry() !== null })
  }
  function init() {
    browser.open()
    browser.resetBrowser()
    browser.columns = [fixture]
    settle()
    Util.launched = []
  }
  function cleanup() { browser.close() }

  function test_deep_navigation_and_return() {
    var firstPane = browser.activePane()
    var viewport = findChild(browser, "columnsViewport")
    tryCompare(viewport, "width", 230)
    enter("Google Drive")
    tryCompare(viewport, "width", 466)
    enter("Contratos")
    enter("Geonav")
    enter("nível 4")
    compare(browser.columns.length, 5)
    compare(browser.selectedEntry().name, "documento.txt")
    compare(firstPane.path, fixture) // Old panes survive expansion.
    tryVerify(function() {
      var pane = browser.activePane()
      var x = pane.mapToItem(viewport, 0, 0).x
      return x >= -1 && x + pane.width <= viewport.width + 1
    })
    verify(viewport.contentX > 0)
    for (var i = 0; i < 4; i++) key(Qt.Key_Left)
    compare(browser.columns.length, 1)
    compare(browser.selectedEntry().name, "Google Drive")
    tryCompare(viewport, "width", 230)
    tryCompare(viewport, "contentX", 0)
  }

  function test_height_filter_and_empty_folder() {
    type("Empty")
    tryCompare(browser, "desiredContentHeight", 66)
    tryCompare(findChild(browser, "columnsViewport"), "height", 36)
    key(Qt.Key_Right)
    tryCompare(browser, "activeColumn", 1)
    tryCompare(browser.activePane(), "entries", [])
    compare(browser.selectedEntry(), null)
    key(Qt.Key_Backspace)
    enter("Tall")
    tryVerify(function() { return browser.activePane().entries.length === 40 })
    tryCompare(findChild(browser, "columnsViewport"), "height", 372)
    key(Qt.Key_End)
    compare(browser.selectedEntry().name, "row-39.txt")
    type("no-match")
    tryVerify(function() { return browser.activePane().entries.length === 0 })
    tryCompare(browser, "desiredContentHeight", 150)
    key(Qt.Key_Escape)
    tryVerify(function() { return browser.activePane().entries.length === 40 })
  }

  function test_switch_branch_and_literal_names() {
    var firstPane = browser.activePane()
    enter("Google Drive")
    browser.selectRow(0, firstPane.indexOf("Empty"))
    compare(browser.columns.length, 1)
    compare(browser.selectedEntry().name, "Empty")
    type("<b>literal")
    tryVerify(function() { return browser.selectedEntry() !== null })
    compare(browser.selectedEntry().name, "<b>literal.txt")
    key(Qt.Key_Return)
    compare(browser.opened, false)
    compare(Util.launched, ["uwsm-app", "--", "xdg-open", fixture + "/<b>literal.txt"])
  }
}
