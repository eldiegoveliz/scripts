#!/usr/bin/env bash
# Aggressive fan curve for ThinkPad X260 (needs thinkpad_acpi fan_control=1, run as root).
# Ctrl+C restores firmware "auto" control.
FAN=/proc/acpi/ibm/fan
HYST=4   # °C the temp must fall below a step's threshold before leaving that step

# curve: level LEVEL[i] kicks in at STEP_T[i] °C (ascending)
STEP_T=(0 40 47 53 58 63 70)
LEVEL=(0 2 3 4 5 7 disengaged)

trap 'echo "level auto" > $FAN; echo; echo "fan back to auto"; exit' INT TERM EXIT
if [[ $(cat /sys/module/thinkpad_acpi/parameters/fan_control) != Y ]]; then
  echo "thinkpad_acpi loaded without fan_control=1: cannot control fan (check initramfs/modprobe.d)" >&2
  trap - EXIT; exit 1
fi
for h in /sys/class/hwmon/hwmon*; do [[ $(cat $h/name) == coretemp ]] && CPU=$h/temp1_input; done
cur=-1
while :; do
  t=$(( $(cat $CPU) / 1000 ))   # CPU package temp
  # going up: highest step whose threshold is reached
  want=0
  for i in "${!STEP_T[@]}"; do (( t >= STEP_T[i] )) && want=$i; done
  # going down: keep any step down to which t is still within HYST of its threshold
  if (( cur >= 0 && want < cur )); then
    for (( i = want + 1; i <= cur; i++ )); do (( t >= STEP_T[i] - HYST )) && want=$i; done
  fi
  if (( want != cur )); then
    echo "level ${LEVEL[want]}" > $FAN; cur=$want
    printf '%s  %s°C -> level %s\n' "$(date +%T)" "$t" "${LEVEL[want]}"
  fi
  echo "watchdog 10" > $FAN   # firmware takes over if this script dies
  sleep 2
done
