import QtQuick
import QtQuick.Shapes

Item {
  id: root

  property real progress: 0.5 // 0.0 to 1.0
  property bool indeterminate: false
  property color activeColor: "#D0BCFF"
  property color trackColor: "#49454F"
  property real waveAmplitude: 4
  property real waveFrequency: 24
  property real waveSpeed: 60

  implicitWidth: 200
  implicitHeight: 24

  property real waveOffset: 0
  NumberAnimation on waveOffset {
    from: 0
    to: Math.PI * 2
    duration: 1200
    loops: Animation.Infinite
    running: root.visible
  }

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true

    onPaint: {
      var ctx = canvas.getContext("2d");
      ctx.clearRect(0, 0, width, height);

      var centerY = height / 2;
      var trackWidth = width;
      var activeW = root.indeterminate ? width : Math.max(8, width * Math.min(1.0, Math.max(0.0, root.progress)));

      // Draw background track
      ctx.beginPath();
      ctx.moveTo(0, centerY);
      ctx.lineTo(width, centerY);
      ctx.strokeStyle = root.trackColor.toString();
      ctx.lineWidth = 4;
      ctx.lineCap = "round";
      ctx.stroke();

      // Draw wavy active track
      ctx.beginPath();
      var startX = 0;
      var endX = activeW;
      var amp = root.waveAmplitude;
      var freq = root.waveFrequency;
      var off = root.waveOffset;

      ctx.moveTo(startX, centerY + Math.sin((startX / freq) + off) * amp);
      for (var x = startX + 2; x <= endX; x += 2) {
        var y = centerY + Math.sin((x / freq) + off) * amp;
        ctx.lineTo(x, y);
      }

      ctx.strokeStyle = root.activeColor.toString();
      ctx.lineWidth = 4;
      ctx.lineCap = "round";
      ctx.stroke();

      // Stop indicator / thumb
      if (!root.indeterminate && endX > 0) {
        var endY = centerY + Math.sin((endX / freq) + off) * amp;
        ctx.beginPath();
        ctx.arc(endX, endY, 6, 0, Math.PI * 2);
        ctx.fillStyle = root.activeColor.toString();
        ctx.fill();
      }
    }
  }

  onProgressChanged: canvas.requestPaint()
  onWaveOffsetChanged: canvas.requestPaint()
  onActiveColorChanged: canvas.requestPaint()
  onTrackColorChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()
}
