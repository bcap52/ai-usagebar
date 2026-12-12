import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// Quattro bar entry point. The popup is loaded separately so the object in
// the bar slot owns shell routing while Panel.qml remains focused on report
// collection and presentation.
BarWidget {
  id: root
  moduleName: "akitaonrails.ai-usagebar"

  readonly property var panelItem: panelLoader.item
  readonly property bool opened: panelItem ? panelItem.opened === true : false
  readonly property bool popoutSwitchClosing: panelItem
    ? panelItem.popoutSwitchClosing === true
    : false

  function open() {
    if (panelItem) panelItem.open()
  }

  function close() {
    if (panelItem) panelItem.close()
  }

  function toggle() {
    if (panelItem) panelItem.toggle()
  }

  function closeForPopoutSwitch() {
    if (panelItem) panelItem.closeForPopoutSwitch()
  }

  function refresh() {
    if (panelItem) panelItem.refresh()
  }

  function nextEntry() {
    if (panelItem) panelItem.selectEntry(panelItem.entryIndex + 1)
  }

  function launchDashboard() {
    if (root.bar) root.bar.run("omarchy-launch-floating-terminal-with-presentation ai-usagebar-tui")
    root.close()
  }

  IpcHandler {
    target: "akitaonrails.ai-usagebar"
    function toggle(): string { root.toggle(); return "ok" }
    function open(): string { root.open(); return "ok" }
    function close(): string { root.close(); return "ok" }
    function refresh(): string { root.refresh(); return "ok" }
    function select(id: string): string {
      if (root.panelItem) {
        root.panelItem.selectEntryById(id)
        root.open()
        return "ok"
      }
      return "no-panel"
    }
    function debugStatus(): string {
      if (!root.panelItem) return "panelItem is null, status=" + panelLoader.status
      return "opened=" + root.panelItem.opened + " anchor=" + (root.panelItem.anchorItem !== null) + " bar=" + (root.panelItem.bar !== null) + " btnWin=" + (button.QsWindow && button.QsWindow.window !== null)
    }
  }

  function injectPanel() {
    var target = panelItem
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: " "
    labelVisible: false
    hasVisualContent: true
    fontSize: Style.font.bodySmall
    active: root.panelItem ? root.panelItem.alarming : false
    tooltipText: root.panelItem ? root.panelItem.tooltipText() : "AI usage"
    horizontalMargin: 8.5
    fixedWidth: root.bar && root.bar.vertical ? -1 : chipRow.implicitWidth + Style.spaceReal(17)

    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) root.launchDashboard()
      else if (buttonCode === Qt.MiddleButton) root.nextEntry()
      else root.toggle()
    }

    onWheelMoved: function(delta) {
      if (delta !== 0 && root.panelItem)
        root.panelItem.selectEntry(root.panelItem.entryIndex + (delta < 0 ? 1 : -1))
    }

    Row {
      id: chipRow
      anchors.centerIn: parent
      spacing: Style.space(10)
      visible: !(root.bar && root.bar.vertical)

      Repeater {
        model: root.panelItem ? root.panelItem.barChips : []

        Item {
          id: chipItem
          implicitWidth: chipInnerRow.implicitWidth
          implicitHeight: chipInnerRow.implicitHeight
          width: implicitWidth
          height: implicitHeight

          Row {
            id: chipInnerRow
            spacing: Style.space(4)
            anchors.centerIn: parent

            BrandMark {
              anchors.verticalCenter: parent.verticalCenter
              brand: modelData.brand || ""
              fallback: modelData.icon || "󰚩"
              foreground: modelData.alarming && button.useActiveColor
                ? button.activeColor
                : button.foreground
              fontFamily: button.fontFamily
              fontSize: Math.round(button.fontSize * 1.5)
            }

            Text {
              visible: modelData.label !== ""
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: modelData.label
              color: modelData.alarming && button.useActiveColor
                ? button.activeColor
                : button.foreground
              font.family: button.fontFamily
              font.pixelSize: button.fontSize
            }

            // 5-hour battery + % left
            Battery {
              visible: !!modelData.h5
              anchors.verticalCenter: parent.verticalCenter
              percent: modelData.h5 ? modelData.h5.percent : -1
              color: modelData.h5 ? modelData.h5.color : button.foreground
              cells: 8
              cellWidth: 3
              cellHeight: Math.round(button.fontSize * 0.62)
            }

            Text {
              visible: !!modelData.h5
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: modelData.h5 ? modelData.h5.percent + "%" : ""
              color: button.foreground
              font.family: button.fontFamily
              font.pixelSize: button.fontSize
            }

            // Weekly: smaller, dimmer battery + %
            Row {
              visible: !!modelData.wk
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(3)
              leftPadding: Style.space(3)
              opacity: 0.72

              Battery {
                anchors.verticalCenter: parent.verticalCenter
                percent: modelData.wk ? modelData.wk.percent : -1
                color: modelData.wk ? modelData.wk.color : button.foreground
                cells: 5
                cellWidth: 2
                cellHeight: Math.round(button.fontSize * 0.42)
                border: 1
                gap: 1
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: modelData.wk ? modelData.wk.percent + "%" : ""
                color: button.foreground
                font.family: button.fontFamily
                font.pixelSize: Math.round(button.fontSize * 0.85)
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.PointingHandCursor
            // The panel shows every provider at once, so any chip just toggles it.
            onClicked: root.toggle()
          }
        }
      }
    }

    Text {
      visible: root.bar && root.bar.vertical
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: root.panelItem && root.panelItem.alarming ? "󰅙" : "󰚩"
      color: button.active && button.useActiveColor ? button.activeColor : button.foreground
      font.family: button.fontFamily
      font.pixelSize: button.fontSize
      rotation: button.textRotation
    }
  }
}
