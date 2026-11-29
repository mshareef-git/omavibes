import QtQuick
import QtQuick.Controls
import qs.Commons as Theme
import "AnalyticsData.js" as Data
import "VolumePalette.js" as Palette

Item {
    id: dashboard
    required property var omaState
    property string uiFont: Theme.Style.font.family
    property string view: "stats"
    signal backRequested
    signal stopRequested

    property string section: "overview"
    property string period: "week"
    property string today: Data.dateKey(new Date())
    property string anchor: today
    property int calendarYear: new Date().getFullYear()
    property string selectedDay: ""
    property string metric: "words"
    property bool allMilestones: false
    property real entrance: 1
    property real chartReveal: 1
    property bool colorful: true
    property var themeColors: Palette.accents("",[Theme.Color.accent,Theme.Color.urgent,Theme.Color.foreground,Theme.Color.muted])
    readonly property color accent: Theme.Color.accent
    readonly property var chartColors: themeColors.slice(0,3)
    readonly property color achievementColor: colorful ? themeColors[6 % themeColors.length] : accent
    function chartGradient(ctx,x1,y1,x2,y2) {
        if (!colorful) return accent
        var gradient=ctx.createLinearGradient(x1,y1,x2,y2)
        for(var i=0;i<chartColors.length;i++)gradient.addColorStop(i/(chartColors.length-1),chartColors[i])
        return gradient
    }
    readonly property bool profile: view === "profile"
    readonly property var summary: Data.period(period, anchor, today, omaState.dailyWords, omaState.dailyTypingSeconds, omaState.dailyTrackedSeconds)
    readonly property var calendar: Data.yearCalendar(calendarYear, today, omaState.dailyWords, omaState.dailyTypingSeconds)
    readonly property var letterData: Data.letters(omaState.keyCounts)
    readonly property var milestones: Data.milestones(omaState.lifetimeWords(), omaState.lifetimeKeyPresses(), omaState.lifetimeBestDay().words, omaState.lifetimeLongestStreak())
    readonly property var nextMilestone: Data.nextMilestone(milestones)
    readonly property int streak: Data.currentStreak(omaState.dailyWords, today)
    readonly property bool canForward: Data.span(period, Data.shift(period, anchor, 1)).start <= Data.date(today)
    opacity: entrance
    transform: Translate {
        y: (1 - dashboard.entrance) * 6
    }

    function tint(color, amount) {
        // Palette entries are hex strings; normalize to QColor before reading
        // channels, just as we do for shell-provided color properties.
        var resolved = Qt.darker(color, 1);
        return Qt.rgba(resolved.r, resolved.g, resolved.b, amount);
    }
    function heatColor(level) {
        if (!level) return tint(Theme.Color.foreground,0.075)
        if (!colorful) return tint(accent,0.18+0.82*level/4)
        return tint(themeColors[(level-1)%themeColors.length],0.45+0.55*level/4)
    }
    function sliceColor(index) {
        if (colorful) return themeColors[index % themeColors.length];
        if (index === 5)
            return Theme.Color.muted;
        return Qt.hsla((Math.max(0, accent.hslHue) + index * 0.105) % 1, Math.max(0.3, accent.hslSaturation), 0.55, 1);
    }
    function animateChart() {
        chartMotion.restart();
    }
    function movePeriod(amount) {
        anchor = Data.shift(period, anchor, amount);
        animateChart();
    }
    function changePeriod(value) {
        period = value;
        animateChart();
    }
    function readableDate(key) {
        return Data.date(key).toLocaleDateString(Qt.locale(), "ddd, MMM d, yyyy");
    }
    function pointValue(point) {
        return metric === "words" ? point.words : point.seconds / 60;
    }
    function chooseDay(key) {
        selectedDay = key;
        anchor = key;
        period = "month";
        section = "overview";
        animateChart();
    }
    onVisibleChanged: if (visible) {
        today = Data.dateKey(new Date());
        if (pageMotion)
            pageMotion.restart();
    }
    onViewChanged: {
        if (pageScroll)
            pageScroll.contentY = 0;
        if (pageMotion)
            pageMotion.restart();
    }
    NumberAnimation {
        id: pageMotion
        target: dashboard
        property: "entrance"
        from: 0
        to: 1
        duration: Theme.Style.duration(220)
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: chartMotion
        target: dashboard
        property: "chartReveal"
        from: 0
        to: 1
        duration: Theme.Style.duration(220)
        easing.type: Easing.OutCubic
    }
    Timer {
        interval: 60000
        running: dashboard.visible
        repeat: true
        onTriggered: dashboard.today = Data.dateKey(new Date())
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: Theme.Color.popups.text
        font.family: dashboard.uiFont
        font.pixelSize: 13
        wrapMode: Text.WordWrap
    }
    component Pill: Rectangle {
        id: pill
        scale: Theme.Style.duration(140) > 0 && pillMouse.containsMouse ? 1.035 : 1
        Behavior on scale { NumberAnimation { duration: Theme.Style.duration(140); easing.type: Easing.OutCubic } }
        property string label: ""
        property bool selected: false
        signal triggered
        implicitWidth: pillLabel.implicitWidth + 24
        implicitHeight: 34
        width: implicitWidth
        height: implicitHeight
        radius: 0
        color: selected ? dashboard.tint(dashboard.accent, 0.17) : pillMouse.containsMouse ? dashboard.tint(Theme.Color.foreground, 0.08) : "transparent"
        border.width: 1
        border.color: selected ? dashboard.tint(dashboard.accent, 0.6) : dashboard.tint(Theme.Color.foreground, 0.12)
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: label
        Label {
            id: pillLabel
            anchors.centerIn: parent
            text: pill.label
            font.pixelSize: 12
            font.bold: pill.selected
            color: pill.selected ? dashboard.accent : Theme.Color.popups.text
            wrapMode: Text.NoWrap
        }
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.triggered()
        }
        Keys.onReturnPressed: triggered()
        Keys.onSpacePressed: triggered()
        Behavior on color {
            ColorAnimation {
                duration: Theme.Style.duration(120)
            }
        }
    }
    component Card: Rectangle {
        id: card
        HoverHandler { id: cardHover; parent: card }
        scale: Theme.Style.duration(140) > 0 && cardHover.hovered ? 1.012 : 1
        Behavior on scale { NumberAnimation { duration: Theme.Style.duration(140); easing.type: Easing.OutCubic } }
        default property alias contents: cardBody.data
        width: parent.width
        implicitHeight: cardBody.implicitHeight + 32
        radius: 0
        color: dashboard.tint(Theme.Color.foreground, 0.025)
        border.width: 1
        border.color: dashboard.tint(Theme.Color.foreground, 0.11)
        Column {
            id: cardBody
            x: 16
            y: 16
            width: parent.width - 32
            spacing: 12
        }
    }
    component Meter: Rectangle {
        id: meter
        property real progress: 0
        width: parent.width
        height: 6
        radius: 0
        color: dashboard.tint(Theme.Color.foreground, 0.08)
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, meter.progress))
            height: parent.height
            radius: 0
            color: dashboard.accent
            gradient: ThemeGradient { colors: dashboard.chartColors; colorful: dashboard.colorful; accent: dashboard.accent }
            Behavior on width {
                NumberAnimation {
                    duration: Theme.Style.duration(220)
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
    component Metric: Rectangle {
        id: metricCard
        objectName: "metric-" + label
        HoverHandler { id: metricHover; parent: metricCard }
        scale: Theme.Style.duration(140) > 0 && metricHover.hovered ? 1.02 : 1
        Behavior on scale { NumberAnimation { duration: Theme.Style.duration(140); easing.type: Easing.OutCubic } }
        property string label: ""
        property string value: ""
        property string note: ""
        width: (parent.width - 12) / 2
        height: 100
        radius: 0
        color: dashboard.tint(Theme.Color.foreground, 0.025)
        border.width: 1
        border.color: dashboard.tint(Theme.Color.foreground, 0.1)
        Column {
            anchors.fill: parent
            anchors.margins: 13
            spacing: 5
            Label {
                width: parent.width
                text: metricCard.label
                color: Theme.Color.muted
                font.pixelSize: 12
                maximumLineCount: 1
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                text: metricCard.value
                font.pixelSize: 25
                font.bold: true
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                text: metricCard.note
                color: Theme.Color.muted
                font.pixelSize: 11
                maximumLineCount: 1
                elide: Text.ElideRight
            }
        }
    }
    component Hint: ToolTip {
        id: hint
        delay: 80
        contentItem: Label {
            text: hint.text
            font.pixelSize: 12
        }
        background: Rectangle {
            color: Theme.Color.popups.background
            radius: 0
            border.width: 1
            border.color: Theme.Color.popups.border
        }
    }

    Row {
        id: navigation
        width: parent.width
        height: 38
        spacing: 8
        Pill {
            id: backNav
            label: "‹ Sounds"
            onTriggered: dashboard.backRequested()
        }
        Item {
            width: Math.max(0, parent.width - backNav.width - pageLabel.width - 16)
            height: 1
        }
        Label {
            id: pageLabel
            text: dashboard.profile ? "Profile" : "Activity"
            color: Theme.Color.muted
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Flickable {
        id: pageScroll
        objectName: "activityScroll"
        anchors.top: navigation.bottom
        anchors.topMargin: 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: player.top
        anchors.bottomMargin: 12
        clip: true
        contentWidth: width
        contentHeight: pageColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
            implicitWidth: 10
            minimumSize: 0.12
            contentItem: Rectangle {
                implicitWidth: 10
                implicitHeight: 44
                radius: 0
                color: dashboard.tint(Theme.Color.foreground, 0.65)
            }
        }
        Column {
            id: pageColumn
            x: 4
            width: Math.max(1, pageScroll.width - 24)
            spacing: 16
            Column {
                width: parent.width
                spacing: 5
                Label {
                    text: dashboard.profile ? "Your typing story" : "Typing activity"
                    font.pixelSize: 24
                    font.bold: true
                    width: parent.width
                }
                Label {
                    width: parent.width
                    text: dashboard.profile ? "Milestones, progress, and the keys behind them." : "Your rhythm over time. Local data, no typed text stored."
                    color: Theme.Color.muted
                }
            }
            Card {
                id: keyboardCard
                objectName: "keyboardUsage"
                visible: !dashboard.profile
                property string selectedKey: ""
                property string hoveredKey: ""
                readonly property string inspectedKey: hoveredKey || selectedKey || (dashboard.letterData.total ? dashboard.letterData.entries[0].key : "")
                readonly property var inspected: dashboard.letterData.entries.find(function(entry){return entry.key===keyboardCard.inspectedKey}) || {key:"",count:0,share:0}
                readonly property real keySize: Math.max(12,(width-32-9*4)/10)
                Row {
                    width: parent.width
                    Label {
                        width: parent.width*.52
                        text: "Your keyboard"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Label {
                        width: parent.width*.48
                        text: dashboard.letterData.total ? "Most used · "+dashboard.letterData.entries[0].key : "No activity yet"
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: 11
                        color: dashboard.colorful ? dashboard.themeColors[1] : dashboard.accent
                    }
                }
                Column {
                    width: parent.width
                    spacing: 4
                    Repeater {
                        model: ["QWERTYUIOP","ASDFGHJKL","ZXCVBNM"]
                        Row {
                            required property string modelData
                            required property int index
                            property string letters: modelData
                            x: keyboardCard.keySize * [0,.5,1.5][index]
                            spacing: 4
                            Repeater {
                                model: parent.letters.split("")
                                Rectangle {
                                    id: keyTile
                                    required property string modelData
                                    objectName: "keyboard-key-"+modelData
                                    readonly property var entry: dashboard.letterData.entries.find(function(entry){return entry.key===keyTile.modelData}) || {count:0,share:0}
                                    readonly property real intensity: dashboard.letterData.entries[0].count ? Math.sqrt(entry.count/dashboard.letterData.entries[0].count) : 0
                                    readonly property color keyAccent: dashboard.colorful ? dashboard.themeColors[1] : dashboard.accent
                                    readonly property bool inspected: keyboardCard.inspectedKey===modelData
                                    width: keyboardCard.keySize
                                    height: Math.min(34,keyboardCard.keySize)
                                    radius: 0
                                    color: dashboard.tint(keyAccent,entry.count ? .06+.30*intensity : .025)
                                    border.width: 1
                                    border.color: inspected ? keyAccent : dashboard.tint(keyAccent,.12+.45*intensity)
                                    scale: Theme.Style.duration(100)>0 && keyMouse.containsMouse ? 1.05 : 1
                                    Behavior on scale { NumberAnimation { duration: Theme.Style.duration(100); easing.type: Easing.OutCubic } }
                                    Label {
                                        anchors.centerIn: parent
                                        text: keyTile.modelData
                                        font.pixelSize: 12
                                        font.bold: keyTile.inspected
                                        color: keyTile.entry.count ? Theme.Color.foreground : Theme.Color.muted
                                    }
                                    MouseArea {
                                        id: keyMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: keyboardCard.hoveredKey=keyTile.modelData
                                        onExited: if(keyboardCard.hoveredKey===keyTile.modelData)keyboardCard.hoveredKey=""
                                        onClicked: keyboardCard.selectedKey=keyboardCard.selectedKey===keyTile.modelData ? "" : keyTile.modelData
                                    }
                                    Hint {
                                        visible: keyMouse.containsMouse
                                        text: keyTile.modelData+" · "+keyTile.entry.count.toLocaleString()+" presses · "+(keyTile.entry.share*100).toFixed(1)+"% of letters"
                                    }
                                }
                            }
                        }
                    }
                }
                Label {
                    objectName: "keyboardKeyDetails"
                    width: parent.width
                    text: keyboardCard.inspected.key ? keyboardCard.inspected.key+" · "+keyboardCard.inspected.count.toLocaleString()+" presses · "+(keyboardCard.inspected.share*100).toFixed(1)+"% of letters" : "Type to build your keyboard map."
                    font.pixelSize: 12
                    color: Theme.Color.foreground
                }
                Label {
                    width: parent.width
                    text: "Lifetime A–Z usage · brighter keys are used more."
                    font.pixelSize: 11
                    color: Theme.Color.muted
                }
            }
            Row {
                visible: !dashboard.profile
                spacing: 8
                Pill {
                    label: "Overview"
                    selected: dashboard.section === "overview"
                    onTriggered: {
                        dashboard.section = "overview";
                        dashboard.animateChart();
                    }
                }
                Pill {
                    label: "Letter Lab"
                    selected: dashboard.section === "letters"
                    onTriggered: {
                        dashboard.section = "letters";
                        dashboard.animateChart();
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 16
                visible: !dashboard.profile && dashboard.section === "overview"
                Flow {
                    width: parent.width
                    spacing: 6
                    Row {
                        spacing: 6
                        Pill {
                            label: "Week"
                            selected: dashboard.period === "week"
                            onTriggered: dashboard.changePeriod("week")
                        }
                        Pill {
                            label: "Month"
                            selected: dashboard.period === "month"
                            onTriggered: dashboard.changePeriod("month")
                        }
                        Pill {
                            label: "Year"
                            selected: dashboard.period === "year"
                            onTriggered: dashboard.changePeriod("year")
                        }
                    }
                    Row {
                        spacing: 6
                        Pill {
                            label: "‹"
                            implicitWidth: 34
                            onTriggered: dashboard.movePeriod(-1)
                        }
                        Pill {
                            label: "Today"
                            onTriggered: {
                                dashboard.anchor = dashboard.today;
                                dashboard.animateChart();
                            }
                        }
                        Pill {
                            label: "›"
                            implicitWidth: 34
                            enabled: dashboard.canForward
                            opacity: enabled ? 1 : 0.3
                            onTriggered: dashboard.movePeriod(1)
                        }
                    }
                }
                Label {
                    text: dashboard.summary.title
                    font.pixelSize: 15
                    font.bold: true
                    color: dashboard.accent
                }
                Grid {
                    width: parent.width
                    columns: 2
                    spacing: 12
                    Metric {
                        label: "Estimated words"
                        value: dashboard.summary.words.toLocaleString()
                        note: "Physical key activity, not text"
                    }
                    Metric {
                        label: "Typing time"
                        value: dashboard.summary.seconds ? Data.duration(dashboard.summary.seconds) : "0m"
                        note: "Estimated from keypress gaps"
                    }
                    Metric {
                        label: "Active days"
                        value: dashboard.summary.active + " / " + dashboard.summary.days
                        note: "Future days excluded"
                    }
                    Metric {
                        label: "Change vs previous"
                        value: dashboard.summary.change === null ? "—" : (dashboard.summary.change > 0 ? "+" : "") + Math.round(dashboard.summary.change) + "%"
                        note: dashboard.summary.previousWords ? "Matching elapsed days" : "No previous words to compare"
                    }
                }
                Card {
                    Row {
                        width: parent.width
                        Label {
                            width: parent.width - 152
                            text: "The shape of your activity"
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Row {
                            spacing: 6
                            Pill {
                                label: "Words"
                                selected: dashboard.metric === "words"
                                onTriggered: {
                                    dashboard.metric = "words";
                                    dashboard.animateChart();
                                }
                            }
                            Pill {
                                label: "Time"
                                selected: dashboard.metric === "time"
                                onTriggered: {
                                    dashboard.metric = "time";
                                    dashboard.animateChart();
                                }
                            }
                        }
                    }
                    Item {
                        id: trend
                        objectName: "activityTrend"
                        width: parent.width
                        height: 198
                        property int hoverIndex: -1
                        readonly property var points: dashboard.summary.points
                        readonly property real ceiling: Math.max(1, Math.max.apply(null, points.map(function (p) {
                            return dashboard.pointValue(p);
                        })))
                        onPointsChanged: {
                            hoverIndex = -1;
                            lineCanvas.requestPaint();
                        }
                        onCeilingChanged: lineCanvas.requestPaint()
                        onHoverIndexChanged: lineCanvas.requestPaint()
                        Canvas {
                            id: lineCanvas
                            anchors.fill: parent
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.reset();
                                var l = 36, t = 16, w = width - l - 12, h = height - t - 28, points = trend.points;
                                var observed = points.filter(function (point) {
                                    return !point.future;
                                }).length;
                                ctx.font = "11px " + dashboard.uiFont;
                                for (var row = 0; row < 3; row++) {
                                    var gridY = t + h * row / 2;
                                    ctx.strokeStyle = dashboard.tint(Theme.Color.foreground, 0.09);
                                    ctx.lineWidth = 1;
                                    ctx.beginPath();
                                    ctx.moveTo(l, gridY);
                                    ctx.lineTo(l + w, gridY);
                                    ctx.stroke();
                                    ctx.fillStyle = Theme.Color.muted;
                                    ctx.fillText(Data.shortNumber(trend.ceiling * (1 - row / 2)), 0, gridY + 4);
                                }
                                if (!points.length || !observed)
                                    return;
                                function x(i) {
                                    return l + (points.length === 1 ? w / 2 : w * i / (points.length - 1));
                                }
                                function y(i) {
                                    return t + h - h * dashboard.pointValue(points[i]) / trend.ceiling * dashboard.chartReveal;
                                }
                                var gradient = ctx.createLinearGradient(0, t, 0, t + h);
                                gradient.addColorStop(0, dashboard.tint(dashboard.accent, 0.26));
                                gradient.addColorStop(1, dashboard.tint(dashboard.accent, 0.015));
                                ctx.beginPath();
                                ctx.moveTo(x(0), t + h);
                                for (var i = 0; i < observed; i++)
                                    ctx.lineTo(x(i), y(i));
                                ctx.lineTo(x(observed - 1), t + h);
                                ctx.closePath();
                                ctx.fillStyle = gradient;
                                ctx.fill();
                                ctx.beginPath();
                                for (i = 0; i < observed; i++) {
                                    if (i === 0)
                                        ctx.moveTo(x(i), y(i));
                                    else
                                        ctx.lineTo(x(i), y(i));
                                }
                                ctx.strokeStyle = dashboard.chartGradient(ctx,0,0,width,0);
                                ctx.lineWidth = 2.5;
                                ctx.lineJoin = "miter";
                                ctx.stroke();
                                var step = points.length > 14 ? Math.ceil(points.length / 7) : 1;
                                ctx.textAlign = "center";
                                for (i = 0; i < points.length; i++) {
                                    if (i % step === 0 || i === points.length - 1) {
                                        ctx.fillStyle = Theme.Color.muted;
                                        ctx.fillText(points[i].label, x(i), height - 4);
                                    }
                                    if (points.length <= 12 && !points[i].future) {
                                        ctx.beginPath();
                                        ctx.arc(x(i), y(i), 3, 0, Math.PI * 2);
                                        ctx.fillStyle = dashboard.chartGradient(ctx,0,0,width,0);
                                        ctx.fill();
                                    }
                                }
                                var hover = trend.hoverIndex;
                                if (hover >= 0) {
                                    ctx.strokeStyle = dashboard.tint(dashboard.accent, 0.4);
                                    ctx.lineWidth = 1;
                                    ctx.beginPath();
                                    ctx.moveTo(x(hover), t);
                                    ctx.lineTo(x(hover), t + h);
                                    ctx.stroke();
                                    ctx.beginPath();
                                    ctx.arc(x(hover), y(hover), 5, 0, Math.PI * 2);
                                    ctx.fillStyle = dashboard.chartGradient(ctx,0,0,width,0);
                                    ctx.fill();
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: function (mouse) {
                                trend.hoverIndex = mouse.x < 36 || mouse.x > width - 12 ? -1 : Math.max(0, Math.min(trend.points.length - 1, Math.round((mouse.x - 36) / (width - 48) * (trend.points.length - 1))));
                                if (trend.hoverIndex >= 0 && trend.points[trend.hoverIndex].future)
                                    trend.hoverIndex = -1;
                            }
                            onExited: trend.hoverIndex = -1
                            cursorShape: dashboard.period === "year" ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: if (dashboard.period === "year" && trend.hoverIndex >= 0 && !trend.points[trend.hoverIndex].future) {
                                dashboard.anchor = trend.points[trend.hoverIndex].key;
                                dashboard.changePeriod("month");
                            }
                        }
                        Rectangle {
                            visible: trend.hoverIndex >= 0
                            x: Math.max(40, Math.min(parent.width - 184, trend.hoverIndex / Math.max(1, trend.points.length - 1) * (parent.width - 48)))
                            y: 0
                            width: 180
                            height: 48
                            radius: 0
                            color: Theme.Color.popups.background
                            border.width: 1
                            border.color: dashboard.tint(dashboard.accent, 0.5)
                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 3
                                Label {
                                    text: trend.hoverIndex < 0 ? "" : dashboard.period === "year" ? Data.date(trend.points[trend.hoverIndex].key).toLocaleDateString(Qt.locale(), "MMMM yyyy") : dashboard.readableDate(trend.points[trend.hoverIndex].key)
                                    font.pixelSize: 11
                                    color: Theme.Color.muted
                                }
                                Label {
                                    text: trend.hoverIndex < 0 ? "" : dashboard.metric === "words" ? trend.points[trend.hoverIndex].words.toLocaleString() + " estimated words" : Data.duration(trend.points[trend.hoverIndex].seconds) + " typing"
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                            }
                        }
                    }
                    Label {
                        width: parent.width
                        text: dashboard.summary.words || dashboard.summary.seconds ? (dashboard.metric === "words" ? "Estimated words per " : "Typing minutes per ") + (dashboard.period === "year" ? "month. Click a point to explore it." : "day. Hover to inspect.") : "Nothing recorded in this period yet. Your first activity will appear here."
                        color: Theme.Color.muted
                        font.pixelSize: 12
                    }
                }
                Card {
                    Row {
                        width: parent.width
                        Label {
                            width: parent.width - 90
                            text: "In this period"
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Label {
                            width: 90
                            text: "LOCAL ONLY"
                            color: dashboard.accent
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                    Row {
                        width: parent.width
                        spacing: 16
                        Column {
                            width: (parent.width - 16) / 2
                            spacing: 5
                            Label {
                                text: "Daily average"
                                color: Theme.Color.muted
                                font.pixelSize: 12
                            }
                            Label {
                                text: Math.round(dashboard.summary.average).toLocaleString() + " words"
                                font.pixelSize: 18
                                font.bold: true
                            }
                        }
                        Column {
                            width: (parent.width - 16) / 2
                            spacing: 5
                            Label {
                                text: "Best day"
                                color: Theme.Color.muted
                                font.pixelSize: 12
                            }
                            Label {
                                text: dashboard.summary.best.toLocaleString() + " words"
                                font.pixelSize: 18
                                font.bold: true
                            }
                            Label {
                                text: dashboard.summary.bestDate ? Data.date(dashboard.summary.bestDate).toLocaleDateString(Qt.locale(), "MMM d") : "No active days yet"
                                color: Theme.Color.muted
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }

            Card {
                visible: !dashboard.profile && dashboard.section === "overview"
                Row {
                    width: parent.width
                    Label {
                        width: parent.width - 130
                        text: "A year of activity"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Row {
                        spacing: 6
                        Pill {
                            label: "‹"
                            implicitWidth: 30
                            onTriggered: dashboard.calendarYear--
                        }
                        Label {
                            text: String(dashboard.calendarYear)
                            font.bold: true
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Pill {
                            label: "›"
                            implicitWidth: 30
                            enabled: dashboard.calendarYear < Number(dashboard.today.slice(0, 4))
                            opacity: enabled ? 1 : 0.3
                            onTriggered: dashboard.calendarYear++
                        }
                    }
                }
                Label {
                    width: parent.width
                    text: dashboard.calendar.total.toLocaleString() + " estimated words · " + dashboard.calendar.active + " active days"
                    color: Theme.Color.muted
                }
                Flickable {
                    id: calendarScroll
                    objectName: "yearCalendar"
                    width: parent.width
                    height: 112
                    clip: true
                    contentWidth: Math.max(width, dashboard.calendar.columns.length * 10 + 30)
                    contentHeight: height
                    boundsBehavior: Flickable.StopAtBounds
                    readonly property real cellSize: (contentWidth - 30) / dashboard.calendar.columns.length - 2
                    ScrollBar.horizontal: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        contentItem: Rectangle {
                            implicitWidth: 44
                            implicitHeight: 8
                            radius: 0
                            color: dashboard.tint(Theme.Color.foreground,0.65)
                        }
                    }
                    Item {
                        width: calendarScroll.contentWidth
                        height: 112
                        Repeater {
                            model: dashboard.calendar.months
                            Label {
                                required property var modelData
                                x: 30 + modelData.column * (calendarScroll.cellSize + 2)
                                y: 0
                                text: modelData.label
                                font.pixelSize: 10
                                color: Theme.Color.muted
                            }
                        }
                        Repeater {
                            model: ["M", "", "W", "", "F", "", ""]
                            Label {
                                required property string modelData
                                required property int index
                                x: 0
                                y: 23 + index * (calendarScroll.cellSize + 2)
                                text: modelData
                                font.pixelSize: 10
                                color: Theme.Color.muted
                            }
                        }
                        Row {
                            x: 30
                            y: 22
                            spacing: 2
                            Repeater {
                                model: dashboard.calendar.columns
                                Column {
                                    required property var modelData
                                    spacing: 2
                                    Repeater {
                                        model: parent.modelData
                                        Rectangle {
                                            id: dayCell
                                            required property var modelData
                                            width: calendarScroll.cellSize
                                            height: width
                                            radius: 0
                                            property real fraction: dashboard.calendar.max ? Math.sqrt(modelData.words / dashboard.calendar.max) : 0
                                            color: !modelData.inside ? "transparent" : modelData.future ? dashboard.tint(Theme.Color.foreground, 0.025) : modelData.words > 0 ? dashboard.heatColor(Math.max(1,Math.ceil(fraction*4))) : dashboard.tint(Theme.Color.foreground, 0.075)
                                            border.width: modelData.inside && (modelData.key === dashboard.selectedDay || modelData.today) ? 1 : 0
                                            border.color: modelData.key === dashboard.selectedDay ? Theme.Color.foreground : dashboard.accent
                                            MouseArea {
                                                id: dayMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: dayCell.modelData.inside && !dayCell.modelData.future
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: dashboard.chooseDay(dayCell.modelData.key)
                                            }
                                            Hint {
                                                visible: dayMouse.containsMouse
                                                text: dashboard.readableDate(dayCell.modelData.key) + "\n" + dayCell.modelData.words.toLocaleString() + " estimated words · " + (dayCell.modelData.seconds ? Data.duration(dayCell.modelData.seconds) : "0m") + " typing"
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Row {
                    width: parent.width
                    spacing: 5
                    Label {
                        text: "Less"
                        color: Theme.Color.muted
                        font.pixelSize: 11
                    }
                    Repeater {
                        model: 5
                        Rectangle {
                            required property int index
                            width: 10
                            height: 10
                            radius: 0
                            anchors.verticalCenter: parent.verticalCenter
                            color: dashboard.heatColor(index)
                        }
                    }
                    Label {
                        text: "More"
                        color: Theme.Color.muted
                        font.pixelSize: 11
                    }
                }
                Label {
                    width: parent.width
                    text: dashboard.selectedDay ? dashboard.readableDate(dashboard.selectedDay) + " · showing its month above" : "Each square is a day. Click to explore its month. Color levels are relative to this year."
                    color: Theme.Color.muted
                    font.pixelSize: 12
                }
            }

            Column {
                width: parent.width
                spacing: 16
                visible: !dashboard.profile && dashboard.section === "letters"
                Label {
                    width: parent.width
                    text: "Letter Lab"
                    font.pixelSize: 19
                    font.bold: true
                }
                Label {
                    width: parent.width
                    text: "Lifetime physical letter-key counts. These are not affected by the overview's date filter."
                    color: Theme.Color.muted
                }
                Card {
                    Label {
                        text: "Your letter mix"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Item {
                        id: letterMix
                        objectName: "letterDonut"
                        width: parent.width
                        height: 220
                        property int hovered: -1
                        property string selectedKey: ""
                        readonly property int selected: dashboard.letterData.slices.findIndex(function (slice) {
                            return slice.key === letterMix.selectedKey;
                        })
                        readonly property int inspected: hovered >= 0 ? hovered : selected
                        Canvas {
                            id: pieCanvas
                            anchors.fill: parent
                            onWidthChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.reset();
                                var cx = width / 2, cy = height / 2, r = 86, line = 26, start = -Math.PI / 2;
                                ctx.lineWidth = line;
                                ctx.strokeStyle = dashboard.tint(Theme.Color.foreground, 0.075);
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.stroke();
                                var slices = dashboard.letterData.slices;
                                for (var i = 0; i < slices.length; i++) {
                                    var angle = slices[i].share * Math.PI * 2, gap = Math.min(0.025, angle * 0.12);
                                    ctx.beginPath();
                                    ctx.arc(cx, cy, r + (letterMix.inspected === i ? 3 : 0), start + gap, start + angle - gap);
                                    ctx.lineWidth = letterMix.inspected === i ? 30 : 26;
                                    ctx.strokeStyle = dashboard.sliceColor(i);
                                    ctx.stroke();
                                    start += angle;
                                }
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            spacing: 5
                            width: 140
                            Label {
                                width: parent.width
                                text: letterMix.inspected >= 0 && dashboard.letterData.slices[letterMix.inspected] ? dashboard.letterData.slices[letterMix.inspected].key : Data.shortNumber(dashboard.letterData.total)
                                horizontalAlignment: Text.AlignHCenter
                                font.pixelSize: 30
                                font.bold: true
                            }
                            Label {
                                width: parent.width
                                text: letterMix.inspected >= 0 && dashboard.letterData.slices[letterMix.inspected] ? (dashboard.letterData.slices[letterMix.inspected].share * 100).toFixed(1) + "% of letters" : "letter presses"
                                horizontalAlignment: Text.AlignHCenter
                                color: Theme.Color.muted
                                font.pixelSize: 12
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: function (mouse) {
                                var dx = mouse.x - width / 2, dy = mouse.y - height / 2, r = Math.sqrt(dx * dx + dy * dy);
                                if (r < 68 || r > 107) {
                                    letterMix.hovered = -1;
                                    return;
                                }
                                var angle = (Math.atan2(dy, dx) + Math.PI / 2 + Math.PI * 2) % (Math.PI * 2), sum = 0;
                                letterMix.hovered = -1;
                                for (var i = 0; i < dashboard.letterData.slices.length; i++) {
                                    sum += dashboard.letterData.slices[i].share * Math.PI * 2;
                                    if (angle <= sum) {
                                        letterMix.hovered = i;
                                        break;
                                    }
                                }
                            }
                            onExited: letterMix.hovered = -1
                            onClicked: letterMix.selectedKey = letterMix.hovered < 0 || letterMix.selected === letterMix.hovered ? "" : dashboard.letterData.slices[letterMix.hovered].key
                            cursorShape: letterMix.hovered >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                        }
                        onInspectedChanged: pieCanvas.requestPaint()
                    }
                    Label {
                        visible: !dashboard.letterData.total
                        width: parent.width
                        text: "No letter counts yet. Your first key presses will start the mix."
                        color: Theme.Color.muted
                    }
                    Repeater {
                        model: dashboard.letterData.slices
                        Rectangle {
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: 32
                            radius: 0
                            color: letterMix.inspected === index ? dashboard.tint(dashboard.sliceColor(index), 0.12) : "transparent"
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 10
                                Rectangle {
                                    width: 9
                                    height: 9
                                    radius: 0
                                    color: dashboard.sliceColor(index)
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Label {
                                    width: parent.width - 155
                                    text: modelData.key
                                    font.bold: true
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Label {
                                    width: 70
                                    text: modelData.count.toLocaleString()
                                    horizontalAlignment: Text.AlignRight
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Label {
                                    width: 46
                                    text: (modelData.share * 100).toFixed(1) + "%"
                                    horizontalAlignment: Text.AlignRight
                                    color: Theme.Color.muted
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: letterMix.hovered = index
                                onExited: letterMix.hovered = -1
                                onClicked: letterMix.selectedKey = letterMix.selected === index ? "" : modelData.key
                            }
                        }
                    }
                }
                Grid {
                    width: parent.width
                    columns: 2
                    spacing: 12
                    Metric {
                        label: "Top-five share"
                        value: (dashboard.letterData.topShare * 100).toFixed(1) + "%"
                        note: "How concentrated your key use is"
                    }
                    Metric {
                        label: "Letter diversity"
                        value: dashboard.letterData.entropy.toFixed(2) + " bits"
                        note: "Shannon entropy · maximum 4.70"
                    }
                }
                Card {
                    Label {
                        text: "The long tail"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Label {
                        width: parent.width
                        text: "Rank–frequency on logarithmic axes. Hover to inspect a letter."
                        font.pixelSize: 12
                        color: Theme.Color.muted
                    }
                    Item {
                        id: rankPlot
                        objectName: "rankFrequency"
                        width: parent.width
                        height: 190
                        readonly property var entries: dashboard.letterData.entries.filter(function (item) {
                            return item.count > 0;
                        })
                        property int hoverIndex: -1
                        Canvas {
                            id: rankCanvas
                            anchors.fill: parent
                            onWidthChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.reset();
                                var l = 40, t = 12, w = width - l - 14, h = height - t - 28, items = rankPlot.entries;
                                ctx.font = "11px " + dashboard.uiFont;
                                ctx.fillStyle = Theme.Color.muted;
                                if (!items.length) {
                                    ctx.fillText("The curve will appear as you type.", l, 80);
                                    return;
                                }
                                var hi = Math.max(2, items[0].count), lo = Math.max(1, items[items.length - 1].count), range = Math.max(0.1, Math.log(hi) - Math.log(lo));
                                function x(i) {
                                    return l + w * Math.log(i + 1) / Math.log(Math.max(2, items.length));
                                }
                                function y(i) {
                                    return t + h - h * (Math.log(items[i].count) - Math.log(lo)) / range;
                                }
                                for (var j = 0; j < 3; j++) {
                                    var yy = t + j * h / 2;
                                    ctx.strokeStyle = dashboard.tint(Theme.Color.foreground, 0.09);
                                    ctx.lineWidth = 1;
                                    ctx.beginPath();
                                    ctx.moveTo(l, yy);
                                    ctx.lineTo(l + w, yy);
                                    ctx.stroke();
                                    ctx.fillStyle = Theme.Color.muted;
                                    ctx.fillText(Data.shortNumber(Math.exp(Math.log(hi) - j * range / 2)), 0, yy + 4);
                                }
                                ctx.strokeStyle = dashboard.chartGradient(ctx,0,0,width,0);
                                ctx.lineWidth = 2;
                                ctx.beginPath();
                                for (var i = 0; i < items.length; i++) {
                                    if (i)
                                        ctx.lineTo(x(i), y(i));
                                    else
                                        ctx.moveTo(x(i), y(i));
                                }
                                ctx.stroke();
                                for (i = 0; i < items.length; i++) {
                                    ctx.beginPath();
                                    ctx.arc(x(i), y(i), rankPlot.hoverIndex === i ? 5 : 3, 0, Math.PI * 2);
                                    ctx.fillStyle = dashboard.chartGradient(ctx,0,0,width,0);
                                    ctx.fill();
                                }
                                ctx.textAlign = "center";
                                [1, 5, 10, 26].forEach(function (rank) {
                                    if (rank <= items.length) {
                                        ctx.fillStyle = Theme.Color.muted;
                                        ctx.fillText(String(rank), x(rank - 1), height - 5);
                                    }
                                });
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: function (mouse) {
                                rankPlot.hoverIndex = Math.max(0, Math.min(rankPlot.entries.length - 1, Math.round(Math.exp(Math.max(0, Math.min(1, (mouse.x - 40) / (width - 54))) * Math.log(Math.max(2, rankPlot.entries.length)))) - 1));
                                rankCanvas.requestPaint();
                            }
                            onExited: {
                                rankPlot.hoverIndex = -1;
                                rankCanvas.requestPaint();
                            }
                        }
                        Hint {
                            visible: rankPlot.hoverIndex >= 0
                            text: rankPlot.hoverIndex < 0 ? "" : rankPlot.entries[rankPlot.hoverIndex].key + " · " + rankPlot.entries[rankPlot.hoverIndex].count.toLocaleString() + " presses · rank " + (rankPlot.hoverIndex + 1)
                        }
                        onEntriesChanged: {
                            hoverIndex = -1;
                            rankCanvas.requestPaint();
                        }
                    }
                }
                Card {
                    Label {
                        text: "Letter leaderboard"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Repeater {
                        model: dashboard.letterData.entries.slice(0, 10)
                        Row {
                            required property var modelData
                            required property int index
                            width: parent.width
                            spacing: 10
                            Label {
                                width: 20
                                text: String(index + 1).padStart(2, "0")
                                font.pixelSize: 11
                                color: Theme.Color.muted
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Label {
                                width: 18
                                text: modelData.key
                                font.bold: true
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Rectangle {
                                width: Math.max(10, parent.width - 156)
                                height: 8
                                radius: 0
                                color: dashboard.tint(Theme.Color.foreground, 0.08)
                                anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    width: parent.width * (dashboard.letterData.entries[0].count ? modelData.count / dashboard.letterData.entries[0].count : 0)
                                    height: 8
                                    radius: 0
                                    color: dashboard.accent
                                    gradient: ThemeGradient { colors: dashboard.chartColors; colorful: dashboard.colorful; accent: dashboard.accent }
                                    Behavior on width {
                                        NumberAnimation {
                                            duration: Theme.Style.duration(180)
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                            }
                            Label {
                                width: 80
                                text: modelData.count.toLocaleString()
                                horizontalAlignment: Text.AlignRight
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 16
                visible: dashboard.profile
                Card {
                    color: dashboard.tint(dashboard.accent, 0.07)
                    border.color: dashboard.tint(dashboard.accent, 0.35)
                    Row {
                        width: parent.width
                        spacing: 12
                        Rectangle {
                            width: 52
                            height: 52
                            radius: 0
                            color: dashboard.tint(dashboard.accent, 0.15)
                            ThemeIcon {
                                colors: [dashboard.achievementColor,dashboard.themeColors[3 % dashboard.themeColors.length]]
                                colorful: dashboard.colorful && dashboard.omaState.lifetimeTierIndex() >= 5
                                font.family: dashboard.uiFont
                                anchors.centerIn: parent
                                text: dashboard.omaState.lifetimeTier().symbol
                                font.pixelSize: 28
                                color: dashboard.achievementColor
                            }
                        }
                        Column {
                            width: parent.width - 64
                            spacing: 5
                            Label {
                                text: "YOUR CURRENT RANK"
                                font.pixelSize: 11
                                color: dashboard.accent
                            }
                            Label {
                                width: parent.width
                                text: dashboard.omaState.lifetimeTier().name
                                font.pixelSize: 26
                                font.bold: true
                            }
                        }
                    }
                    Row {
                        width: parent.width
                        Label {
                            width: parent.width - 60
                            text: dashboard.omaState.lifetimeNextTier() ? "Next: " + dashboard.omaState.lifetimeNextTier().name : "Every tier completed"
                            color: Theme.Color.muted
                        }
                        Label {
                            width: 60
                            text: Math.round(dashboard.omaState.lifetimeTierProgress() * 100) + "%"
                            horizontalAlignment: Text.AlignRight
                            color: dashboard.accent
                            font.bold: true
                        }
                    }
                    Meter {
                        progress: dashboard.omaState.lifetimeTierProgress()
                    }
                    Label {
                        width: parent.width
                        text: dashboard.omaState.lifetimeNextTier() ? dashboard.omaState.lifetimeWordsToNextTier().toLocaleString() + " estimated words to your next rank" : "You reached the final rank. Keep enjoying the sound."
                        font.pixelSize: 12
                        color: Theme.Color.muted
                    }
                }
                Grid {
                    width: parent.width
                    columns: 2
                    spacing: 12
                    Metric {
                        label: "Lifetime words"
                        value: dashboard.omaState.lifetimeWords().toLocaleString()
                        note: "Estimated from physical key activity"
                    }
                    Metric {
                        label: "Lifetime keys"
                        value: dashboard.omaState.lifetimeKeyPresses().toLocaleString()
                        note: "Key-down events only"
                    }
                    Metric {
                        label: "Typing time"
                        value: dashboard.omaState.lifetimeTypingSeconds() ? Data.duration(dashboard.omaState.lifetimeTypingSeconds()) : "0m"
                        note: "Lifetime estimate"
                    }
                    Metric {
                        label: "Current streak"
                        value: dashboard.streak + (dashboard.streak === 1 ? " day" : " days")
                        note: "Best: " + dashboard.omaState.lifetimeLongestStreak() + " days"
                    }
                }
                Card {
                    visible: dashboard.nextMilestone !== null
                    Label {
                        text: "Within reach"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Label {
                        text: dashboard.nextMilestone ? dashboard.nextMilestone.name : ""
                        font.pixelSize: 22
                        color: dashboard.achievementColor
                        font.bold: true
                    }
                    Label {
                        width: parent.width
                        text: dashboard.nextMilestone ? Math.min(dashboard.nextMilestone.value, dashboard.nextMilestone.target).toLocaleString() + " / " + dashboard.nextMilestone.target.toLocaleString() + " · " + dashboard.nextMilestone.detail : ""
                        color: Theme.Color.muted
                    }
                    Meter {
                        progress: dashboard.nextMilestone ? dashboard.nextMilestone.progress : 1
                    }
                }
                Card {
                    Row {
                        width: parent.width
                        Label {
                            width: parent.width - 80
                            text: "Milestones"
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Label {
                            width: 80
                            text: dashboard.milestones.filter(function (m) {
                                return m.unlocked;
                            }).length + " / " + dashboard.milestones.length
                            horizontalAlignment: Text.AlignRight
                            color: dashboard.accent
                        }
                    }
                    Grid {
                        width: parent.width
                        columns: 2
                        spacing: 10
                        Repeater {
                            model: dashboard.allMilestones ? dashboard.milestones : dashboard.milestones.slice(0, 4)
                            Rectangle {
                                required property var modelData
                                HoverHandler { id: milestoneHover }
                                scale: Theme.Style.duration(140) > 0 && milestoneHover.hovered ? 1.02 : 1
                                Behavior on scale { NumberAnimation { duration: Theme.Style.duration(140); easing.type: Easing.OutCubic } }
                                width: (parent.width - 10) / 2
                                height: 112
                                radius: 0
                                color: modelData.unlocked ? dashboard.tint(dashboard.achievementColor, 0.08) : dashboard.tint(Theme.Color.foreground, 0.02)
                                border.width: 1
                                border.color: modelData.unlocked ? dashboard.tint(dashboard.achievementColor, 0.3) : dashboard.tint(Theme.Color.foreground, 0.1)
                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 6
                                    Label {
                                        width: parent.width
                                        text: (modelData.unlocked ? "✓  " : "") + modelData.name
                                        font.pixelSize: 14
                                        font.bold: true
                                        maximumLineCount: 1
                                        elide: Text.ElideRight
                                        color: modelData.unlocked ? dashboard.achievementColor : Theme.Color.popups.text
                                    }
                                    Label {
                                        width: parent.width
                                        text: modelData.detail
                                        font.pixelSize: 11
                                        color: Theme.Color.muted
                                    }
                                    Label {
                                        width: parent.width
                                        text: modelData.unlocked ? "Unlocked" : Data.shortNumber(modelData.value) + " / " + Data.shortNumber(modelData.target)
                                        font.pixelSize: 12
                                        color: Theme.Color.muted
                                    }
                                    Meter {
                                        progress: modelData.progress
                                    }
                                }
                            }
                        }
                    }
                    Pill {
                        label: dashboard.allMilestones ? "Show fewer" : "All 12 milestones"
                        onTriggered: dashboard.allMilestones = !dashboard.allMilestones
                    }
                }
                Card {
                    Label {
                        text: "Personal records"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Row {
                        width: parent.width
                        spacing: 16
                        Column {
                            width: (parent.width - 16) / 2
                            spacing: 5
                            Label {
                                text: dashboard.omaState.lifetimeBestDay().words.toLocaleString()
                                font.pixelSize: 24
                                font.bold: true
                            }
                            Label {
                                text: "Best day · estimated words"
                                font.pixelSize: 12
                                color: Theme.Color.muted
                                width: parent.width
                            }
                            Label {
                                text: dashboard.omaState.lifetimeBestDay().date ? Data.date(dashboard.omaState.lifetimeBestDay().date).toLocaleDateString(Qt.locale(), "MMM d, yyyy") : "Your first record is ahead"
                                font.pixelSize: 12
                                color: Theme.Color.muted
                            }
                        }
                        Column {
                            width: (parent.width - 16) / 2
                            spacing: 5
                            Label {
                                text: dashboard.omaState.lifetimeActiveDays().toLocaleString()
                                font.pixelSize: 24
                                font.bold: true
                            }
                            Label {
                                text: "Lifetime active days"
                                font.pixelSize: 12
                                color: Theme.Color.muted
                            }
                            Label {
                                text: dashboard.omaState.favoritePacks.length + " favorite soundpacks"
                                font.pixelSize: 12
                                color: Theme.Color.muted
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: player
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 60
        radius: 0
        color: dashboard.tint(dashboard.accent, 0.055)
        border.width: 1
        border.color: dashboard.tint(dashboard.accent, 0.18)
        Column {
            anchors.left: parent.left
            anchors.leftMargin: 13
            anchors.right: playerAction.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Label {
                width: parent.width
                text: dashboard.omaState.isPlaying ? dashboard.omaState.currentPack : dashboard.omaState.requestedPack ? "Starting playback…" : "Sound is off"
                font.pixelSize: 13
                font.bold: true
                maximumLineCount: 1
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                text: dashboard.omaState.isPlaying ? ({
                        classic: "Classic",
                        roundRobin: "Round Robin",
                        dynamic: "Dynamic",
                        natural: "Natural"
                    })[dashboard.omaState.soundVariation] + " · Volume " + dashboard.omaState.volumeFor(dashboard.omaState.currentPack) + (dashboard.omaState.keyReleaseSound ? " · Release on" : "") : "Your typing, with a soundtrack."
                font.pixelSize: 11
                color: Theme.Color.muted
                maximumLineCount: 1
                elide: Text.ElideRight
            }
        }
        Pill {
            id: playerAction
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            label: dashboard.omaState.isPlaying || dashboard.omaState.requestedPack ? "Turn Off" : "Sounds"
            onTriggered: dashboard.omaState.isPlaying || dashboard.omaState.requestedPack ? dashboard.stopRequested() : dashboard.backRequested()
        }
    }
    Connections {
        target: dashboard
        function onChartRevealChanged() {
            lineCanvas.requestPaint();
        }
        function onMetricChanged() {
            lineCanvas.requestPaint();
        }
        function onLetterDataChanged() {
            letterMix.hovered = -1;
            if (letterMix.selectedKey && !dashboard.letterData.slices.some(function (slice) {
                return slice.key === letterMix.selectedKey;
            }))
                letterMix.selectedKey = "";
            pieCanvas.requestPaint();
            rankCanvas.requestPaint();
        }
        function onColorfulChanged() { lineCanvas.requestPaint(); pieCanvas.requestPaint(); rankCanvas.requestPaint() }
        function onThemeColorsChanged() { lineCanvas.requestPaint(); pieCanvas.requestPaint(); rankCanvas.requestPaint() }
        function onAccentChanged() {
            lineCanvas.requestPaint();
            pieCanvas.requestPaint();
            rankCanvas.requestPaint();
        }
    }
    Connections {
        target: Theme.Color
        function onForegroundChanged() {
            lineCanvas.requestPaint();
            pieCanvas.requestPaint();
            rankCanvas.requestPaint();
        }
    }
}
