#!/bin/sh
sleep 1
networkctl status wlan0 2>/dev/null | grep -q 'State: routable' || exit 0
if timeout 3 resolvectl query google.com >/dev/null 2>&1; then
    exit 0
fi
systemctl restart systemd-resolved
