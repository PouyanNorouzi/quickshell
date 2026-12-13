pragma Singleton

import QtQuick
import Quickshell

// STUB (filled in with the launcher). App search for the launcher: fuzzy
// search over desktop entries (Quickshell DesktopEntries), recently launched
// apps ranked higher, launch through `uwsm-app --`.
Singleton {
    id: root

    // Best matches for `text`, best first: a list of DesktopEntry objects.
    // Reactive when bound.
    function search(text: string): var {
        return [];
    }

    // Launch a DesktopEntry with `uwsm-app --` and record it as recent.
    function launch(entry): void {
    }
}
