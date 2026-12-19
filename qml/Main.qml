import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Window {
    id: win
    // фиксированный размер: KWin не даёт развернуть окно, у которого min == max
    width: 340
    height: 560
    minimumWidth: width
    maximumWidth: width
    minimumHeight: height
    maximumHeight: height
    flags: Qt.Window | Qt.WindowTitleHint | Qt.WindowSystemMenuHint
           | Qt.WindowMinimizeButtonHint | Qt.WindowCloseButtonHint
    visible: true
    readonly property bool ru: Qt.locale().name.startsWith("ru")
    title: "mdcalc"
    color: c.surface

    FontLoader { id: sans; source: Qt.resolvedUrl("GoogleSansFlex.ttf") }
    readonly property string ff: sans.status === FontLoader.Ready ? sans.name : "Rubik"

    // ───────────── Цвета: роли M3 из текущей схемы (caelestia / illogical-impulse) ─────────────
    QtObject {
        id: c
        property color surface: "#0a0f0f"
        property color surfaceContainer: "#131b1a"
        property color surfaceContainerHigh: "#192120"
        property color surfaceContainerHighest: "#1d2827"
        property color inkSurface: "#dce8e6"
        property color inkSurfaceVariant: "#a2adac"
        property color primary: "#9bd0cc"
        property color inkPrimary: "#0d4845"
        property color primaryContainer: "#255b58"
        property color inkPrimaryContainer: "#b8ede9"
        property color secondaryContainer: "#27403e"
        property color inkSecondaryContainer: "#a9c5c2"
        property color tertiaryContainer: "#b6e3fe"
        property color inkTertiaryContainer: "#255369"
        property color error: "#fa746f"

        Behavior on surface { ColorAnimation { duration: 300 } }
        Behavior on surfaceContainer { ColorAnimation { duration: 300 } }
    }

    property string schemeRaw: ""
    function loadScheme() {
        const x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE || !x.responseText || x.responseText === schemeRaw) return
            schemeRaw = x.responseText
            try {
                // caelestia: {"colours": {"onSurface": "dce8e6"}}
                // illogical-impulse: {"on_surface": "#dce8e6"} (плоский JSON, snake_case)
                const j = JSON.parse(x.responseText)
                const s = j.colours || j
                for (const k in s) {
                    const camel = k.replace(/_([a-z])/g, (m, ch) => ch.toUpperCase())
                    const n = /^on[A-Z]/.test(camel) ? "ink" + camel.slice(2) : camel
                    const v = String(s[k]).replace(/^#/, "")
                    if (c.hasOwnProperty(n) && /^[0-9a-fA-F]{6,8}$/.test(v)) c[n] = "#" + v
                }
            } catch (e) {}
        }
        if (typeof schemePath === "undefined") return
        x.open("GET", "file://" + schemePath)
        x.send()
    }
    Timer { interval: 2500; running: true; repeat: true; triggeredOnStart: true; onTriggered: win.loadScheme() }

    // ───────────── Логика ─────────────
    property string expr: ""
    property string lastExpr: ""
    property bool fresh: false
    property bool error: false
    property bool sci: false

    readonly property var ops: ["+", "-", "*", "/", "^"]
    function last() { return expr.slice(-1) }
    function valueEnd(ch) { return /[0-9.)πe%!]/.test(ch) }

    function tokenize(s) {
        const out = []
        let i = 0
        while (i < s.length) {
            const ch = s[i]
            const m = /^(\d+\.?\d*|\.\d+)(E[+-]?\d+)?/.exec(s.slice(i))
            if (m) { out.push({ t: "n", v: parseFloat(m[0].replace("E", "e")) }); i += m[0].length; continue }
            if (ch === "π") out.push({ t: "n", v: Math.PI })
            else if (ch === "e") out.push({ t: "n", v: Math.E })
            else if ("+-*/^".includes(ch)) out.push({ t: "op", v: ch })
            else if (ch === "%" || ch === "!") out.push({ t: "post", v: ch })
            else if (ch === "(" || ch === ")") out.push({ t: ch })
            else if (ch === "√") out.push({ t: "fn" })
            else throw "bad"
            i++
        }
        return out
    }

    function fact(n) {
        if (n < 0 || n !== Math.floor(n) || n > 170) return NaN
        let r = 1
        for (let k = 2; k <= n; k++) r *= k
        return r
    }

    function evaluate(s) {
        const tk = tokenize(s)
        let p = 0
        const at = (t, v) => p < tk.length && tk[p].t === t && (v === undefined || tk[p].v === v)
        const startsValue = () => p < tk.length && (tk[p].t === "n" || tk[p].t === "(" || tk[p].t === "fn")

        function primary() {
            if (at("n")) return tk[p++].v
            if (at("(")) {
                p++
                const v = sum()
                if (at(")")) p++
                else if (p < tk.length) throw "paren"
                return v
            }
            if (at("fn")) { p++; return Math.sqrt(postfix()) }
            throw "syntax"
        }
        function postfix() {
            let v = primary()
            while (at("post")) v = tk[p++].v === "%" ? v / 100 : fact(v)
            return v
        }
        function power() {
            const b = postfix()
            if (at("op", "^")) { p++; return Math.pow(b, unary()) }
            return b
        }
        function unary() {
            if (at("op", "-")) { p++; return -unary() }
            if (at("op", "+")) { p++; return unary() }
            return power()
        }
        function product() {
            let v = unary()
            for (;;) {
                if (at("op", "*")) { p++; v *= unary() }
                else if (at("op", "/")) { p++; v /= unary() }
                else if (startsValue()) v *= unary()      // 2π, 3(4+1)
                else return v
            }
        }
        function sum() {
            let v = product()
            for (;;) {
                if (at("op", "+")) { p++; v += product() }
                else if (at("op", "-")) { p++; v -= product() }
                else return v
            }
        }
        const v = sum()
        if (p !== tk.length) throw "trailing"
        if (!isFinite(v)) throw "nan"
        return v
    }

    function fmt(v) {
        if (v === 0) return "0"
        const a = Math.abs(v)
        if (a >= 1e15 || a < 1e-7)
            return v.toExponential(9).replace(/\.?0+e/, "e").replace("e", "E")
        return String(parseFloat(v.toPrecision(14)))
    }

    function tryEval(s) {
        s = s.replace(/[+\-*/^(√]+$/, "")
        if (!s) return null
        try { return fmt(evaluate(s)) } catch (e) { return null }
    }

    readonly property string preview: {
        if (fresh || error) return ""
        if (!/[+\-*/^%!√(πe]/.test(expr.slice(1))) return ""
        const r = tryEval(expr)
        return r === null || r === expr ? "" : r
    }

    function input(k) {
        error = false
        const l = last()
        if (/[0-9]/.test(k)) {
            if (fresh) { lastExpr = ""; expr = "" }
            if (/(^|[^0-9.E])0$/.test(expr)) expr = expr.slice(0, -1)
            expr += k
        } else if (k === ".") {
            if (fresh) { lastExpr = ""; expr = "" }
            const cur = /[0-9.]*$/.exec(expr)[0]
            if (cur.includes(".")) return
            expr += cur === "" ? "0." : "."
        } else if (k === "-" || ops.includes(k)) {
            if (expr === "" || l === "(" || l === "√") { if (k === "-") expr += k; else return }
            else if (ops.includes(l)) {
                if (k === "-" && "*/^".includes(l)) expr += k
                else expr = expr.replace(/[+\-*/^]+$/, "") + k
            } else expr += k
        } else if (k === "%" || k === "!") {
            if (valueEnd(l)) expr += k
        } else if (k === "()") {
            const open = (expr.match(/\(/g) || []).length - (expr.match(/\)/g) || []).length
            expr += open > 0 && valueEnd(l) ? ")" : "("
        } else if (k === "(" || k === ")") {
            expr += k
        } else if (k === "√") {
            expr = fresh ? "√(" + expr + ")" : expr + "√("
        } else if (k === "π" || k === "e") {
            if (fresh) { lastExpr = ""; expr = "" }
            expr += k
        } else if (k === "±") {
            if (fresh) expr = expr.startsWith("-") ? expr.slice(1) : "-" + expr
            else {
                const m = /\(-([0-9.E+]+|π|e)$/.exec(expr)
                if (m) expr = expr.slice(0, m.index) + m[1]
                else {
                    const n = /([0-9.]+(E[+-]?\d+)?|π|e)$/.exec(expr)
                    if (n) expr = expr.slice(0, n.index) + "(-" + n[1]
                }
            }
        } else if (k === "back") {
            if (fresh) { expr = ""; lastExpr = "" }
            else expr = expr.endsWith("√(") ? expr.slice(0, -2) : expr.slice(0, -1)
        } else if (k === "ac") {
            expr = ""; lastExpr = ""
        } else if (k === "=") {
            if (expr === "" || fresh) return
            const open = (expr.match(/\(/g) || []).length - (expr.match(/\)/g) || []).length
            const full = expr + ")".repeat(Math.max(0, open))
            try {
                const r = fmt(evaluate(full))
                lastExpr = full
                shownExpr = ""        // результат «прорастает» целиком
                expr = r
                fresh = true
                popAnim.restart()
            } catch (e) {
                error = true
                shakeAnim.restart()
            }
            return
        }
        fresh = false
    }

    ListModel { id: charModel }
    property string shownExpr: ""
    function glyphOf(ch) {
        return ({ ".": ",", "*": "×", "/": "÷", "-": "−", "E": "ᴇ" })[ch] || ch
    }
    function gapsOf(s) {
        // пробел после цифры, если дальше в целой части кратно 3 цифр
        const g = new Array(s.length).fill(false)
        const re = /\d+/g
        let m
        while ((m = re.exec(s)) !== null) {
            const prev = s[m.index - 1]
            if (prev === "." || prev === "E" || prev === "+" && s[m.index - 2] === "E"
                || prev === "-" && s[m.index - 2] === "E") continue
            const L = m[0].length
            for (let i = 0; i < L - 1; i++)
                if ((L - 1 - i) % 3 === 0) g[m.index + i] = true
        }
        return g
    }
    function syncChars() {
        const s = expr, old = shownExpr
        let p = 0
        while (p < s.length && p < old.length && s[p] === old[p]) p++
        if (charModel.count > old.length) { charModel.clear(); p = 0 }
        while (charModel.count > p) charModel.remove(charModel.count - 1)
        const g = gapsOf(s)
        for (let i = 0; i < p; i++)
            if (charModel.get(i).gap !== g[i]) charModel.setProperty(i, "gap", g[i])
        const stagger = s.length - p > 1 ? Math.min(25, 220 / (s.length - p)) : 0
        for (let i = p; i < s.length; i++)
            charModel.append({ ch: glyphOf(s[i]), gap: g[i], delay: Math.round((i - p) * stagger) })
        shownExpr = s
    }
    onExprChanged: syncChars()

    // вид для экрана: группы разрядов, запятая, настоящие знаки
    function pretty(s) {
        return s.replace(/(\d+)(\.\d*)?(E[+-]?\d+)?/g, function (m, i, f, e) {
                    return i.replace(/\B(?=(\d{3})+(?!\d))/g, " ") + (f || "") + (e || "")
                })
                .replace(/\./g, ",").replace(/\*/g, "×").replace(/\//g, "÷")
                .replace(/-/g, "−").replace(/E/g, "ᴇ")
    }

    // буфер обмена через невидимый TextEdit
    TextEdit { id: clip; visible: false }
    function copy() { clip.text = pretty(expr).replace(/ /g, ""); clip.selectAll(); clip.copy() }
    function paste() {
        clip.text = ""; clip.paste()
        const t = clip.text.replace(/[\s  ]/g, "").replace(/,/g, ".").replace(/×/g, "*")
                  .replace(/÷/g, "/").replace(/[−–]/g, "-")
        if (/^[0-9.+\-*/^%!()πe√]+$/.test(t)) { if (fresh) expr = ""; expr += t; fresh = false; error = false }
    }

    // ───────────── Клавиатура ─────────────
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier
            if (ctrl && e.key === Qt.Key_C) { win.copy(); e.accepted = true; return }
            if (ctrl && e.key === Qt.Key_V) { win.paste(); e.accepted = true; return }
            let k = null
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.text === "=") k = "="
            else if (e.key === Qt.Key_Backspace) k = "back"
            else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Delete) k = "ac"
            else if (e.text === "," || e.text === ".") k = "."
            else if (e.text === "p") k = "π"
            else if (e.text === "r") k = "√"
            else if (e.text.length === 1 && "0123456789+-*/^%!()e".includes(e.text)) k = e.text
            if (k === null) return
            e.accepted = true
            const btn = pad.keyFor(k)
            if (btn) btn.flash()
            win.input(k)
        }
    }

    // ───────────── Интерфейс ─────────────
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 8

        // верхняя строка: переключатель научных функций
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            Item { Layout.fillWidth: true }
            Key {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                icon: "function"
                a11yName: "Научные функции"
                selected: win.sci
                bg: win.sci ? c.secondaryContainer : c.surface
                fg: win.sci ? c.inkSecondaryContainer : c.inkSurfaceVariant
                onActivated: win.sci = !win.sci
            }
        }

        // дисплей
        Item {
            id: display
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 96
            clip: true

            Column {
                id: dcol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.bottomMargin: 4
                spacing: 2

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    text: win.lastExpr ? win.pretty(win.lastExpr) + " =" : ""
                    visible: text !== ""
                    color: c.inkSurfaceVariant
                    font.family: win.ff
                    font.pixelSize: 16
                    elide: Text.ElideLeft
                }
                // крупное выражение: каждый символ — отдельный элемент,
                // новые символы «всплывают» с пружинной анимацией
                Item {
                    id: big
                    width: parent.width
                    height: 60
                    transformOrigin: Item.Right
                    clip: false

                    TextMetrics {
                        id: tm
                        font.family: win.ff
                        font.pixelSize: 48
                        text: win.pretty(win.expr)
                    }
                    readonly property real fs: tm.advanceWidth <= 0 ? 48
                        : Math.max(24, Math.min(48, 48 * big.width / (tm.advanceWidth + 4)))
                    property real fsAnim: fs
                    Behavior on fsAnim { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.2 } }

                    Text {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: "0"
                        opacity: win.expr === "" ? 1 : 0
                        color: c.inkSurfaceVariant
                        font.family: win.ff
                        font.pixelSize: 48
                        // появляется плавно, исчезает сразу — чтобы не накладываться на цифры
                        Behavior on opacity { enabled: win.expr === ""; NumberAnimation { duration: 180 } }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        Repeater {
                            model: charModel
                            // Появление цифры: «выезжает» справа с пружинным доводом
                            // и одновременно «оседает» по толщине — жирная → обычная
                            // (переменная ось wght у Google Sans Flex, приём M3 Expressive).
                            delegate: Item {
                                id: cell
                                required property string ch
                                required property bool gap
                                required property int delay
                                property real t: 0          // прогресс 0 → 1 (с лёгким перелётом)

                                width: mNormal.advanceWidth + (gap ? big.fsAnim * 0.22 : 0)
                                height: big.height
                                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                                Text {
                                    id: glyph
                                    anchors.bottom: parent.bottom
                                    x: (1 - cell.t) * big.fsAnim * 0.7     // выезжает справа
                                    text: cell.ch
                                    color: c.inkSurface
                                    opacity: Math.max(0, Math.min(1, cell.t * 1.6))
                                    font.family: win.ff
                                    font.pixelSize: big.fsAnim
                                    font.variableAxes: ({ "wght": 400 + 320 * Math.max(0, 1 - cell.t) })
                                }
                                TextMetrics { id: mNormal; font.family: win.ff; font.pixelSize: big.fsAnim; text: cell.ch }

                                SequentialAnimation {
                                    running: true
                                    PauseAnimation { duration: cell.delay }
                                    SpringAnimation { target: cell; property: "t"; to: 1; spring: 3.2; damping: 0.36; epsilon: 0.002 }
                                }
                            }
                        }
                    }
                }
                Text {
                    width: parent.width
                    height: 30
                    horizontalAlignment: Text.AlignRight
                    text: win.error ? (win.ru ? "Ошибка" : "Error") : (win.preview ? win.pretty(win.preview) : "")
                    color: win.error ? c.error : c.inkSurfaceVariant
                    font.family: win.ff
                    font.pixelSize: 24
                    elide: Text.ElideLeft
                }
            }

            SequentialAnimation {
                id: popAnim
                NumberAnimation { target: big; property: "scale"; to: 1.06; duration: 90; easing.type: Easing.OutCubic }
                SpringAnimation { target: big; property: "scale"; to: 1; spring: 4; damping: 0.3 }
            }
            SequentialAnimation {
                id: shakeAnim
                loops: 1
                NumberAnimation { target: dcol; property: "anchors.rightMargin"; to: 16; duration: 50 }
                NumberAnimation { target: dcol; property: "anchors.rightMargin"; to: 2; duration: 70 }
                SpringAnimation { target: dcol; property: "anchors.rightMargin"; to: 8; spring: 5; damping: 0.25 }
            }
        }

        // панель клавиш
        Rectangle {
            id: pad
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(win.height - 12 - 48 - 8 - 124, 460)
            radius: 28
            color: c.surfaceContainer

            property var map: ({})
            function keyFor(k) { return map[k] }

            component PadKey: Key {
                property string k
                Layout.fillWidth: true
                Layout.fillHeight: true
                fontFamily: win.ff
                Component.onCompleted: pad.map[k] = this
                onActivated: win.input(k)
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 4

                // научный ряд
                RowLayout {
                    id: sciRow
                    Layout.fillWidth: true
                    Layout.preferredHeight: win.sci ? 44 : 0
                    Layout.maximumHeight: Layout.preferredHeight
                    Layout.fillHeight: false
                    opacity: win.sci ? 1 : 0
                    visible: Layout.preferredHeight > 1
                    spacing: 4
                    Behavior on Layout.preferredHeight { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.3 } }
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Repeater {
                        model: [["√", "√", "Корень"], ["^", "xʸ", "Степень"], ["!", "n!", "Факториал"],
                                ["π", "π", "Пи"], ["e", "e", "Число e"]]
                        PadKey {
                            required property var modelData
                            k: modelData[0]
                            text: modelData[1]
                            a11yName: modelData[2]
                            maxSize: 44
                            labelSize: 17
                            bg: c.surfaceContainerHigh
                            fg: c.inkSurfaceVariant
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 4
                    rowSpacing: 4
                    columnSpacing: 4

                    Repeater {
                        // [клавиша, подпись, иконка, тип, имя для скринридера]
                        model: [
                            ["ac", "AC", "", "clear", "Очистить всё"], ["()", "( )", "", "fn", "Скобки"],
                            ["%", "%", "", "fn", "Процент"], ["/", "÷", "", "op", "Разделить"],
                            ["7", "7"], ["8", "8"], ["9", "9"], ["*", "×", "", "op", "Умножить"],
                            ["4", "4"], ["5", "5"], ["6", "6"], ["-", "−", "", "op", "Минус"],
                            ["1", "1"], ["2", "2"], ["3", "3"], ["+", "+", "", "op", "Плюс"],
                            ["0", "0"], [".", ",", "", "num", "Запятая"],
                            ["back", "", "backspace", "fn", "Стереть"], ["=", "=", "", "eq", "Равно"]
                        ]
                        PadKey {
                            required property var modelData
                            readonly property string kind: modelData[3] || "num"
                            k: modelData[0]
                            text: modelData[1]
                            icon: modelData[2] || ""
                            a11yName: modelData[4] || modelData[1]
                            labelSize: kind === "op" || kind === "eq" ? Math.round(size * 0.42)
                                                                       : Math.round(size * 0.36)
                            fontWeight: kind === "num" ? 400 : 500
                            // фигуры: цифры — круги, операторы — 8-лепестковое «печенье»,
                            // «=» — 12-лепестковая «шестерёнка», которая проворачивается при нажатии
                            lobes: kind === "op" ? 8 : kind === "eq" ? 12 : 0
                            depth: kind === "op" ? 0.10 : kind === "eq" ? 0.12 : 0
                            spin: kind === "op" ? 22.5 : kind === "eq" ? 30 : 0
                            rotating: kind === "eq"
                            bg: kind === "op" ? c.secondaryContainer
                              : kind === "eq" ? c.primary
                              : kind === "clear" ? c.tertiaryContainer
                              : kind === "fn" ? c.surfaceContainerHighest
                              : c.surfaceContainerHigh
                            fg: kind === "op" ? c.inkSecondaryContainer
                              : kind === "eq" ? c.inkPrimary
                              : kind === "clear" ? c.inkTertiaryContainer
                              : kind === "fn" ? c.inkSurfaceVariant
                              : c.inkSurface
                            onHeld: if (k === "back") { flash(); win.input("ac") }
                        }
                    }
                }
            }
        }
    }
}
