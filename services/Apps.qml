pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// App search for the launcher: fuzzy search over desktop entries (Quickshell
// DesktopEntries), recently launched apps ranked higher, launch through
// `uwsm-app --`. Recents persist in a small JSON file under statePath.
Singleton {
    id: root

    // Terminal for entries with Terminal=true (`uwsm-app -T` needs
    // xdg-terminal-exec, which is not installed). Same as hyprland.lua's.
    readonly property string terminal: "kitty"
    // Recents kept in the state file.
    readonly property int maxRecents: 40
    // Dev (needs QS_DEBUG=1 too): log the argv instead of running it; QS_APPS_STATE moves the file.
    readonly property bool dryRun: Quickshell.env("QS_DEBUG") === "1" && Quickshell.env("QS_APPS_DRYRUN") === "1"
    readonly property string statePathOverride: Quickshell.env("QS_APPS_STATE") || ""
    readonly property string statePathUsed: root.statePathOverride !== "" ? root.statePathOverride : Quickshell.statePath("apps-recents.json")

    // [{ id, count, last }] newest first. Reassigned on change (reactive).
    property var recents: []

    function listOf(model: var): var {
        return model.values;
    }

    // Searchable records of every displayable entry. Reads `.values` of the
    // model (it has valuesChanged), so it is rebuilt when the entry list
    // changes; there is no other signal in 0.3.2 (applications is constant).
    readonly property var index: {
        const out = [];
        const apps = root.listOf(DesktopEntries.applications);
        for (let i = 0; i < apps.length; i++) {
            const e = apps[i];
            if (e.noDisplay)
                continue;
            const exec = (e.command && e.command.length > 0) ? e.command[0] : "";
            out.push({
                entry: e,
                name: e.name.toLowerCase(),
                generic: (e.genericName || "").toLowerCase(),
                keywords: (e.keywords || []).join(" ").toLowerCase(),
                comment: (e.comment || "").toLowerCase(),
                id: e.id.toLowerCase(),
                exec: exec.split("/").pop().toLowerCase()
            });
        }
        return out;
    }

    function wordStart(s: string, q: string): bool {
        let from = 0;
        while (true) {
            const i = s.indexOf(q, from);
            if (i < 0)
                return false;
            if (i === 0 || " -_.".indexOf(s[i - 1]) >= 0)
                return true;
            from = i + 1;
        }
        return false;
    }

    // Letters of q in order inside s: 0 for no match, else a score by how
    // tight the match is.
    function subsequence(s: string, q: string): int {
        let pos = 0, first = -1;
        for (let i = 0; i < q.length; i++) {
            pos = s.indexOf(q[i], pos);
            if (pos < 0)
                return 0;
            if (first < 0)
                first = pos;
            pos++;
        }
        const gaps = pos - first - q.length;
        return Math.max(60, 400 - gaps * 12 - first * 4);
    }

    // Score one query word against a record, 0 = no match.
    function tokenScore(r: var, q: string): int {
        if (r.name === q)
            return 1000;
        if (r.name.startsWith(q))
            return 900;
        if (root.wordStart(r.name, q))
            return 800;
        if (r.name.indexOf(q) >= 0)
            return 700;
        if (r.exec === q || r.id === q)
            return 650;
        if (root.wordStart(r.generic, q) || root.wordStart(r.keywords, q))
            return 450;
        if (r.exec.startsWith(q) || r.id.startsWith(q))
            return 420;
        if (r.generic.indexOf(q) >= 0 || r.keywords.indexOf(q) >= 0)
            return 320;
        const fz = root.subsequence(r.name, q);
        if (fz > 0)
            return fz;
        if (r.exec.indexOf(q) >= 0 || r.id.indexOf(q) >= 0)
            return 250;
        if (r.comment.indexOf(q) >= 0)
            return 150;
        return 0;
    }

    // Bonus for recently and often launched apps: up to about 150 points, more
    // than the 100-point gap between match tiers, so a recent word-start match
    // can beat an unused prefix match (but not an exact name match).
    function recentBonus(id: string): int {
        const list = root.recents;
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === id)
                return Math.max(0, 120 - i * 6) + Math.min(list[i].count, 10) * 3;
        }
        return 0;
    }

    function byName(a: var, b: var): int {
        return a.name < b.name ? -1 : a.name > b.name ? 1 : 0;
    }

    // Best matches for `text`, best first: a list of DesktopEntry objects.
    // Reactive when bound. Empty text: recent apps newest first, then the
    // rest alphabetically.
    function search(text: string): var {
        const q = text.trim().toLowerCase();
        const recs = root.index;
        const rc = root.recents;
        if (q === "") {
            const byId = {};
            for (const r of recs)
                byId[r.entry.id] = r;
            const out = [];
            const seen = {};
            for (const x of rc) {
                if (byId[x.id]) {
                    out.push(byId[x.id].entry);
                    seen[x.id] = true;
                }
            }
            const rest = recs.filter(r => !seen[r.entry.id]).sort(root.byName);
            for (const r of rest)
                out.push(r.entry);
            return out;
        }
        const tokens = q.split(/\s+/);
        const scored = [];
        for (const r of recs) {
            let total = 0;
            for (const t of tokens) {
                const s = root.tokenScore(r, t);
                if (s === 0) {
                    total = 0;
                    break;
                }
                total += s;
            }
            if (total > 0)
                scored.push({
                    r: r,
                    s: total / tokens.length + root.recentBonus(r.entry.id)
                });
        }
        scored.sort((a, b) => b.s - a.s || a.r.name.length - b.r.name.length || root.byName(a.r, b.r));
        return scored.map(x => x.r.entry);
    }

    // The argv `launch` runs for an entry.
    function argvFor(entry): var {
        const cmd = Array.from(entry.command);
        return ["uwsm-app", "--"].concat(entry.runInTerminal ? [root.terminal].concat(cmd) : cmd);
    }

    // Launch a DesktopEntry with `uwsm-app --` and record it as recent.
    function launch(entry): void {
        const argv = root.argvFor(entry);
        root.record(entry.id);
        if (root.dryRun) {
            console.log("apps dryrun: " + JSON.stringify(argv) + " cwd=" + entry.workingDirectory);
            return;
        }
        if (entry.workingDirectory !== "")
            Quickshell.execDetached({
                command: argv,
                workingDirectory: entry.workingDirectory
            });
        else
            Quickshell.execDetached(argv);
    }

    function record(id: string): void {
        const old = root.recents.find(x => x.id === id);
        const rest = root.recents.filter(x => x.id !== id);
        root.recents = [
            {
                id: id,
                count: (old ? old.count : 0) + 1,
                last: Date.now()
            }
        ].concat(rest).slice(0, root.maxRecents);
        store.setText(JSON.stringify({
            recents: root.recents
        }));
    }

    FileView {
        id: store
        path: root.statePathUsed
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(store.text());
                if (Array.isArray(d.recents))
                    root.recents = d.recents.filter(x => x && typeof x.id === "string").map(x => ({
                                id: x.id,
                                count: Number(x.count) || 1,
                                last: Number(x.last) || 0
                            })).slice(0, root.maxRecents);
            } catch (e) {
                console.warn("apps: bad recents file: " + e);
            }
        }
    }

    // Dev only (QS_DEBUG=1): `qs ipc call svc-apps state|search <text>|launch <id>`.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-apps"

        function state(): string {
            return JSON.stringify({
                entries: root.index.length,
                recents: root.recents,
                dryRun: root.dryRun,
                statePath: root.statePathUsed
            });
        }
        function search(text: string): string {
            return JSON.stringify(root.search(text).slice(0, 20).map(e => ({
                        id: e.id,
                        name: e.name,
                        generic: e.genericName
                    })));
        }
        function all(): string {
            return JSON.stringify(root.index.map(r => r.entry.id).sort());
        }
        function argv(id: string): string {
            const e = DesktopEntries.byId(id);
            return e ? JSON.stringify(root.argvFor(e)) : "null";
        }
        function launch(id: string): string {
            const e = DesktopEntries.byId(id);
            if (!e)
                return "no such entry";
            root.launch(e);
            return "ok";
        }
    }
}
