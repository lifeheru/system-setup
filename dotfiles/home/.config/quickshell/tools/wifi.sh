#!/bin/sh
# wifi.sh  -  Wi-Fi helper for the island (uses NetworkManager's nmcli).
#
#   wifi.sh state                 -> enabled | disabled | unavailable
#   wifi.sh list                  -> one network per line, TAB-separated:
#                                    in-use  ssid  signal  security  saved
#   wifi.sh scan                  -> look for networks again, then `list`
#   wifi.sh power on|off          -> switch the Wi-Fi radio
#   wifi.sh connect "<ssid>"      -> connect (password, if needed, in $WIFI_PASSWORD)
#   wifi.sh disconnect            -> disconnect the Wi-Fi device
#   wifi.sh forget "<ssid>"       -> delete the saved network
#
# `connect` prints "ok" or "error: <reason>". The password is passed in an
# environment variable (never typed on a command line you can see in `ps`
# until the very last step, where nmcli itself requires it).
#
# Needs:  NetworkManager (nmcli).

command -v nmcli >/dev/null 2>&1 || { echo "unavailable"; exit 127; }

# nmcli's "terse" output separates fields with ":" and writes a ":" or "\"
# INSIDE a name as "\:" or "\\". This awk function splits one line the right
# way and un-escapes it; fields come back in f[1], f[2], ...
AWK_SPLIT='
function split_terse(line, f,    i, c, n, cur) {
    n = 1; cur = ""
    for (i = 1; i <= length(line); i++) {
        c = substr(line, i, 1)
        if (c == "\\") { i++; cur = cur substr(line, i, 1) }
        else if (c == ":") { f[n++] = cur; cur = "" }
        else cur = cur c
    }
    f[n] = cur
    return n
}'

cmd="$1"; shift

case "$cmd" in
    state)
        radio=$(nmcli radio wifi 2>/dev/null)
        case "$radio" in
            enabled)  echo enabled ;;
            disabled) echo disabled ;;
            *)        echo unavailable ;;
        esac
        ;;

    scan)
        nmcli device wifi rescan >/dev/null 2>&1
        sleep 2
        exec "$0" list
        ;;

    list)
        # Names of networks you have saved before.
        saved=$(nmcli -t -f NAME,TYPE connection show 2>/dev/null \
            | awk "$AWK_SPLIT"' { split_terse($0, f); if (f[2] == "802-11-wireless") print f[1] }')

        nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null \
        | awk -v saved="$saved" "$AWK_SPLIT"'
            BEGIN {
                n = split(saved, s, "\n")
                for (i = 1; i <= n; i++) known[s[i]] = 1
            }
            {
                split_terse($0, f)
                ssid = f[2]
                if (ssid == "") next                       # hidden network: skip
                use = (f[1] == "*") ? 1 : 0
                sig = f[3] + 0
                sec = (f[4] == "" || f[4] == "--") ? "open" : f[4]
                # keep only the strongest entry per name (one network, many access points)
                if (!(ssid in best) || use || sig > best_sig[ssid]) {
                    if (!(ssid in best) || !best_use[ssid]) {
                        best[ssid] = 1; best_sig[ssid] = sig; best_use[ssid] = use
                        line[ssid] = use "\t" ssid "\t" sig "\t" sec "\t" ((ssid in known) ? 1 : 0)
                    }
                }
            }
            END { for (k in line) print best_use[k] "\t" best_sig[k] "\t" line[k] }
        ' | sort -t "$(printf '\t')" -k1,1nr -k2,2nr | cut -f3-
        ;;

    power)
        nmcli radio wifi "$1" >/dev/null 2>&1 && echo ok || echo "error: could not switch Wi-Fi $1"
        ;;

    connect)
        ssid="$1"
        [ -n "$ssid" ] || { echo "error: no network name"; exit 2; }
        if [ -n "$WIFI_PASSWORD" ]; then
            out=$(nmcli device wifi connect "$ssid" password "$WIFI_PASSWORD" 2>&1)
        else
            out=$(nmcli device wifi connect "$ssid" 2>&1)
        fi
        status=$?
        if [ $status -eq 0 ]; then
            echo ok
        else
            # Keep it short and friendly: first line, no "Error:" prefix.
            msg=$(printf '%s' "$out" | head -n 1 | sed 's/^Error: *//')
            case "$msg" in
                *"Secrets were required"*|*"password"*|*"Secrets"*) msg="wrong password, or a password is needed" ;;
                *"No network with SSID"*) msg="network not found (out of range?)" ;;
            esac
            echo "error: $msg"
        fi
        exit $status
        ;;

    disconnect)
        dev=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="wifi" { print $1; exit }')
        [ -n "$dev" ] || { echo "error: no Wi-Fi device"; exit 1; }
        nmcli device disconnect "$dev" >/dev/null 2>&1 && echo ok || echo "error: could not disconnect"
        ;;

    forget)
        [ -n "$1" ] || { echo "error: no network name"; exit 2; }
        nmcli connection delete id "$1" >/dev/null 2>&1 && echo ok || echo "error: nothing saved with that name"
        ;;

    *)
        echo "usage: wifi.sh state|list|scan|power on|off|connect <ssid>|disconnect|forget <ssid>" >&2
        exit 2
        ;;
esac
