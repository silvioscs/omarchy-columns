import QtQuick
import Quickshell.Io

// One cancellable worker. This item is destroyed when its column is inactive.
Item {
  id: root
  property var request: null
  signal completed(var result)

  Component.onCompleted: {
    if (!request) return
    var helper = decodeURIComponent(String(Qt.resolvedUrl("list-directory.py"))
      .replace(/^(file|qs):\/\//, ""))
    process.command = ["python3", helper, "--directory", request.path,
      "--filter", request.filter, "--cursor", JSON.stringify(request.cursor),
      "--direction", request.direction]
    process.running = true
    deadline.start()
  }

  Timer {
    id: deadline
    interval: 10000
    onTriggered: {
      process.received = true
      process.running = false
      root.completed({ error: "timeout", entries: [] })
    }
  }

  Process {
    id: process
    property bool received: false
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (process.received) return
        process.received = true
        deadline.stop()
        var result
        try {
          if (text.length > 524288) throw new Error("response too large")
          result = JSON.parse(text)
          if (!Array.isArray(result.entries) || result.entries.length > 128)
            throw new Error("invalid page")
        } catch (error) { result = { error: "read-failed", entries: [] } }
        root.completed(result)
      }
    }
    onExited: {
      deadline.stop()
      if (!received) {
        received = true
        root.completed({ error: "read-failed", entries: [] })
      }
    }
  }
}
