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

    // Today. The clock ticks every minute, so the grid moves on at midnight.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property date today: clock.date

    // Qt numbering: Monday = 1 .. Sunday = 7.
    readonly property int firstDayQt: Qt.locale().firstDayOfWeek
    // JS getDay() numbering (Sunday = 0) of the first column.
    readonly property int weekStart: root.firstDayQt % 7

    // Narrow day names (one letter), first column first. Delegates read
    // only their own model entry (qmllint flags outer ids inside delegates).
    readonly property var weekdayNames: [0, 1, 2, 3, 4, 5, 6].map(i => Qt.locale().standaloneDayName(((root.firstDayQt - 1 + i) % 7) + 1, Locale.NarrowFormat))

    readonly property string monthTitle: Qt.formatDate(root.today, "MMMM yyyy")

    // Six weeks of days, starting on the first column that holds the 1st or
    // earlier. Each entry: day of month, whether it is in the current month,
    // whether it is today.
    readonly property var cells: root.monthCells(root.today)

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
