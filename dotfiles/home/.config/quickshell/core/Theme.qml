// Theme.qml  -  GENERATED FILE. Do not edit by hand.
// Source: ~/.config/apple-theme/tokens.json
// Apply:  ~/.config/apple-theme/apply.sh
//
// One object, one palette: every surface, text colour, radius, text size and
// spring in the island comes from here, so the shell cannot drift from the
// rest of the desktop (GTK, foot, Zed, Neovim and btop read the same tokens).
//
// Design: Apple Human Interface Guidelines. Solid surfaces (no glass in the
// content layer), Apple system blue, semantic colour names only, Inter for
// interface text and JetBrains Mono for code. San Francisco is not used for
// licensing reasons; Inter is the open metric-compatible substitute.

pragma Singleton

import Quickshell
import QtQuick

Singleton {
    // ---- Light / dark -----------------------------------------------------
    // Flip it live with:   qs ipc call island setTheme light|dark|toggle
    property bool dark: true

    // ---- Colours ----------------------------------------------------------
    readonly property color background:       dark ? "#000000" : "#F2F2F7"
    readonly property color surface:          dark ? "#1C1C1E" : "#FFFFFF"
    readonly property color surfaceAlt:       dark ? "#2C2C2E" : "#EBEBED"
    readonly property color surfaceRaised:    dark ? "#1C1C1E" : "#FFFFFF"

    readonly property color textPrimary:      dark ? "#FFFFFF" : "#000000"
    readonly property color textSecondary:    dark ? "#98989F" : "#66666D"
    readonly property color textTertiary:     dark ? "#6C6C72" : "#AEAEB2"

    readonly property color accent:           dark ? "#0A84FF" : "#007AFF"
    readonly property color accentFill:       dark ? "#0974DF" : "#0071EC"
    readonly property color accentHover:      dark ? "#0A6FE3" : "#0062CE"
    readonly property color accentText:       dark ? "#FFFFFF" : "#FFFFFF"
    readonly property color accentReadable:   dark ? "#3F9EFF" : "#0062CE"

    readonly property color border:           dark ? "#3E3E42" : "#C6C6C8"
    readonly property color separator:        dark ? "#333336" : "#D8D8DC"
    readonly property color fill:             dark ? "#323236" : "#E5E5EA"

    readonly property color success:          dark ? "#30D158" : "#0F7A2E"
    readonly property color warning:          dark ? "#FF9F0A" : "#B25000"
    readonly property color danger:           dark ? "#FF453A" : "#D70015"
    readonly property color dangerFill:       dark ? "#C7362D" : "#D70015"
    readonly property color dangerText:       dark ? "#FF6961" : "#D70015"

    // ---- Shape ------------------------------------------------------------
    readonly property int radiusSm: 10
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 28      // the expanded island

    // ---- Typography -------------------------------------------------------
    // Picked once at startup from the fonts that are actually installed.
    readonly property var installedFonts: Qt.fontFamilies()
    readonly property string fontFamily:
        installedFonts.indexOf("Inter") >= 0 ? "Inter"
        : installedFonts.indexOf("Noto Sans") >= 0 ? "Noto Sans"
        : "Sans Serif"
    readonly property string monoFamily:
        installedFonts.indexOf("JetBrains Mono") >= 0 ? "JetBrains Mono" : "Monospace"

    readonly property int fsCaption: 11
    readonly property int fsSmall:   12
    readonly property int fsBody:    14
    readonly property int fsTitle:   15
    readonly property int fsHeadline:17

    // ---- Motion -----------------------------------------------------------
    // Reduced motion: sizes snap, only quick fades remain.
    readonly property bool reducedMotion: false
    readonly property real springStiffness: 3.0
    readonly property real springDamping:   0.8
    readonly property int fadeMs: 150
}
