// Theme.qml  -  GENERATED FILE. Do not edit by hand.
// Source: ~/.config/apple-theme/tokens.json
// Apply:  ~/.config/apple-theme/apply.sh
//
// One object, one palette: every surface, text colour, radius, text size and
// spring in the island comes from here, so the shell cannot drift from the
// rest of the desktop (GTK, foot, Zed, Neovim and btop read the same tokens).
//
// Design: Skyglass — Azure Reverie. Midnight surfaces and cobalt-sky accents in the
// content layer), cloud-white text and semantic colour names, Inter for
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
    readonly property color background:       dark ? "#050A18" : "#EFF5FF"
    readonly property color surface:          dark ? "#0A1020" : "#FFFFFF"
    readonly property color surfaceAlt:       dark ? "#111B30" : "#E6EFFB"
    readonly property color surfaceRaised:    dark ? "#1C1C1E" : "#FFFFFF"

    readonly property color textPrimary:      dark ? "#F7FAFF" : "#12203A"
    readonly property color textSecondary:    dark ? "#A7B8D2" : "#5B6F8D"
    readonly property color textTertiary:     dark ? "#6F84A3" : "#8A9BB5"

    readonly property color accent:           dark ? "#8AB4FF" : "#356FE2"
    readonly property color accentFill:       dark ? "#7CA8FF" : "#356FE2"
    readonly property color accentHover:      dark ? "#6E99F3" : "#2459C7"
    readonly property color accentText:       dark ? "#F7FAFF" : "#FFFFFF"
    readonly property color accentReadable:   dark ? "#A8CAFF" : "#2459C7"

    readonly property color border:           dark ? "#263653" : "#C2D1E8"
    readonly property color separator:        dark ? "#1D2B44" : "#D8E3F2"
    readonly property color fill:             dark ? "#18263D" : "#E2EAF6"

    readonly property color success:          dark ? "#70DEC4" : "#167C66"
    readonly property color warning:          dark ? "#FFD27A" : "#995A00"
    readonly property color danger:           dark ? "#FF7389" : "#B52D4E"
    readonly property color dangerFill:       dark ? "#B73B55" : "#B52D4E"
    readonly property color dangerText:       dark ? "#FF9BAA" : "#B52D4E"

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
    property bool reducedMotion: false
    readonly property real springStiffness: 3.0
    readonly property real springDamping:   0.8
    readonly property int fadeMs: 150
}
