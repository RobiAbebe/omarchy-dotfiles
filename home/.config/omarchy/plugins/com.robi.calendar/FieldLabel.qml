import QtQuick
import qs.Commons

Text {
  property color tint: "#888888"
  property string family: Style.font.family

  color: tint
  font.family: family
  font.pixelSize: Style.font.caption
  font.bold: true
  font.letterSpacing: 0.7
  textFormat: Text.PlainText
}
