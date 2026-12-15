// Format.qml  -  the two bits of formatting the file manager needs.
//
//   Format.size(13824)      -> "13.8 KB"
//   Format.when(1765000000) -> "Today 14:32", "Yesterday", "12 Dec" ...
//
// Sizes use 1000, like Finder and phone storage, not 1024. A folder has no
// meaningful size here, so it is shown as a dash by the row itself.

pragma Singleton

import QtQuick

QtObject {
    readonly property var availableFonts: Qt.fontFamilies()
    readonly property string arabicFont:
        availableFonts.indexOf("Noto Sans Arabic") >= 0 ? "Noto Sans Arabic" : Theme.fontFamily

    function hasArabic(text) {
        return /[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]/.test(String(text))
    }

    function size(bytes) {
        const n = Number(bytes)
        if (!isFinite(n) || n < 0) return "—"
        if (n < 1000) return n + " B"
        const units = ["KB", "MB", "GB", "TB"]
        let value = n
        let unit = -1
        do {
            value /= 1000
            unit++
        } while (value >= 1000 && unit < units.length - 1)
        return (value < 10 ? value.toFixed(1) : Math.round(value)) + " " + units[unit]
    }

    function when(seconds) {
        const stamp = Number(seconds)
        if (!isFinite(stamp) || stamp <= 0) return "—"
        const date = new Date(stamp * 1000)
        const now = new Date()

        const sameDay = date.getFullYear() === now.getFullYear()
            && date.getMonth() === now.getMonth()
            && date.getDate() === now.getDate()
        if (sameDay) return Qt.formatDateTime(date, "HH:mm")

        const yesterday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1)
        const wasYesterday = date.getFullYear() === yesterday.getFullYear()
            && date.getMonth() === yesterday.getMonth()
            && date.getDate() === yesterday.getDate()
        if (wasYesterday) return "Yesterday"

        if (date.getFullYear() === now.getFullYear())
            return Qt.formatDateTime(date, "d MMM")
        return Qt.formatDateTime(date, "d MMM yyyy")
    }

    function iconFor(name, type) {
        if (type === "dir") return "folder"

        const dot = name.lastIndexOf(".")
        const ext = dot >= 0 ? name.slice(dot + 1).toLowerCase() : ""

        if (["png", "jpg", "jpeg", "gif", "webp", "svg", "bmp", "avif", "heic", "tiff"].indexOf(ext) >= 0)
            return "image"
        if (["mp4", "mkv", "webm", "mov", "avi", "m4v", "mpg", "mpeg"].indexOf(ext) >= 0)
            return "video"
        if (["mp3", "flac", "wav", "ogg", "opus", "m4a", "aac", "wma"].indexOf(ext) >= 0)
            return "music"
        if (["zip", "tar", "gz", "xz", "bz2", "zst", "7z", "rar", "tgz", "lz4"].indexOf(ext) >= 0)
            return "file-archive"
        if (["js", "ts", "tsx", "jsx", "qml", "py", "rs", "c", "h", "cpp", "hpp", "go",
             "java", "kt", "lua", "sh", "bash", "zsh", "fish", "json", "yaml", "yml",
             "toml", "ini", "conf", "css", "scss", "html", "xml", "sql", "nix"].indexOf(ext) >= 0)
            return "file-code"
        if (["txt", "md", "markdown", "org", "pdf", "doc", "docx", "odt", "rtf", "log"].indexOf(ext) >= 0)
            return "file-text"
        return "file"
    }
}
