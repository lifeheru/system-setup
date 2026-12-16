// CalendarView.qml — compact month calendar for the Skyglass island.

import QtQuick
import "../core"

Page {
    id: root
    signal closeRequested()

    property int year: new Date().getFullYear()
    property int month: new Date().getMonth()
    property int selectedDay: new Date().getDate()

    readonly property int firstWeekday: new Date(year, month, 1).getDay()
    readonly property int daysThisMonth: new Date(year, month + 1, 0).getDate()
    readonly property var months: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var cells: {
        const list = []
        const previousMonthDays = new Date(root.year, root.month, 0).getDate()
        for (let i = 0; i < 42; ++i) {
            let day = i - root.firstWeekday + 1
            let offset = 0
            if (day < 1) {
                day = previousMonthDays + day
                offset = -1
            } else if (day > root.daysThisMonth) {
                day -= root.daysThisMonth
                offset = 1
            }
            list.push({ day: day, offset: offset })
        }
        return list
    }

    function shiftMonth(delta) {
        let m = root.month + delta
        let y = root.year
        if (m < 0) { m = 11; --y }
        else if (m > 11) { m = 0; ++y }
        root.year = y
        root.month = m
        root.selectedDay = Math.min(root.selectedDay, new Date(y, m + 1, 0).getDate())
    }

    function selectCell(cell) {
        if (cell.offset !== 0) shiftMonth(cell.offset)
        root.selectedDay = cell.day
    }

    function grabFocus() { root.forceActiveFocus() }

    Keys.onEscapePressed: root.closeRequested()
    Keys.onLeftPressed: root.shiftMonth(-1)
    Keys.onRightPressed: root.shiftMonth(1)

    Column {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        Row {
            width: parent.width
            height: 32
            spacing: 8

            Rectangle {
                width: 30; height: 30; radius: 15
                color: Theme.surfaceAlt
                Icon { anchors.centerIn: parent; name: "chevron-left"; size: 15; color: Theme.textPrimary }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.shiftMonth(-1) }
            }

            Label {
                width: parent.width - 76
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: root.months[root.month] + " " + root.year
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            Rectangle {
                width: 30; height: 30; radius: 15
                color: Theme.surfaceAlt
                Icon { anchors.centerIn: parent; name: "chevron-right"; size: 15; color: Theme.textPrimary }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.shiftMonth(1) }
            }
        }

        Grid {
            width: parent.width
            columns: 7
            spacing: 4
            Repeater {
                model: ["S", "M", "T", "W", "T", "F", "S"]
                delegate: Item {
                    required property string modelData
                    width: (parent.width - 24) / 7
                    height: 20
                    Label {
                        anchors.centerIn: parent
                        text: modelData
                        color: Theme.textSecondary
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        Grid {
            id: dates
            width: parent.width
            columns: 7
            rows: 6
            rowSpacing: 4
            columnSpacing: 4

            Repeater {
                model: root.cells
                delegate: Rectangle {
                    required property var modelData
                    width: (dates.width - dates.columnSpacing * 6) / 7
                    height: 25
                    radius: 15
                    color: modelData.offset === 0 && modelData.day === root.selectedDay
                        ? Theme.accentFill : "transparent"

                    Label {
                        anchors.centerIn: parent
                        text: modelData.day
                        color: modelData.offset !== 0 ? Theme.textTertiary
                             : modelData.day === root.selectedDay ? Theme.accentText : Theme.textPrimary
                        font.pixelSize: 11
                        font.weight: modelData.offset === 0 && modelData.day === root.selectedDay
                            ? Font.Bold : Font.Normal
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectCell(modelData)
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.separator
        }

        Row {
            width: parent.width
            height: 22
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(new Date(root.year, root.month, root.selectedDay), "dddd, d MMMM")
                color: Theme.textSecondary
                font.pixelSize: 10
            }
            Item { width: 1; height: 1 }
            Rectangle {
                width: 56; height: 24; radius: 12
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.surfaceAlt
                Label { anchors.centerIn: parent; text: "Today"; font.pixelSize: 10; font.weight: Font.DemiBold }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const today = new Date()
                        root.year = today.getFullYear()
                        root.month = today.getMonth()
                        root.selectedDay = today.getDate()
                    }
                }
            }
        }
    }
}
