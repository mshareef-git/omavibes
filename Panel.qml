import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui
import "GuideData.js" as Guide
import "VolumePalette.js" as Palette

Panel {
    id: root

    moduleName: "io.github.mshareef-git.omavibes"
    manageIpc: false

    property var anchorItem: null
    property var hostWidget: null
    property var omaState: OmaVibesState

    property string searchText: ""
    property bool favoritesOnly: false
    property string settingsPage: "menu"
    property string guideTopic: ""
    readonly property bool gradientAppearance: omaState.appearance === "gradient"
    readonly property var appearanceColors: Palette.accents(volumePaletteText,[Commons.Color.accent,Commons.Color.urgent,Commons.Color.foreground,Commons.Color.muted])
    component AccentIcon: Text {
        textFormat: Text.PlainText
    }
    function actionColor(index,fallback) {
        return gradientAppearance ? appearanceColors[index] : fallback
    }
    property string volumePaletteText: ""
    property FileView volumePaletteFile: FileView {
        path: (Commons.Color.currentThemePath || Quickshell.env("HOME") + "/.local/state/omarchy/current/theme") + "/colors.toml"
        watchChanges: true
        printErrors: false
        onLoaded: root.volumePaletteText = text()
        onLoadFailed: root.volumePaletteText = ""
        onFileChanged: reload()
    }
    property Timer paletteReloadTimer: Timer {
        interval: 25
        onTriggered: root.volumePaletteFile.reload()
    }
    Connections {
        target: Commons.Color
        ignoreUnknownSignals: true
        function onAccentChanged() { root.paletteReloadTimer.restart() }
        function onForegroundChanged() { root.paletteReloadTimer.restart() }
        function onBackgroundChanged() { root.paletteReloadTimer.restart() }
        function onUrgentChanged() { root.paletteReloadTimer.restart() }
        function onMutedChanged() { root.paletteReloadTimer.restart() }
        function onThemeShellValuesChanged() { root.paletteReloadTimer.restart() }
    }
    property real compactHeight: Commons.Style.space(510)

    function updateCompactHeight() {
        if (root.activeView === "sounds")
            root.compactHeight = Math.ceil(content.implicitHeight + Commons.Style.space(4));
    }

    component SettingsRow: Rectangle {
        id: settingRow
        scale: Commons.Style.duration(140) > 0 && hit.containsMouse ? 1.012 : 1
        Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
        property string title: ""
        property string detail: ""
        property bool chosen: false
        property bool choice: false
        signal activated
        width: parent.width
        height: 60
        radius: 0
        color: chosen ? Commons.Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent) : hit.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
        border.width: 1
        border.color: chosen ? Commons.Color.accent : Commons.Color.popups.border
        Column {
            anchors.left: parent.left
            anchors.right: marker.left
            anchors.leftMargin: 14
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            Text {
                width: parent.width
                text: settingRow.title
                textFormat: Text.PlainText
                color: Commons.Color.popups.text
                font.family: root.uiFont
                font.pixelSize: 14
                font.bold: true
            }
            Text {
                width: parent.width
                text: settingRow.detail
                textFormat: Text.PlainText
                color: Commons.Color.muted
                font.family: root.uiFont
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
        AccentIcon {
            id: marker
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: choice ? (chosen ? "\uf192" : "\uf10c") : "\uf105"
            color: chosen ? Commons.Color.accent : Commons.Color.muted
            font.family: root.uiFont
            font.pixelSize: 16
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: settingRow.activated()
        }
    }
    onSettingsPageChanged: {
        if (settingsScroll)
            settingsScroll.contentY = 0;
    }
    onGuideTopicChanged: {
        if (settingsScroll)
            settingsScroll.contentY = 0;
    }
    property int highlightedIndex: -1
    property string activeView: "sounds" // "sounds" | "profile" | "stats"

    readonly property string uiFont: root.bar ? root.bar.fontFamily : Commons.Style.font.family

    readonly property color vizPrimary: Commons.Color.accent

    readonly property var filteredPacks: omaState && omaState.packs ? omaState.packs.filter(p => p.name.toLowerCase().includes(searchText.toLowerCase()) && (!favoritesOnly || omaState.favoritePacks.indexOf(p.name) >= 0)) : []

    function formatPackName(name) {
        if (!name)
            return "";

        var special = {
            "nl": "NL",
            "osu": "OSU",
            "nk": "NK",
            "eg": "EG",
            "pbt": "PBT",
            "abs": "ABS",
            "mx": "MX",
            "8": "8"
        };

        return name.split(" ").map(function (word) {
            var lower = word.toLowerCase();

            if (special[lower])
                return special[lower];

            if (lower === "cherrymx")
                return "CherryMX";

            if (!word.length)
                return word;

            return word.charAt(0).toUpperCase() + word.slice(1);
        }).join(" ");
    }

    function open() {
        root.activeView = "sounds";
        root.controller.show();
        Qt.callLater(function () {
            if (searchField)
                searchField.forceActiveFocus();
        });
    }

    function close() {
        root.searchText = "";
        root.highlightedIndex = -1;
        root.controller.hide();
    }

    onOpenedChanged: {
        if (omaState) {
            omaState.panelOpened = root.opened;
            if (root.opened && omaState.loadAnalytics)
                omaState.loadAnalytics();
        }
    }

    function toggle() {
        if (root.opened)
            root.close();
        else
            root.open();
    }

    function resetHighlight() {
        Qt.callLater(function () {
            highlightedIndex = filteredPacks.length > 0 ? 0 : -1;

            if (highlightedIndex >= 0)
                packList.positionViewAtIndex(highlightedIndex, ListView.Beginning);
        });
    }

    function moveHighlight(direction) {
        if (filteredPacks.length === 0) {
            highlightedIndex = -1;
            return;
        }

        var nextIndex = highlightedIndex + direction;

        if (nextIndex < 0)
            nextIndex = 0;

        if (nextIndex >= filteredPacks.length)
            nextIndex = filteredPacks.length - 1;

        highlightedIndex = nextIndex;

        packList.positionViewAtIndex(highlightedIndex, ListView.Contain);
    }

    function syncPlaybackFocus() {
        if (root.activeView !== "sounds" || omaState.requestedPack || omaState.isPlaying)
            keyCatcher.forceActiveFocus();
        else
            searchField.forceActiveFocus();
    }

    function showView(view) {
        root.activeView = view;
        root.syncPlaybackFocus();
    }

    function stopPlayback() {
        omaState.stop();
        root.highlightedIndex = -1;
        root.syncPlaybackFocus();
    }

    function activatePack(name) {
        omaState.togglePack(name);
        root.highlightedIndex = -1;
        root.syncPlaybackFocus();
    }

    function playHighlighted() {
        if (highlightedIndex >= 0 && highlightedIndex < filteredPacks.length)
            activatePack(filteredPacks[highlightedIndex].name);
    }

    component BrightScrollBar: ScrollBar {
        id: scroll
        policy: ScrollBar.AsNeeded
        implicitWidth: 11
        minimumSize: 0.15
        contentItem: Rectangle {
            implicitWidth: 11
            implicitHeight: 48
            radius: 0
            color: scroll.pressed || scroll.hovered ? Commons.Color.accent : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.72)
        }
        background: Rectangle {
            radius: 0
            color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.1)
        }
    }

    KeyboardPanel {
        id: panel

        anchorItem: root.anchorItem
        owner: root.hostWidget || root
        bar: root.bar
        open: root.opened
        focusTarget: keyCatcher
        contentWidth: panel.fittedContentWidth(Commons.Style.space(462))
        contentHeight: panel.fittedContentHeight(root.compactHeight)

        PanelKeyCatcher {
            id: keyCatcher

            anchors.fill: parent

            onCloseRequested: root.close()

            // Override only this popup's frame; the shell owns the surrounding surface.
            Binding {
                target: keyCatcher.parent && keyCatcher.parent.parent && ("radius" in keyCatcher.parent.parent) ? keyCatcher.parent.parent : null
                property: "radius"
                value: 0
                when: target !== null
            }

            Column {
                id: content
                onImplicitHeightChanged: Qt.callLater(root.updateCompactHeight)

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top

                anchors.margins: Commons.Style.space(2)

                spacing: Commons.Style.space(10)

                // ─────────────────────────
                // HEADER
                // ─────────────────────────

                Row {
                    width: parent.width
                    height: 32
                    Text {
                        width: parent.width
                        text: "⌨ OmaVibes"
                        color: Commons.Color.popups.text
                        font.family: root.uiFont
                        font.pixelSize: 22
                        font.bold: true
                    }

                }

                Text {
                    width: parent.width
                    visible: root.activeView === "sounds"

                    text: omaState.todayRemarkText()
                    textFormat: Text.PlainText

                    color: root.vizPrimary
                    font.family: root.uiFont
                    font.pixelSize: 13
                    font.bold: true

                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Item {
                    id: settingsView
                    width: parent.width
                    height: visible ? 420 : 0
                    visible: root.activeView === "settings"
                    Row {
                        id: settingsHeader
                        width: parent.width
                        height: 36
                        spacing: 10
                        Rectangle {
                            width: 32
                            height: 32
                            radius: 0
                            color: backHit.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
                            AccentIcon {
                                anchors.centerIn: parent
                                text: "\uf104"
                                color: Commons.Color.popups.text
                                font.family: root.uiFont
                                font.pixelSize: 20
                            }
                            MouseArea {
                                id: backHit
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.settingsPage === "menu")
                                        root.showView("sounds");
                                    else if (root.settingsPage === "guide" && root.guideTopic !== "")
                                        root.guideTopic = "";
                                    else
                                        root.settingsPage = "menu";
                                }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.settingsPage === "menu" ? "Settings" : root.settingsPage === "keyboard" ? "Keyboard input" : root.settingsPage === "random" ? "Random playback" : root.settingsPage === "tracking" ? "Tracking" : root.settingsPage === "appearance" ? "Appearance" : root.settingsPage === "variation" ? "Sound Variation" : root.settingsPage === "release" ? "Key Release Sound" : "Guide"
                            color: Commons.Color.popups.text
                            font.family: root.uiFont
                            font.pixelSize: 16
                            font.bold: true
                        }
                    }
                    Flickable {
                        id: settingsScroll
                        anchors.top: settingsHeader.bottom
                        anchors.topMargin: 10
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        clip: true
                        contentWidth: width
                        contentHeight: settingsContent.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: BrightScrollBar {}
                        Column {
                            id: settingsContent
                            x: 4
                            width: settingsScroll.width - 18
                            spacing: Commons.Style.space(10)
                            Column {
                                width: parent.width
                                spacing: Commons.Style.space(8)
                                visible: root.settingsPage === "menu"
                                SettingsRow {
                                    title: "Appearance"
                                    detail: omaState.appearance === "gradient" ? "Colorful" : "Classic"
                                    onActivated: root.settingsPage = "appearance"
                                }
                                SettingsRow {
                                    title: "Keyboard input"
                                    detail: "Choose the keyboard to listen to"
                                    onActivated: root.settingsPage = "keyboard"
                                }
                                SettingsRow {
                                    title: "Random playback"
                                    detail: omaState.randomFromFavorites ? "Favorites only" : "All soundpacks"
                                    onActivated: root.settingsPage = "random"
                                }
                                SettingsRow {
                                    title: "Sound Variation"
                                    detail: ({
                                            classic: "Classic",
                                            roundRobin: "Round Robin",
                                            dynamic: "Dynamic",
                                            natural: "Natural"
                                        })[omaState.soundVariation]
                                    onActivated: root.settingsPage = "variation"
                                }
                                SettingsRow {
                                    title: "Key Release Sound"
                                    detail: omaState.keyReleaseSound ? "On · simulated release sounds" : "Off"
                                    onActivated: root.settingsPage = "release"
                                }
                                SettingsRow {
                                    title: "Tracking"
                                    detail: "Choose when typing statistics are collected"
                                    onActivated: root.settingsPage = "tracking"
                                }
                                SettingsRow {
                                    title: "Guide"
                                    detail: "Setup, sound troubleshooting, and everyday use"
                                    onActivated: {
                                        root.guideTopic = "";
                                        root.settingsPage = "guide";
                                    }
                                }
                            }
                            Column {
                                width: parent.width
                                visible: root.settingsPage !== "menu"
                                spacing: Commons.Style.space(10)
                                Column {
                                    width: parent.width
                                    spacing: Commons.Style.space(10)
                                    visible: root.settingsPage === "keyboard"
                                    Text {
                                        width: parent.width
                                        text: "Keyboard input"
                                        color: Commons.Color.popups.text
                                        font.family: root.uiFont
                                        font.pixelSize: 17
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                        text: "Choose the keyboard OmaVibes listens to. Your choice is saved and survives reconnects."
                                        color: Commons.Color.muted
                                        font.family: root.uiFont
                                        font.pixelSize: 13
                                        wrapMode: Text.WordWrap
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: Commons.Style.space(6)

                                        Repeater {
                                            model: omaState.keyboardDevices

                                            delegate: Rectangle {
                                                scale: Commons.Style.duration(140) > 0 && keyboardMouse.containsMouse ? 1.012 : 1
                                                Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                                                width: parent.width
                                                height: 58
                                                radius: 0
                                                property bool selected: modelData.path === omaState.inputDevicePath
                                                color: selected ? Commons.Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent) : keyboardMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
                                                border.width: 1
                                                border.color: selected ? Commons.Color.accent : Commons.Color.popups.border

                                                Column {
                                                    anchors.left: parent.left
                                                    anchors.right: selectedMark.left
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    anchors.leftMargin: 12
                                                    anchors.rightMargin: 8
                                                    spacing: 2

                                                    Text {
                                                        width: parent.width
                                                        text: modelData.name
                                                        textFormat: Text.PlainText
                                                        color: Commons.Color.popups.text
                                                        font.family: root.uiFont
                                                        font.pixelSize: 14
                                                        font.bold: true
                                                        elide: Text.ElideRight
                                                    }
                                                    Text {
                                                        width: parent.width
                                                        text: modelData.path
                                                        textFormat: Text.PlainText
                                                        color: Commons.Color.muted
                                                        font.family: root.uiFont
                                                        font.pixelSize: 10
                                                        elide: Text.ElideMiddle
                                                    }
                                                }

                                                Text {
                                                    id: selectedMark
                                                    anchors.right: parent.right
                                                    anchors.rightMargin: 12
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    visible: parent.selected
                                                    text: "✓"
                                                    color: Commons.Color.accent
                                                    font.family: root.uiFont
                                                    font.pixelSize: 18
                                                    font.bold: true
                                                }

                                                MouseArea {
                                                    id: keyboardMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    onClicked: omaState.selectInputDevice(modelData.path)
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        width: parent.width
                                        visible: omaState.keyboardDevices.length === 0
                                        implicitHeight: noKbCol.implicitHeight + 24
                                        radius: 0
                                        color: Commons.Color.popups.background
                                        border.width: 1
                                        border.color: Commons.Color.urgent

                                        Column {
                                            id: noKbCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 12
                                            spacing: 10

                                            Text {
                                                width: parent.width
                                                text: "No keyboard devices found"
                                                textFormat: Text.PlainText
                                                color: Commons.Color.urgent
                                                font.family: root.uiFont
                                                font.pixelSize: 13
                                                font.bold: true
                                                wrapMode: Text.WordWrap
                                            }

                                            Text {
                                                width: parent.width
                                                text: "1. Make sure your keyboard is connected.\n2. On a fresh setup, grant permission to read /dev/input by running this command in your terminal:"
                                                textFormat: Text.PlainText
                                                color: Commons.Color.muted
                                                font.family: root.uiFont
                                                font.pixelSize: 12
                                                lineHeight: 1.25
                                                wrapMode: Text.WordWrap
                                            }

                                            Rectangle {
                                                id: cmdBox
                                                width: parent.width
                                                height: 36
                                                radius: 0
                                                color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.05)
                                                border.width: 1
                                                border.color: Commons.Color.popups.border
                                                property bool copied: false

                                                Timer {
                                                    id: cmdCopiedTimer
                                                    interval: 1600
                                                    onTriggered: cmdBox.copied = false
                                                }

                                                TextEdit {
                                                    id: inputGroupCmd
                                                    anchors.left: parent.left
                                                    anchors.right: copyCmdBtn.left
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 8
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    clip: true
                                                    text: "sudo usermod -aG input $USER"
                                                    textFormat: TextEdit.PlainText
                                                    readOnly: true
                                                    selectByMouse: true
                                                    color: Commons.Color.accent
                                                    selectionColor: Commons.Color.accent
                                                    selectedTextColor: Commons.Color.popups.background
                                                    font.family: root.uiFont
                                                    font.pixelSize: 12
                                                }

                                                Rectangle {
                                                    id: copyCmdBtn
                                                    anchors.right: parent.right
                                                    anchors.rightMargin: 4
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: copyCmdLabel.implicitWidth + 16
                                                    height: 26
                                                    radius: 0
                                                    color: copyCmdMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
                                                    border.width: 1
                                                    border.color: cmdBox.copied ? Commons.Color.accent : Commons.Color.popups.border

                                                    Text {
                                                        id: copyCmdLabel
                                                        anchors.centerIn: parent
                                                        text: cmdBox.copied ? "Copied" : "Copy"
                                                        textFormat: Text.PlainText
                                                        color: cmdBox.copied ? Commons.Color.accent : Commons.Color.popups.text
                                                        font.family: root.uiFont
                                                        font.pixelSize: 11
                                                        font.bold: true
                                                    }

                                                    MouseArea {
                                                        id: copyCmdMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            inputGroupCmd.selectAll();
                                                            inputGroupCmd.copy();
                                                            inputGroupCmd.deselect();
                                                            cmdBox.copied = true;
                                                            cmdCopiedTimer.restart();
                                                        }
                                                    }
                                                }
                                            }

                                            Text {
                                                width: parent.width
                                                text: "3. Restart your computer (or log out and back in). Restarting only the shell will not apply this permission.\n4. Reopen Settings → Keyboard input and pick your keyboard. Check Settings → Guide if you still need help."
                                                textFormat: Text.PlainText
                                                color: Commons.Color.muted
                                                font.family: root.uiFont
                                                font.pixelSize: 12
                                                lineHeight: 1.25
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }

                                    SettingsRow {
                                        visible: omaState.keyboardDevices.length === 0
                                        title: "Open setup guide"
                                        detail: "Step-by-step permissions and troubleshooting"
                                        onActivated: {
                                            root.guideTopic = "troubleshooting";
                                            root.settingsPage = "guide";
                                        }
                                    }

                                    SettingsRow {
                                        title: "Refresh keyboards"
                                        detail: "Rescan connected keyboard input devices"
                                        onActivated: omaState.loadKeyboardDevices()
                                    }
                                }
                                Column {
                                    width: parent.width
                                    spacing: Commons.Style.space(8)
                                    visible: root.settingsPage === "random"
                                    SettingsRow {
                                        title: "All soundpacks"
                                        detail: "Pick from the entire collection"
                                        choice: true
                                        chosen: !omaState.randomFromFavorites
                                        onActivated: {
                                            omaState.randomFromFavorites = false;
                                            omaState.save();
                                        }
                                    }
                                    SettingsRow {
                                        title: "Favorites only"
                                        detail: "Pick from the packs you have hearted"
                                        choice: true
                                        chosen: omaState.randomFromFavorites
                                        onActivated: {
                                            omaState.randomFromFavorites = true;
                                            omaState.save();
                                        }
                                    }
                                    Text {
                                        width: parent.width
                                        visible: omaState.randomFromFavorites && omaState.favoritePacks.length === 0
                                        text: "Heart a soundpack to use Random Favorites."
                                        color: Commons.Color.muted
                                        font.family: root.uiFont
                                        font.pixelSize: 13
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                Column {
                                    width: parent.width
                                    spacing: Commons.Style.space(8)
                                    visible: root.settingsPage === "appearance"
                                    SettingsRow {
                                        title: "Colorful (Default)"
                                        detail: "Solid theme accents with subtle chart and progress gradients"
                                        choice: true
                                        chosen: omaState.appearance === "gradient"
                                        onActivated: omaState.setAppearance("gradient")
                                    }
                                    SettingsRow {
                                        title: "Classic"
                                        detail: "A calm interface with one theme accent"
                                        choice: true
                                        chosen: omaState.appearance === "classic"
                                        onActivated: omaState.setAppearance("classic")
                                    }
                                }
                                Column {
                                    width: parent.width
                                    spacing: Commons.Style.space(8)
                                    visible: root.settingsPage === "variation"
                                    SettingsRow {
                                        title: "Classic (Default)"
                                        detail: "Original samples, pitch, and volume"
                                        choice: true
                                        chosen: omaState.soundVariation === "classic"
                                        onActivated: omaState.setSoundVariation("classic")
                                    }
                                    SettingsRow {
                                        title: "Round Robin"
                                        detail: "Cycle through compatible ordinary-key samples"
                                        choice: true
                                        chosen: omaState.soundVariation === "roundRobin"
                                        onActivated: omaState.setSoundVariation("roundRobin")
                                    }
                                    SettingsRow {
                                        title: "Dynamic"
                                        detail: "Mapped samples with pitch and volume variation"
                                        choice: true
                                        chosen: omaState.soundVariation === "dynamic"
                                        onActivated: omaState.setSoundVariation("dynamic")
                                    }
                                    SettingsRow {
                                        title: "Natural"
                                        detail: "Shuffled samples with pitch and volume variation"
                                        choice: true
                                        chosen: omaState.soundVariation === "natural"
                                        onActivated: omaState.setSoundVariation("natural")
                                    }
                                    Text {
                                        width: parent.width
                                        text: "Applies live. Pitch varies by ±7% and volume by ±8%. Special keys keep their original sounds. Packs with one compatible sample keep using it."
                                        textFormat: Text.PlainText
                                        color: Commons.Color.muted
                                        font.family: root.uiFont
                                        font.pixelSize: 13
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                Column {
                                    width: parent.width
                                    spacing: Commons.Style.space(8)
                                    visible: root.settingsPage === "release"
                                    SettingsRow {
                                        title: "Off (Default)"
                                        detail: "Play sounds only when keys are pressed"
                                        choice: true
                                        chosen: !omaState.keyReleaseSound
                                        onActivated: omaState.setKeyReleaseSound(false)
                                    }
                                    SettingsRow {
                                        title: "On"
                                        detail: "Add a short sound when any key is released"
                                        choice: true
                                        chosen: omaState.keyReleaseSound
                                        onActivated: omaState.setKeyReleaseSound(true)
                                    }
                                    Text {
                                        width: parent.width
                                        text: "Only confidently detected two-click recordings are split; uncertain recordings keep the complete press. Releases use 70% volume, with a smooth tail. Long notes use a short simulated release. Includes Space, Enter, Backspace, and modifiers. Works with all variation modes and applies live."
                                        textFormat: Text.PlainText
                                        color: Commons.Color.muted
                                        font.family: root.uiFont
                                        font.pixelSize: 13
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                Column {
                                    width: parent.width
                                    spacing: Commons.Style.space(8)
                                    visible: root.settingsPage === "tracking"
                                    SettingsRow {
                                        title: "While sounds are on"
                                        detail: "Track only when a soundpack is playing"
                                        choice: true
                                        chosen: omaState.trackingMode === "onlyWhenSound"
                                        onActivated: omaState.setTrackingMode("onlyWhenSound")
                                    }
                                    SettingsRow {
                                        title: "Whenever OmaVibes is enabled"
                                        detail: "Track even when sound playback is off"
                                        choice: true
                                        chosen: omaState.trackingMode === "always"
                                        onActivated: omaState.setTrackingMode("always")
                                    }
                                    Text {
                                        width: parent.width
                                        text: "Analytics stay on this device. Typed content is never stored."
                                        color: Commons.Color.muted
                                        font.family: root.uiFont
                                        font.pixelSize: 13
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                Column {
                                    width: parent.width
                                    spacing: Commons.Style.space(8)
                                    visible: root.settingsPage === "guide" && root.guideTopic === ""
                                    Repeater {
                                        model: Guide.topics
                                        delegate: SettingsRow {
                                            required property var modelData
                                            title: modelData.title
                                            detail: modelData.summary
                                            onActivated: root.guideTopic = modelData.id
                                        }
                                    }
                                }
                                Column {
                                    width: parent.width
                                    visible: root.settingsPage === "guide" && root.guideTopic !== ""
                                    spacing: 18
                                    Text {
                                        width: parent.width
                                        text: Guide.topic(root.guideTopic).title
                                        textFormat: Text.PlainText
                                        color: Commons.Color.popups.text
                                        font.family: root.uiFont
                                        font.pixelSize: 20
                                        font.bold: true
                                        wrapMode: Text.WordWrap
                                    }
                                    Repeater {
                                        model: Guide.topic(root.guideTopic).sections
                                        delegate: Column {
                                            required property var modelData
                                            width: parent.width
                                            spacing: 7
                                            Text {
                                                width: parent.width
                                                text: modelData.heading
                                                textFormat: Text.PlainText
                                                color: Commons.Color.popups.text
                                                font.family: root.uiFont
                                                font.pixelSize: 14
                                                font.bold: true
                                                wrapMode: Text.WordWrap
                                            }
                                            Text {
                                                width: parent.width
                                                text: modelData.body
                                                textFormat: Text.PlainText
                                                color: Commons.Color.muted
                                                font.family: root.uiFont
                                                font.pixelSize: 13
                                                lineHeight: 1.25
                                                wrapMode: Text.WordWrap
                                            }
                                            Rectangle {
                                                id: guideCmdBox
                                                width: parent.width
                                                height: 36
                                                visible: !!modelData.command
                                                radius: 0
                                                color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.05)
                                                border.width: 1
                                                border.color: Commons.Color.popups.border
                                                property bool copied: false

                                                Timer {
                                                    id: guideCopiedTimer
                                                    interval: 1600
                                                    onTriggered: guideCmdBox.copied = false
                                                }

                                                TextEdit {
                                                    id: guideCmdEdit
                                                    anchors.left: parent.left
                                                    anchors.right: guideCopyBtn.left
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 8
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    clip: true
                                                    text: modelData.command || ""
                                                    textFormat: TextEdit.PlainText
                                                    readOnly: true
                                                    selectByMouse: true
                                                    color: Commons.Color.accent
                                                    selectionColor: Commons.Color.accent
                                                    selectedTextColor: Commons.Color.popups.background
                                                    font.family: root.uiFont
                                                    font.pixelSize: 12
                                                }

                                                Rectangle {
                                                    id: guideCopyBtn
                                                    anchors.right: parent.right
                                                    anchors.rightMargin: 4
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: guideCopyLabel.implicitWidth + 16
                                                    height: 26
                                                    radius: 0
                                                    color: guideCopyMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
                                                    border.width: 1
                                                    border.color: guideCmdBox.copied ? Commons.Color.accent : Commons.Color.popups.border

                                                    Text {
                                                        id: guideCopyLabel
                                                        anchors.centerIn: parent
                                                        text: guideCmdBox.copied ? "Copied" : "Copy"
                                                        textFormat: Text.PlainText
                                                        color: guideCmdBox.copied ? Commons.Color.accent : Commons.Color.popups.text
                                                        font.family: root.uiFont
                                                        font.pixelSize: 11
                                                        font.bold: true
                                                    }

                                                    MouseArea {
                                                        id: guideCopyMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            guideCmdEdit.selectAll();
                                                            guideCmdEdit.copy();
                                                            guideCmdEdit.deselect();
                                                            guideCmdBox.copied = true;
                                                            guideCopiedTimer.restart();
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    visible: root.activeView === "sounds" && (omaState.playbackError !== "" || omaState.playbackWarning !== "")
                    text: omaState.playbackError || omaState.playbackWarning
                    textFormat: Text.PlainText
                    color: omaState.playbackError ? Commons.Color.urgent : Commons.Color.muted
                    font.family: root.uiFont
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }

                // ─────────────────────────
                // SEARCH
                // ─────────────────────────

                TextField {
                    id: searchField
                    HoverHandler { id: searchHover }
                    scale: Commons.Style.duration(140) > 0 && searchHover.hovered ? 1.006 : 1
                    Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }

                    width: parent.width
                    height: 39
                    visible: root.activeView === "sounds"

                    background: Rectangle {
                        color: Commons.Color.popups.background
                        radius: 0
                        border.width: 1
                        border.color: searchField.activeFocus ? Commons.Color.accent : Commons.Color.popups.border
                    }
                    color: Commons.Color.popups.text
                    placeholderTextColor: Commons.Color.muted
                    placeholderText: "Find a soundpack…"
                    text: root.searchText

                    font.family: root.uiFont
                    font.pixelSize: 14

                    onTextChanged: {
                        if (root.searchText !== text)
                            root.searchText = text;

                        root.resetHighlight();
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Down) {
                            root.moveHighlight(1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.moveHighlight(-1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.playHighlighted();
                            event.accepted = true;
                        }
                    }
                }

                // ─────────────────────────
                // SOUND LIST + ACTIONS
                // ─────────────────────────

                Row {
                    id: mainArea

                    width: parent.width
                    height: 260
                    visible: root.activeView === "sounds"

                    spacing: Commons.Style.space(10)

                    // SOUND LIST
                    Rectangle {
                        width: parent.width * 0.68
                        height: parent.height

                        color: Commons.Color.popups.background
                        radius: 0

                        border.width: 1
                        border.color: Commons.Color.popups.border

                        ListView {
                            id: packList

                            anchors.fill: parent
                            anchors.margins: 5
                            clip: true
                            spacing: 2

                            model: root.filteredPacks
                            ScrollBar.vertical: BrightScrollBar {}

                            delegate: Rectangle {
                                scale: Commons.Style.duration(140) > 0 && packHover.hovered ? 1.012 : 1
                                Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                                x: 3
                                width: packList.width - 21
                                height: 40

                                radius: 0

                                property bool selected: omaState.currentPack === modelData.name

                                property bool keyboardSelected: index === root.highlightedIndex

                                // subtle alternating row shading so eyes
                                // track rows while scanning a long list
                                readonly property color zebraColor: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.035)

                                color: keyboardSelected ? Commons.Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent) : selected ? Commons.Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent) : mouseArea.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : (index % 2 === 0 ? zebraColor : "transparent")

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12

                                    anchors.right: favoriteHeart.left
                                    anchors.rightMargin: 8

                                    anchors.verticalCenter: parent.verticalCenter

                                    text: root.formatPackName(modelData.name)
                                    textFormat: Text.PlainText

                                    color: Commons.Color.popups.text

                                    font.family: root.uiFont
                                    font.pixelSize: 14

                                    elide: Text.ElideRight
                                }

                                HoverHandler {
                                    id: packHover
                                }

                                AccentIcon {
                                    id: favoriteHeart
                                    scale: Commons.Style.duration(140) > 0 && heartMouse.containsMouse ? 1.08 : 1
                                    Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                                    z: 1
                                    anchors.right: check.left
                                    anchors.rightMargin: -2
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: omaState.favoritePacks.indexOf(modelData.name) >= 0 ? "\uf004" : "\uf08a"
                                    color: omaState.favoritePacks.indexOf(modelData.name) >= 0 ? root.actionColor(5,Commons.Color.accent) : Commons.Color.muted
                                    font.family: root.uiFont
                                    font.pixelSize: 18
                                    opacity: heartMouse.containsMouse ? 1 : packHover.hovered && packHover.point.position.x >= x - 60 ? 0.85 : omaState.favoritePacks.indexOf(modelData.name) >= 0 ? 0.32 : 0.08
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Commons.Style.duration(180)
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                    MouseArea {
                                        id: heartMouse
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: omaState.toggleFavorite(modelData.name)
                                    }
                                }

                                Text {
                                    id: check

                                    anchors.right: parent.right
                                    anchors.rightMargin: 12

                                    anchors.verticalCenter: parent.verticalCenter

                                    text: "✓"

                                    visible: parent.selected

                                    color: Commons.Color.accent

                                    font.family: root.uiFont
                                    font.pixelSize: 15
                                    font.bold: true
                                }

                                MouseArea {
                                    id: mouseArea

                                    anchors.fill: parent

                                    hoverEnabled: true

                                    onClicked: {
                                        root.activatePack(modelData.name);
                                    }
                                }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 24
                            visible: root.filteredPacks.length === 0
                            text: root.favoritesOnly && omaState.favoritePacks.length === 0 ? "Heart a soundpack to see it here." : "No soundpacks match this search."
                            color: Commons.Color.muted
                            font.family: root.uiFont
                            font.pixelSize: 13
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                        }
                    }

                    // ACTION BUTTONS
                    Column {
                        width: parent.width * 0.32 - parent.spacing
                        height: parent.height
                        spacing: Commons.Style.space(10)

                        Rectangle {
                            scale: Commons.Style.duration(140) > 0 && profileMouse.containsMouse ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                            width: parent.width
                            height: (parent.height - 3 * parent.spacing) / 4
                            radius: 0
                            color: profileMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
                            border.width: 1
                            border.color: Commons.Color.popups.border
                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                AccentIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "\uf2bd"
                                    color: root.actionColor(6,Commons.Color.accent)
                                    font.family: root.uiFont
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Profile"
                                    color: Commons.Color.popups.text
                                    font.family: root.uiFont
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                            }
                            MouseArea {
                                id: profileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.showView("profile")
                            }
                        }

                        Rectangle {
                            scale: Commons.Style.duration(140) > 0 && statsMouse.containsMouse ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                            width: parent.width
                            height: (parent.height - 3 * parent.spacing) / 4
                            radius: 0
                            color: statsMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
                            border.width: 1
                            border.color: Commons.Color.popups.border
                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                AccentIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "\uf201"
                                    color: root.actionColor(1,Commons.Color.accent)
                                    font.family: root.uiFont
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Activity"
                                    color: Commons.Color.popups.text
                                    font.family: root.uiFont
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                            }
                            MouseArea {
                                id: statsMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.showView("stats")
                            }
                        }

                        Rectangle {
                            scale: Commons.Style.duration(140) > 0 && randomMouse.containsMouse ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                            width: parent.width
                            height: (parent.height - 3 * parent.spacing) / 4
                            radius: 0
                            color: randomMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
                            border.width: 1
                            border.color: Commons.Color.popups.border
                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                AccentIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "\uedec"
                                    color: root.actionColor(2,Commons.Color.accent)
                                    font.family: root.uiFont
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Random"
                                    color: Commons.Color.popups.text
                                    font.family: root.uiFont
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                            }
                            MouseArea {
                                id: randomMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    omaState.randomPack();
                                    root.highlightedIndex = -1;
                                    root.syncPlaybackFocus();
                                }
                            }
                        }

                        Rectangle {
                            scale: Commons.Style.duration(140) > 0 && stopMouse.containsMouse ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                            width: parent.width
                            height: (parent.height - 3 * parent.spacing) / 4
                            radius: 0
                            color: stopMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.popups.background
                            border.width: 1
                            border.color: Commons.Color.popups.border
                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                AccentIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "\udb81\udd81"
                                    color: root.gradientAppearance ? Commons.Color.muted : Commons.Color.accent
                                    font.family: root.uiFont
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Turn Off"
                                    color: Commons.Color.popups.text
                                    font.family: root.uiFont
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                            }
                            MouseArea {
                                id: stopMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.stopPlayback()
                            }
                        }
                    }

                    // Close mainArea Row before volume controls.
                }

                VolumeBlocks {
                    width: parent.width
                    visible: root.activeView === "sounds"
                    level: omaState.currentPack ? omaState.volumeFor(omaState.currentPack) : 0
                    available: omaState.isPlaying && omaState.currentPack !== ""
                    colorful: root.gradientAppearance
                    paletteText: root.volumePaletteText
                    uiFont: root.uiFont
                    onLevelRequested: function(value) { omaState.setVolume(value) }
                }

                Row {
                    width: parent.width
                    height: 44
                    visible: root.activeView === "sounds"
                    spacing: Commons.Style.space(10)

                    Text {
                        width: parent.width - keyboardSettings.width - favoriteFilter.width - 2 * parent.spacing
                        anchors.verticalCenter: parent.verticalCenter

                        text: omaState.isPlaying && omaState.currentPack ? "Now playing: " + root.formatPackName(omaState.currentPack) : omaState.requestedPack ? "Loading: " + root.formatPackName(omaState.requestedPack) : "Now playing: None"
                        textFormat: Text.PlainText

                        color: Commons.Color.muted
                        font.family: root.uiFont
                        font.pixelSize: 15
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        id: favoriteFilter
                        scale: Commons.Style.duration(140) > 0 && favoriteFilterMouse.containsMouse ? 1.06 : 1
                        Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                        width: 34
                        height: 34
                        y: Math.round((parent.height - height) / 2)
                        radius: 0
                        color: root.favoritesOnly ? Commons.Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent) : favoriteFilterMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
                        border.width: 2
                        border.color: Commons.Color.accent
                        AccentIcon {
                            anchors.centerIn: parent
                            text: root.favoritesOnly ? "\uf004" : "\uf08a"
                            color: root.actionColor(5,Commons.Color.accent)
                            font.family: root.uiFont
                            font.pixelSize: 20
                        }
                        MouseArea {
                            id: favoriteFilterMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.favoritesOnly = !root.favoritesOnly;
                                root.resetHighlight();
                            }
                        }
                    }

                    Rectangle {
                        id: keyboardSettings
                        scale: Commons.Style.duration(140) > 0 && settingsMouse.containsMouse ? 1.06 : 1
                        Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }
                        width: 34
                        height: 34
                        y: Math.round((parent.height - height) / 2)
                        radius: 0
                        color: settingsMouse.containsMouse ? Commons.Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
                        border.width: 2
                        border.color: Commons.Color.accent

                        AccentIcon {
                            anchors.centerIn: parent
                            text: "\uf013"
                            color: root.gradientAppearance ? Commons.Color.muted : Commons.Color.accent
                            font.family: root.uiFont
                            font.pixelSize: 17
                        }

                        MouseArea {
                            id: settingsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                omaState.loadKeyboardDevices();
                                root.settingsPage = "menu";
                                root.showView("settings");
                            }
                        }
                    }
                }

                // ─────────────────────────
                // PROFILE / STATS
                // ─────────────────────────

                Loader {
                    width: parent.width
                    height: visible ? Math.max(180, panel.fittedContentHeight(root.compactHeight) - Commons.Style.space(60)) : 0
                    visible: root.activeView === "profile" || root.activeView === "stats"
                    active: visible
                    sourceComponent: root.activeView === "profile" ? profilePage : activityPage
                    Component {
                        id: profilePage
                        AnalyticsView {
                            omaState: root.omaState
                            uiFont: root.uiFont
                            view: "profile"
                            themeColors: root.appearanceColors
                            colorful: root.gradientAppearance
                            onBackRequested: root.showView("sounds")
                            onStopRequested: root.stopPlayback()
                        }
                    }
                    Component {
                        id: activityPage
                        AnalyticsView {
                            omaState: root.omaState
                            uiFont: root.uiFont
                            view: "stats"
                            themeColors: root.appearanceColors
                            colorful: root.gradientAppearance
                            onBackRequested: root.showView("sounds")
                            onStopRequested: root.stopPlayback()
                        }
                    }
                }
            }
        }
    }
}
