#!/usr/bin/env bash
# Linux-wide counters. This works on both cgroup v1 WSL and cgroup v2.
set -eu
cd "$(dirname "$0")/../../rattle/rattle"
interval=${INTERVAL:-60}
sample_cpu() {
    awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8+$9, $5+$6; exit}' /proc/stat
}
read -r last idle < <(sample_cpu)
printf 'time\tcpu_pct\tused_KiB\tavailable_KiB\tswap_used_KiB\tfree_disk_KiB\toom_kill\tstage1_modules\tstage_files\n'
while :; do
    read -r now rest < <(sample_cpu)
    busy=$(awk -v ticks="$((now-last))" -v idle="$((rest-idle))" 'BEGIN {if(ticks) printf "%.1f",100*(ticks-idle)/ticks; else print "-"}')
    last=$now idle=$rest
    mem=$(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} /^SwapTotal:/{s=$2} /^SwapFree:/{f=$2} END {printf "%d\t%d\t%d",t-a,a,s-f}' /proc/meminfo)
    disk=$(df -Pk . | awk 'END {print $4}')
    oom=$(awk '$1=="oom_kill"{print $2}' /proc/vmstat)
    modules=$(find build/stage1/bootstrap.work/src -name '*.antt' -type f 2>/dev/null | wc -l)
    files=$(find build/stage{1..5} -maxdepth 1 -type f 2>/dev/null | wc -l)
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date -Is)" "$busy" "$mem" "$disk" "${oom:-unknown}" "$modules" "$files"
    [[ $interval != 0 ]] || break
    sleep "$interval"
done
