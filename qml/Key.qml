import QtQuick
import QtQuick.Shapes

// Кнопка-фигура в духе M3 Expressive.
// Фигура задаётся полярной функцией: круг / «печенье» с N лепестками,
// при нажатии плавно морфится в скруглённый квадрат (squircle).
Item {
    id: key

    property string text: ""
    property string icon: ""            // имя Material Symbol вместо текста
    property string a11yName: text
    property color bg: "#333"
    property color fg: "#fff"
    property int lobes: 0               // 0 = круг, 8 / 12 = cookie
    property real depth: 0.0            // глубина лепестков
    property real spin: 0               // поворот лепестков при нажатии, градусы
    property bool selected: false       // для переключателей: держит квадратную форму
    property real labelSize: Math.round(size * 0.38)
    property string fontFamily: ""
    property int fontWeight: 450
    property real maxSize: 76

    signal activated()
    signal held()

    readonly property real size: Math.min(width, height, maxSize)
    readonly property bool down: mouse.pressed || flashTimer.running

    // 0 = исходная фигура, 1 = squircle
    property real morph: down ? 1 : (selected ? 0.75 : 0)
    property bool rotating: false       // непрерывное медленное вращение лепестков
    property real idle: 0
    property real bump: (down ? spin : 0) + (mouse.containsMouse ? spin * 0.25 : 0)
    readonly property real phase: idle + bump
    NumberAnimation on idle {
        running: key.rotating
        from: 0; to: 360; duration: 18000; loops: Animation.Infinite
    }
    property real hover: mouse.containsMouse ? 1 : 0

    Behavior on morph { SpringAnimation { spring: 5.5; damping: 0.32; epsilon: 0.002 } }
    Behavior on bump { SpringAnimation { spring: 3.5; damping: 0.3; epsilon: 0.05 } }
    Behavior on hover { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    Behavior on bg { ColorAnimation { duration: 250 } }
    Behavior on fg { ColorAnimation { duration: 250 } }

    function flash() { flashTimer.restart() }
    Timer { id: flashTimer; interval: 130 }

    function outline(sz, m, ph, lb, dp) {
        const N = 120, c = sz / 2, R = sz / 2 - 0.5, pts = []
        const phr = ph * Math.PI / 180
        for (let i = 0; i <= N; i++) {
            const t = 2 * Math.PI * i / N
            const base = lb > 0 ? 1 - dp * (1 - Math.cos(lb * (t - phr))) / 2 : 1
            const ca = Math.abs(Math.cos(t)), sa = Math.abs(Math.sin(t))
            const sq = 0.84 / Math.pow(Math.pow(ca, 4) + Math.pow(sa, 4), 0.25)
            const r = R * (base + (sq - base) * m)
            pts.push(Qt.point(c + r * Math.cos(t), c + r * Math.sin(t)))
        }
        return pts
    }

    Shape {
        id: shape
        width: key.size
        height: key.size
        anchors.centerIn: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            // state layer: hover 8 %, pressed 10 % цвета содержимого поверх контейнера
            fillColor: Qt.tint(key.bg, Qt.rgba(key.fg.r, key.fg.g, key.fg.b,
                                               key.down ? 0.10 : 0.08 * key.hover))
            PathPolyline { path: key.outline(key.size, key.morph, key.phase, key.lobes, key.depth) }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: key.icon === ""
        text: key.text
        color: key.fg
        font.family: key.fontFamily
        font.pixelSize: key.labelSize
        font.weight: key.fontWeight
        font.variableAxes: ({ "ROND": 100 })
    }
    Text {
        anchors.centerIn: parent
        visible: key.icon !== ""
        text: key.icon
        color: key.fg
        font.family: "Material Symbols Rounded"
        font.pixelSize: Math.round(key.size * 0.36)
        font.variableAxes: ({ "FILL": key.selected ? 1 : 0, "wght": 450 })
    }

    MouseArea {
        id: mouse
        width: key.size
        height: key.size
        anchors.centerIn: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: 450
        property bool wasHeld: false
        onPressed: wasHeld = false
        onPressAndHold: { wasHeld = true; key.held() }
        onClicked: if (!wasHeld) { key.flash(); key.activated() }
    }

    Accessible.role: Accessible.Button
    Accessible.name: key.a11yName
    Accessible.onPressAction: key.activated()
}
