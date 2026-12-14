pragma Singleton

import QtQuick
import Quickshell

// Icon URL a menu entry can actually draw. Theme icons missing from the Qt
// theme would draw the placeholder checker, so fall back to the non-symbolic
// name or drop the icon (""). Other URLs pass through unchanged.
Singleton {
    function resolve(src: string): string {
        const prefix = "image://icon/";
        if (!src.startsWith(prefix))
            return src;
        const name = src.substring(prefix.length).split("?")[0];
        if (name === "" || name.startsWith("/") || Quickshell.hasThemeIcon(name))
            return src;
        const plain = name.replace(/-symbolic$/, "");
        if (plain !== name && Quickshell.hasThemeIcon(plain))
            return Quickshell.iconPath(plain);
        return "";
    }
}
