import QtQuick 2.6
import Qt5MozillaNext153 1.0

Rectangle {
    id: root
    color: "white"
    width: 854
    height: 480

    Rectangle {
        id: bar
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 48
        color: "#202020"

        Row {
            id: buttons
            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 6 }
            spacing: 6
            Repeater {
                model: [
                    { label: "‹", act: function() { web.goBack() } },
                    { label: "›", act: function() { web.goForward() } },
                    { label: web.loading ? "×" : "↻", act: function() { web.loading ? web.stop() : web.reload() } }
                ]
                Rectangle {
                    width: 40; height: 36; radius: 4; color: "#404040"
                    Text { anchors.centerIn: parent; text: modelData.label; color: "white"; font.pixelSize: 24 }
                    MouseArea { anchors.fill: parent; onClicked: modelData.act() }
                }
            }
        }

        Rectangle {
            id: closeButton
            anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 6 }
            width: 40; height: 36; radius: 4; color: "#404040"
            Text { anchors.centerIn: parent; text: "✕"; color: "white"; font.pixelSize: 22 }
            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
        }

        Rectangle {
            id: settingsButton
            anchors { right: closeButton.left; verticalCenter: parent.verticalCenter; rightMargin: 6 }
            width: 40; height: 36; radius: 4; color: settingsPanel.visible ? "#3080ff" : "#404040"
            Text { anchors.centerIn: parent; text: "⚙"; color: "white"; font.pixelSize: 22 }
            MouseArea { anchors.fill: parent; onClicked: settingsPanel.visible = !settingsPanel.visible }
        }

        // to Hildon's task switcher (the open applications), the shell stays
        Rectangle {
            id: switcherButton
            anchors { right: settingsButton.left; verticalCenter: parent.verticalCenter; rightMargin: 6 }
            width: 40; height: 36; radius: 4; color: "#404040"
            Text { anchors.centerIn: parent; text: "▦"; color: "white"; font.pixelSize: 22 }
            MouseArea { anchors.fill: parent; onClicked: hildon.taskSwitcher() }
        }

        Rectangle {
            anchors { left: buttons.right; right: switcherButton.left; verticalCenter: parent.verticalCenter; leftMargin: 6; rightMargin: 6 }
            height: 36; radius: 4; color: "white"
            TextInput {
                id: address
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                font.pixelSize: 20
                clip: true
                text: web.url
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
                onAccepted: {
                    var u = text.trim()
                    if (u.indexOf("://") < 0 && u.indexOf("about:") !== 0)
                        u = "https://" + u
                    shellSettings.pageHost(root.hostOf(u))
                    web.url = u
                    web.forceActiveFocus()
                }
            }
        }

        Rectangle {
            anchors { left: parent.left; bottom: parent.bottom }
            height: 3; color: "#3080ff"
            width: web.loading ? parent.width * web.loadProgress / 100 : 0
        }
    }

    // Ctrl+L: into the address line with its text selected, as in desktop browsers
    Shortcut {
        sequence: "Ctrl+L"
        context: Qt.ApplicationShortcut
        onActivated: {
            address.forceActiveFocus()
            address.selectAll()
        }
    }

    // the host of an http(s) address, "" for anything else
    function hostOf(url) {
        var m = /^https?:\/\/([^\/:?#]+)/i.exec(String(url))
        return m ? m[1].toLowerCase() : ""
    }

    // JavaScript is switched per site: a page that arrives through a link or
    // a redirect at a site with the other setting is loaded once more with it
    Connections {
        target: web
        onUrlChanged: {
            if (shellSettings.pageHost(root.hostOf(web.url)))
                web.reload()
        }
    }
    Connections {
        target: shellSettings
        onReloadWanted: web.reload()
    }

    // Date and time inputs open Gecko's picker, which EmbedLite has no UI for,
    // and their segmented fields take no text from the N9's on-screen
    // keyboard. Turn them into text fields, also those a script adds later.
    // A date typed as 19900517, 17.05.1990 or 900517 is rewritten to the
    // input's own format 1990-05-17 when the field is left, because forms
    // send the value as it is.
    readonly property string dateInputScript: "(function () {" +
        "var root = document.documentElement;" +
        "if (!root || root.hasAttribute('data-n9-dates')) return;" +
        "root.setAttribute('data-n9-dates', '1');" +
        "var hint = { 'date': 'JJJJ-MM-TT', 'datetime-local': 'JJJJ-MM-TT hh:mm'," +
        " 'month': 'JJJJ-MM', 'week': 'JJJJ-W00', 'time': 'hh:mm' };" +
        "function fix() {" +
        " var l = document.getElementsByTagName('input');" +
        " for (var i = 0; i < l.length; i++) {" +
        "  var t = (l[i].getAttribute('type') || '').toLowerCase();" +
        "  if (hint[t]) {" +
        "   l[i].setAttribute('data-was-type', t); l[i].type = 'text';" +
        "   if (!l[i].placeholder) l[i].placeholder = hint[t];" +
        "  }" +
        " }" +
        "}" +
        "function two(x) { return (x.length < 2 ? '0' : '') + x; }" +
        "function iso(v) {" +
        " var p = v.split(/[^0-9]+/).filter(function (x) { return x; }), d = p.join(''), y, m, t;" +
        " var c = new Date().getFullYear() % 100;" +
        " function full(yy) { return (parseInt(yy, 10) <= c ? '20' : '19') + yy; }" +
        " if (p.length === 3 && p[0].length === 4) { y = p[0]; m = p[1]; t = p[2]; }" +
        " else if (p.length === 3) { t = p[0]; m = p[1]; y = p[2].length === 2 ? full(p[2]) : p[2]; }" +
        " else if (d.length === 8 && /^(19|20)/.test(d)) { y = d.slice(0, 4); m = d.slice(4, 6); t = d.slice(6); }" +
        " else if (d.length === 8) { t = d.slice(0, 2); m = d.slice(2, 4); y = d.slice(4); }" +
        " else if (d.length === 6) { y = full(d.slice(0, 2)); m = d.slice(2, 4); t = d.slice(4); }" +
        " else return null;" +
        " m = two(m); t = two(t);" +
        " if (y.length !== 4 || +m < 1 || +m > 12 || +t < 1 || +t > 31) return null;" +
        " return y + '-' + m + '-' + t;" +
        "}" +
        "function put(e, v) {" +
        " var d = window.HTMLInputElement && Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');" +
        " if (d && d.set) d.set.call(e, v); else e.value = v;" +
        "}" +
        "function tell(e, type) { var ev = document.createEvent('Event'); ev.initEvent(type, true, true); e.dispatchEvent(ev); }" +
        "function normalise(ev) {" +
        " var e = ev.target;" +
        " if (!e || e.getAttribute('data-was-type') !== 'date') return;" +
        " var v = iso(e.value || '');" +
        " if (v && v !== e.value) { put(e, v); tell(e, 'input'); tell(e, 'change'); }" +
        "}" +
        "document.addEventListener('focusout', normalise, true);" +
        "document.addEventListener('change', normalise, true);" +
        "fix();" +
        "new MutationObserver(fix).observe(root," +
        " { childList: true, subtree: true, attributes: true, attributeFilter: ['type'] });" +
        "})();"
    Connections {
        target: web
        onLoadingChanged: if (!web.loading) {
            web.runJavaScript(root.dateInputScript)
            if (shellSettings.passwordsAsText)
                web.runJavaScript(root.passwordScript(true))
        }
    }

    // ⚙ "Passwörter als Text": password fields as plain text fields (and
    // back), for when the on-screen keyboard will not stay up on them
    function passwordScript(on) {
        return "(function () {" +
            "var root = document.documentElement; if (!root) return;" +
            "root.setAttribute('data-n9-pw', '" + (on ? "on" : "off") + "');" +
            "function fix() {" +
            " var on = root.getAttribute('data-n9-pw') === 'on';" +
            " var l = document.getElementsByTagName('input');" +
            " for (var i = 0; i < l.length; i++) {" +
            "  var t = (l[i].getAttribute('type') || '').toLowerCase();" +
            "  if (on && t === 'password') { l[i].setAttribute('data-was-password', '1'); l[i].type = 'text'; }" +
            "  else if (!on && l[i].getAttribute('data-was-password')) { l[i].removeAttribute('data-was-password'); l[i].type = 'password'; }" +
            " }" +
            "}" +
            "fix();" +
            "if (!root.hasAttribute('data-n9-pw-watch')) {" +
            " root.setAttribute('data-n9-pw-watch', '1');" +
            " new MutationObserver(fix).observe(root, { childList: true, subtree: true, attributes: true, attributeFilter: ['type'] });" +
            "}" +
            "})();"
    }
    Connections {
        target: shellSettings
        onPasswordsAsTextChanged: web.runJavaScript(root.passwordScript(shellSettings.passwordsAsText))
    }

    QmlMozView {
        id: web
        objectName: "web"
        nativeWindow: contentWindow
        anchors { left: parent.left; right: parent.right; top: bar.bottom; bottom: parent.bottom }
        active: true
        focus: true
        // The N950's screen is landscape; qtmozembed otherwise sizes Gecko's
        // window for a portrait-native (Sailfish) screen, transposed.
        orientation: Qt.LandscapeOrientation
        Component.onCompleted: web.url = startUrl
    }

    // the shell's switches, over the page's top right corner
    Rectangle {
        id: settingsPanel
        objectName: "settingsPanel"
        visible: false
        z: 1
        anchors { right: parent.right; top: bar.bottom }
        width: 360
        height: switches.height + 12
        color: "#303030"
        MouseArea { anchors.fill: parent }

        Column {
            id: switches
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 6 }
            Repeater {
                model: [
                    { label: "Animationen", key: "animations" },
                    { label: "Werbung blockieren", key: "adblock" },
                    { label: "JavaScript (diese Seite)", key: "scripts" },
                    { label: "Daten sparen (2G)", key: "dataSaver" },
                    { label: "Passwörter als Text", key: "passwordsAsText" }
                ]
                Item {
                    width: switches.width; height: 56
                    property bool on: shellSettings[modelData.key]
                    Text {
                        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                        text: modelData.label; color: "white"; font.pixelSize: 22
                    }
                    Rectangle {
                        id: track
                        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        width: 64; height: 32; radius: 16
                        color: parent.on ? "#3080ff" : "#606060"
                        Rectangle {
                            width: 28; height: 28; radius: 14; color: "white"
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.parent.on ? parent.width - width - 2 : 2
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: shellSettings[modelData.key] = !parent.on
                    }
                }
            }
        }
    }

    Timer {
        id: swipeStep
        property int step: 0
        interval: 30
        repeat: true
        onTriggered: {
            var x = web.width / 2, y0 = web.height - 40, y1 = 40
            if (step === 0) {
                web.synthTouchBegin([Qt.point(x, y0)])
            } else if (step < 10) {
                web.synthTouchMove([Qt.point(x, y0 + (y1 - y0) * step / 10)])
            } else {
                web.synthTouchEnd([Qt.point(x, y1)])
                stop()
            }
            step++
        }
    }
    Timer {
        id: swipes
        property int left: scrollTestSwipes
        interval: 2000
        repeat: true
        onTriggered: {
            if (left-- <= 0) {
                stop()
                return
            }
            swipeStep.step = 0
            swipeStep.start()
        }
    }
    Timer {
        interval: scrollTestStart * 1000
        running: scrollTestSwipes > 0
        onTriggered: swipes.start()
    }

    // EMBEDLITE_SHELL_PINCHTEST=<seconds>: two fingers move apart once
    Timer {
        id: pinchStep
        property int step: 0
        interval: 30
        repeat: true
        onTriggered: {
            var cx = web.width / 2, cy = web.height / 2, d = 40 + step * 14
            if (step === 0) {
                web.synthTouchBegin([Qt.point(cx - d, cy), Qt.point(cx + d, cy)])
            } else if (step < 12) {
                web.synthTouchMove([Qt.point(cx - d, cy), Qt.point(cx + d, cy)])
            } else {
                web.synthTouchEnd([Qt.point(cx - d, cy), Qt.point(cx + d, cy)])
                stop()
            }
            step++
        }
    }
    Timer {
        interval: pinchTestStart * 1000
        running: pinchTestStart > 0
        onTriggered: { pinchStep.step = 0; pinchStep.start() }
    }
}
