import QtQuick
import QtTest
import Quickshell
import qs.Commons
import "Plugin" as Columns

ShellRoot {
  id: root
  property int phase: 0
  property int ticks: 0
  property int phaseTicks: 0
  property string fixture: Quickshell.env("COLUMNS_TEST_ROOT")
  property var originalPane: null
  property int heartbeat: 0
  property double lastBeat: Date.now()
  property int longestBeat: 0
  property int readyPhase: -1
  property double readySince: 0

  function check(value, message) {
    if (!value) throw new Error(message)
  }
  function ready() {
    var pane = browser.activePane()
    if (!pane || !pane.loaded || pane.loading) { root.readyPhase = -1; return false }
    // The model can finish before Qt.callLater has resized and positioned rows.
    if (root.readyPhase !== root.phase) {
      root.readyPhase = root.phase
      root.readySince = Date.now()
      return false
    }
    return Date.now() - root.readySince >= 100
  }
  function key(code) { browser.handleKey({ key: code, text: "", modifiers: 0, accepted: false }) }
  function type(text) { browser.appendFilter(text) }
  function next() { root.phase++; root.phaseTicks = 0 }
  function itemNamed(item, name) {
    if (item.objectName === name) return item
    for (var i = 0; i < item.children.length; i++) {
      var found = itemNamed(item.children[i], name)
      if (found) return found
    }
    return null
  }
  function click(name) {
    var pane = browser.activePane()
    var row = itemNamed(pane, "entry-" + name)
    check(row !== null, "Rendered row missing: " + name)
    input.mouseClick(row, row.width / 2, row.height / 2)
  }

  Window {
    id: window
    visible: true
    width: 800
    height: 600
    Columns.Panel { id: browser; anchors.fill: parent }
    TestCase { id: input; name: "MouseInput"; when: false }
    Component.onCompleted: {
      browser.open()
      browser.columns = [root.fixture]
    }
  }

  Timer {
    interval: 20
    repeat: true
    running: true
    onTriggered: {
      root.longestBeat = Math.max(root.longestBeat, Date.now() - root.lastBeat)
      root.lastBeat = Date.now()
      root.heartbeat++
      root.phaseTicks++
      try {
        check(root.phaseTicks < 750, "Timeout at phase " + root.phase)
        var pane = browser.activePane()
        switch (root.phase) {
        case 0:
          if (!ready()) return
          root.originalPane = pane
          click("Google Drive")
          next(); break
        case 1:
          if (!ready()) return
          check(browser.columns.length === 2, "Single click must open second column")
          click("Contratos"); next(); break
        case 2:
          if (!ready()) return
          click("Geonav"); next(); break
        case 3:
          if (!ready()) return
          check(browser.columns.length === 4, "Mouse navigation beyond three columns")
          // A second click on the same ancestor must not append duplicates.
          browser.clickRow(0, originalPane.indexOf("Google Drive"))
          check(browser.columns.length === 4, "Repeated folder click duplicated columns")
          next(); break
        case 4:
          if (!ready()) return
          browser.activeColumn = 3
          next(); break
        case 5:
          if (!ready()) return
          click("nível #4"); next(); break
        case 6:
          if (!ready()) return
          check(browser.selectedEntry().name === "documento.txt", "Space/accent/# path did not load")
          check(originalPane.path === fixture, "Initial pane was destroyed")
          var viewport = itemNamed(browser, "columnsViewport")
          var x = pane.mapToItem(viewport, 0, 0).x
          if (x < -1 || x + pane.width > viewport.width + 1) return
          check(originalPane.entries.length === 0, "Off-screen ancestor retained a page")
          for (var i = 0; i < 4; i++) key(Qt.Key_Left)
          next(); break
        case 7:
          if (!ready()) return
          check(browser.columns.length === 1, "Back did not shrink columns")
          click("Empty"); next(); break
        case 8:
          if (!ready()) return
          check(pane.entries.length === 0 && pane.error === "", "Empty directory")
          key(Qt.Key_Left); next(); break
        case 9:
          if (!ready()) return
          click("Large"); next(); break
        case 10:
          if (!ready()) return
          check(pane.entries.length === 128 && pane.hasNextPage, "Bounded large-directory page")
          var nextButton = itemNamed(pane, "next-page")
          input.mouseClick(nextButton, nextButton.width / 2, nextButton.height / 2)
          next(); break
        case 11:
          if (!ready()) return
          check(pane.entries[0].name === "row-00128.txt" && pane.hasPreviousPage, "Next page")
          key(Qt.Key_Home); key(Qt.Key_PageUp); next(); break
        case 12:
          if (!ready()) return
          check(pane.entries[0].name === "row-00000.txt", "Previous page")
          type("obsolete"); type("no-match"); key(Qt.Key_Escape)
          type("row-09999"); next(); break
        case 13:
          if (!ready()) return
          check(pane.entries.length === 1 && pane.entries[0].name === "row-09999.txt", "Stale filter result or incomplete search")
          check(pane.loading === false, "Worker did not settle")
          check(longestBeat < 1000, "Shell event loop stalled: " + longestBeat)
          key(Qt.Key_Left); next(); break
        case 14:
          if (!ready()) return
          click("<b>literal.txt")
          check(browser.opened, "Single-click file must only select")
          next(); break
        case 15:
          if (root.phaseTicks < 25) return
          var fileRow = itemNamed(pane, "entry-<b>literal.txt")
          input.mouseDoubleClickSequence(fileRow, fileRow.width / 2, fileRow.height / 2)
          check(!browser.opened, "Double click must open the file")
          check(Util.launched[2] === "xdg-open" && Util.launched[3] === fixture + "/<b>literal.txt", "Literal file launch arguments")
          next(); break
        case 16:
          check(originalPane.entries.length === 0, "Closed browser retained entries")
          browser.open()
          browser.columns = [root.fixture]
          next(); break
        case 17:
          if (!ready()) return
          var folderRow = itemNamed(pane, "entry-Google Drive")
          input.mouseDoubleClickSequence(folderRow, folderRow.width / 2, folderRow.height / 2)
          check(!browser.opened, "Double click must open the folder")
          check(Util.launched[2] === "nautilus" && Util.launched[4] === fixture + "/Google Drive", "Double click opened a child instead of clicked folder")
          next(); break
        case 18:
          console.log("COLUMNS_TEST_PASS heartbeat=" + heartbeat + " maxGapMs=" + longestBeat)
          Qt.quit()
          break
        }
      } catch (error) {
        console.log("COLUMNS_TEST_FAIL phase=" + root.phase + " " + error)
        Qt.quit()
      }
    }
  }
}
