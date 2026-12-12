import QtQuick

// Phone-style battery: `cells` segments, filled by `percent` (% left).
// percent < 0 draws an empty, dimmed battery (provider has no number).
Item {
  id: battery
  property real percent: -1
  property int cells: 8
  property real cellWidth: 3
  property real cellHeight: 9
  property real gap: 1.5
  property real border: 1.5
  property color color: "#7fd6a4"
  property color emptyColor: "#4a5675"

  readonly property int filled: percent < 0 ? 0 : Math.round(Math.max(0, Math.min(100, percent)) / (100 / cells))
  readonly property color tint: percent < 0 ? emptyColor : color

  implicitWidth: body.width + nub.width
  implicitHeight: body.height

  Rectangle {
    id: body
    // Qualified: inside a Rectangle a bare `border` is the Rectangle's own group property.
    width: battery.cells * battery.cellWidth + (battery.cells - 1) * battery.gap + 2 * (battery.border + battery.gap)
    height: battery.cellHeight + 2 * (battery.border + battery.gap)
    radius: Math.max(2, height * 0.18)
    color: "transparent"
    border.width: battery.border
    border.color: battery.tint

    Row {
      anchors.centerIn: parent
      spacing: battery.gap
      Repeater {
        model: battery.cells
        Rectangle {
          required property int index
          width: battery.cellWidth
          height: battery.cellHeight
          radius: Math.min(1.5, width / 3)
          color: battery.tint
          opacity: index < battery.filled ? 1 : 0.18
        }
      }
    }
  }

  Rectangle {
    id: nub
    anchors.left: body.right
    anchors.verticalCenter: body.verticalCenter
    width: Math.max(1.5, battery.border + 0.5)
    height: body.height * 0.45
    radius: width / 2
    color: battery.tint
  }
}
