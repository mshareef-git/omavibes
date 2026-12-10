import QtQuick
import Quickshell
import qs.Ui

BarWidget {
    id: root

    moduleName: "io.github.mshareef-git.omavibes"

    readonly property bool opened:
        panelLoader.item ? panelLoader.item.opened === true : false

    readonly property bool popoutSwitchClosing:
        panelLoader.item
            ? panelLoader.item.popoutSwitchClosing === true
            : false

    function open() {
        if (panelLoader.item)
            panelLoader.item.open()
        else if (panelLoader.status === Loader.Error)
            console.error("OmaVibes: cannot open panel because Panel.qml failed to load")
    }

    function close() {
        if (panelLoader.item)
            panelLoader.item.close()
    }

    function toggle() {
        if (panelLoader.item)
            panelLoader.item.toggle()
        else if (panelLoader.status === Loader.Error)
            console.error("OmaVibes: cannot toggle panel because Panel.qml failed to load")
    }

    function closeForPopoutSwitch() {
        if (panelLoader.item && panelLoader.item.closeForPopoutSwitch)
            panelLoader.item.closeForPopoutSwitch()
    }

    function injectPanel() {
        if (!panelLoader.item)
            return

        panelLoader.item.bar = root.bar
        panelLoader.item.anchorItem = button
        panelLoader.item.hostWidget = root
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    onBarChanged: injectPanel()

    Loader {
        id: panelLoader
        active: true
        source: Qt.resolvedUrl("Panel.qml")
        visible: false

        onLoaded: {
            root.injectPanel()
            Qt.callLater(root.injectPanel)
        }

        onStatusChanged: {
            if (status === Loader.Error) {
                console.error("OmaVibes: failed to load Panel.qml")
            }
        }
    }

    WidgetButton {
        id: button

        anchors.fill: parent
        bar: root.bar

        // Keep the existing OmaVibes keyboard icon.
        text: "⌨"
        tooltipText: panelLoader.status === Loader.Error ? "OmaVibes (panel load error)" : "OmaVibes"

        onPressed: function(buttonCode) {
            if (buttonCode === Qt.LeftButton)
                root.toggle()
        }
    }
}
