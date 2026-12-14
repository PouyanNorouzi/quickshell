import QtQuick
import Quickshell
import qs.services
import qs.modules.frame

// One ScreenShell per screen (QS_SCREENS / QS_SCREEN_ROLES are handled by
// the Screens service).
ShellRoot {
    Variants {
        model: Screens.list

        ScreenShell {}
    }
}
