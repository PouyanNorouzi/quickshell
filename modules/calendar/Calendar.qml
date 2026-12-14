import QtQuick
import Quickshell
import qs.config

// Placeholder calendar (design.md, Calendar popup): a minimal month grid
// with today highlighted, until the calendar design exists. No events, no
// day or week view, no month navigation. Days of the neighbouring months are
// shown muted, so the grid is always six rows. The first day of the week and
// the day names come from the locale. Opens under the clock (top centre).
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    readonly property int pad: Theme.size.padding

    // The clock ticks every minute, but the grid only depends on the day:
    // dayKey is a string, so the grid is rebuilt once a day, at midnight.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property string dayKey: Qt.formatDate(clock.date, "yyyy-MM-dd")
    readonly property date shownDay: root.parseDay(root.dayKey)

    // Locale.firstDayOfWeek is 0 (Sunday) .. 6 (Saturday), the same numbers
    // as JS getDay(), so it is used as the first column directly.
    readonly property int weekStart: Qt.locale().firstDayOfWeek

    // Narrow day names, first column first. standaloneDayName takes Qt
    // numbering (Monday = 1 .. Sunday = 7), so JS 0 (Sunday) becomes 7.
    // Delegates read only their own model entry (qmllint flags outer ids
    // inside delegates).
    readonly property var weekdayNames: [0, 1, 2, 3, 4, 5, 6].map(i => {
        const jsDay = (root.weekStart + i) % 7;
        return Qt.locale().standaloneDayName(jsDay === 0 ? 7 : jsDay, Locale.NarrowFormat);
    })

    readonly property string monthTitle: Qt.formatDate(root.shownDay, "MMMM yyyy")

    // Six weeks of days, starting on the first column that holds the 1st or
    // earlier. Each entry: day of month, whether it is in the current month,
    // whether it is today.
    readonly property var cells: root.monthCells(root.shownDay)

    function parseDay(key: string): date {
        const p = key.split("-");
        return new Date(parseInt(p[0]), parseInt(p[1]) - 1, parseInt(p[2]));
    }

    function monthCells(now: date): var {
        const year = now.getFullYear();
        const month = now.getMonth();
        const lead = (new Date(year, month, 1).getDay() - root.weekStart + 7) % 7;
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(year, month, 1 - lead + i);
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === month,
                isToday: d.getFullYear() === year && d.getMonth() === month && d.getDate() === now.getDate()
            });
        }
        return out;
    }

    implicitWidth: Theme.surface.calendarWidth
    implicitHeight: col.implicitHeight + 2 * root.pad

    Column {
        id: col
        x: root.pad
        y: root.pad
        width: root.implicitWidth - 2 * root.pad
        spacing: Theme.size.spacing

        Text {
            width: parent.width
            text: root.monthTitle
            color: Theme.text
            elide: Text.ElideRight
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.body
            font.weight: Theme.font.semibold
        }

        Row {
            width: parent.width
            height: Theme.calendar.weekdayHeight

            Repeater {
                model: root.weekdayNames

                delegate: Text {
                    required property var modelData

                    width: parent.width / 7
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: Theme.muted
                    font.family: Theme.font.ui
                    font.pixelSize: Theme.font.label
                    font.weight: Theme.font.semibold
                }
            }
        }

        Grid {
            width: parent.width
            columns: 7

            Repeater {
                model: root.cells

                delegate: Item {
                    id: cell
                    required property var modelData

                    width: parent.width / 7
                    height: Theme.calendar.cellHeight

                    // Today: accent disc behind the number.
                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height)
                        height: width
                        radius: width / 2
                        color: Theme.accent
                        visible: cell.modelData.isToday
                    }
                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.day
                        color: cell.modelData.isToday ? Theme.textOnAccent : cell.modelData.inMonth ? Theme.text : Theme.muted
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.body
                        font.weight: Theme.font.semibold
                    }
                }
            }
        }
    }
}
