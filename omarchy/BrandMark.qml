import QtQuick
import QtQuick.Effects
import qs.Commons

Item {
  id: root
  property string brand: ""
  property string fallback: "󰚩"
  property color foreground: Color.foreground
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.body

  // Local customization: Claude and Antigravity always draw in their own brand
  // colors (Claude's orange, Antigravity's multicolor app icon); alert state is
  // shown by the batteries, not the logo. Other providers keep the theme tint.
  readonly property bool claudeMark: /^(claude|anthropic)\./.test(brand)
  readonly property bool nativeArt: brand === "antigravity.svg"
  readonly property string artFile: nativeArt ? "antigravity-color.png" : brand
  readonly property color tint: claudeMark ? "#D97757" : foreground

  width: fontSize
  height: fontSize

  Image {
    id: artwork
    anchors.fill: parent
    visible: root.nativeArt && status === Image.Ready
    source: root.brand !== "" ? Qt.resolvedUrl("icons/" + root.artFile) : ""
    fillMode: Image.PreserveAspectFit
    sourceSize.width: width * 2
    sourceSize.height: height * 2
    smooth: true
    cache: true
  }

  MultiEffect {
    anchors.fill: artwork
    source: artwork
    visible: !root.nativeArt && root.brand !== "" && artwork.status === Image.Ready
    colorization: 1
    colorizationColor: root.tint
  }

  Text {
    visible: root.brand === "" || artwork.status !== Image.Ready
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: root.fallback
    color: root.tint
    font.family: root.fontFamily
    font.pixelSize: root.fontSize
  }
}
