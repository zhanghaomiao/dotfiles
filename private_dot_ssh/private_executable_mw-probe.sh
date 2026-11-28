#!/bin/sh
# 判断能否从物理网卡直连 mw(amax, 10.205.1.11)。
# 结果缓存 60 秒，避免每次 ssh 都探测。
# 退出码 0 = 可以直连（走 en0）；非 0 = 直连不可用（回落到 WireGuard）。
CACHE="${TMPDIR:-/tmp}/ssh-mw-direct.$(id -u)"
TTL=300
now=$(date +%s)

if [ -r "$CACHE" ]; then
    ts=$(awk 'NR==1{print $1}' "$CACHE" 2>/dev/null)
    val=$(awk 'NR==1{print $2}' "$CACHE" 2>/dev/null)
    if [ -n "$ts" ] && [ $((now - ts)) -lt "$TTL" ] && [ -n "$val" ]; then
        [ "$val" = "1" ] && exit 0
        exit 1
    fi
fi

if ping -c 1 -W 300 -t 1 -b en0 10.205.1.11 >/dev/null 2>&1; then
    printf '%s 1\n' "$now" > "$CACHE"
    exit 0
fi

printf '%s 0\n' "$now" > "$CACHE"
exit 1
