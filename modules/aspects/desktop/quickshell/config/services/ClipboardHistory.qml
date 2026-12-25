pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wayland clipboard history backed by cliphist. Entries are stored by
// `cliphist.service` and listed newest first. `copy` decodes the exact stored
// bytes back into wl-copy, so text, images and file lists round-trip.
Singleton {
    id: root

    property var entries: []
    property bool loading: false
    property bool loaded: false
    property string errorMessage: ""

    function refresh() {
        if (listProcess.running)
            return;
        loading = true;
        listProcess.running = true;
    }

    function parseList(text) {
        const parsed = [];
        for (const line of text.split("\n")) {
            if (!line)
                continue;
            const separator = line.indexOf("\t");
            if (separator <= 0)
                continue;
            const id = Number(line.slice(0, separator));
            const preview = line.slice(separator + 1);
            if (!Number.isInteger(id) || id <= 0)
                continue;
            const isImage = preview.startsWith("[[ binary data");
            parsed.push({
                id,
                preview: preview || "(empty clipboard entry)",
                isImage,
                detail: isImage ? "Image" : "Text",
                order: parsed.length
            });
        }
        return parsed;
    }

    function handleList(exitCode, text, errorText) {
        loading = false;
        if (exitCode !== 0) {
            if (errorText.includes("please store something first")) {
                entries = [];
                loaded = true;
                errorMessage = "";
                return;
            }
            errorMessage = errorText.trim() || "Could not read clipboard history";
            console.warn("ClipboardHistory:", errorMessage);
            return;
        }
        entries = parseList(text);
        loaded = true;
        errorMessage = "";
    }

    function validId(id) {
        return /^\d+$/.test(String(id));
    }

    function copy(id) {
        if (!validId(id))
            return;
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "cliphist", String(id)]);
    }

    function remove(id) {
        if (!validId(id) || deleteProcess.running)
            return;
        deleteProcess.command = ["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "cliphist", String(id)];
        deleteProcess.running = true;
    }

    Process {
        id: listProcess
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            id: listStdout
        }
        stderr: StdioCollector {
            id: listStderr
        }
        onRunningChanged: {
            if (!running && root.loading) {
                root.loading = false;
                if (root.errorMessage === "") {
                    root.errorMessage = "Could not read clipboard history";
                    console.warn("ClipboardHistory:", root.errorMessage);
                }
            }
        }
        onExited: (exitCode, exitStatus) => root.handleList(exitCode, listStdout.text, listStderr.text)
    }

    Process {
        id: deleteProcess
        stdout: StdioCollector {}
        stderr: StdioCollector {
            id: deleteStderr
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                const message = deleteStderr.text.trim() || "Could not delete clipboard entry";
                root.errorMessage = message;
                console.warn("ClipboardHistory:", message);
            }
            root.refresh();
        }
    }
}
