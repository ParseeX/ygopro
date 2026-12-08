import QtQuick

Image {
    property int gesture: 1
    source: "art/rps-" + (["scissors", "rock", "paper"][gesture-1] || "rock") + ".svg"
    fillMode: Image.PreserveAspectFit
    sourceSize: Qt.size(256, 256)
}
