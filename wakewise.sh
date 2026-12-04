# WakeWise: A Proof-of-Wake Alarm System
# OS concepts demonstrated:
# - Background processes (&) and PIDs ($$, $!)
# - Inter-process communication using signals (kill, SIGUSR1, trap)
# - Signal handling (ignoring SIGINT / Ctrl+C while ringing)

ALARM_FILE="alarms.txt"
MAIN_PID=$$
: > "$ALARM_FILE"

RED=$'\e[31m'
GREEN=$'\e[32m'
CYAN=$'\e[36m'
BOLD=$'\e[1m'
RESET=$'\e[0m'

info()    { echo "  ${CYAN}[INFO]${RESET}  $1"; }
success() { echo "  ${GREEN}[ OK ]${RESET}  $1"; }
failure() { echo "  ${RED}[FAIL]${RESET}  $1"; }
divider() { echo "  ----------------------------------------"; }

show_menu() {
    echo ""
    echo "  ${BOLD}========================================${RESET}"
    echo "  ${BOLD}            W A K E W I S E${RESET}"
    echo "       Don't just wake up. Prove it."
    echo "  ${BOLD}========================================${RESET}"
    echo "     [1]  Set Alarm"
    echo "     [2]  View Alarms"
    echo "     [3]  Cancel Alarm"
    echo "     [4]  Test Sound"
    echo "     [5]  Exit"
    divider
}

play_sound() {
    if command -v powershell.exe >/dev/null 2>&1; then
        powershell.exe -c "[console]::beep(1000,500)"
    elif command -v paplay >/dev/null 2>&1 && [ -f /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga ]; then
        paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga
    else
        echo "  *** BEEP BEEP ***"
        printf '\a'
        sleep 1
    fi
}

#play_sound() {
  #  powershell.exe -c "[console]::beep(1000,500)"}

keep_ringing() {
    while true; do
        play_sound
    done
}

# Runs in background and sends SIGUSR1 to main process when alarm time arrives
alarm_process() {
    alarm_time="$1"

    while [ "$(date +%H:%M)" != "$alarm_time" ]; do
        sleep 5
    done

    kill -USR1 "$MAIN_PID"
}

# Signal handler for SIGUSR1
ring_alarm() {
    trap '' INT

    echo ""
    echo "  ${RED}${BOLD}****************************************${RESET}"
    echo "  ${RED}${BOLD}*      ALARM!  TIME TO WAKE UP!        *${RESET}"
    echo "  ${RED}${BOLD}****************************************${RESET}"
    echo ""

    sed -i "/^$(date +%H:%M) /d" "$ALARM_FILE"

    keep_ringing &
    SOUND_PID=$!

    while true; do
        a=$((RANDOM % 90 + 10))
        b=$((RANDOM % 90 + 10))
        read -p "  Solve to stop the alarm:  $a + $b = " answer || { sleep 1; continue; }

        if [ "$answer" = "$((a + b))" ]; then
            break
        fi
        failure "Wrong answer! The alarm keeps ringing."
    done

    kill "$SOUND_PID" 2>/dev/null
    wait "$SOUND_PID" 2>/dev/null
    trap - INT

    success "Correct!   Alarm stopped."
    sleep 2
}

trap ring_alarm USR1

set_alarm() {
    read -p "  Enter alarm time (HH:MM, 24-hour): " alarm_time

    if [[ ! $alarm_time =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]]; then
        failure "Invalid time. Example: 06:30"
        return
    fi

    # Start alarm in background and save its PID
    alarm_process "$alarm_time" &
    ALARM_PID=$!
    echo "$alarm_time $ALARM_PID" >> "$ALARM_FILE"

    success "Alarm set for $alarm_time  (PID: $ALARM_PID)"
}

view_alarms() {
    if [ ! -s "$ALARM_FILE" ]; then
        info "No alarms set."
        return
    fi

    echo "   ${BOLD}No.   Time     PID${RESET}"
    echo "   -------------------------"
    count=1
    while read -r alarm_time pid; do
        printf "   %-5s %-8s %s\n" "$count" "$alarm_time" "$pid"
        count=$((count + 1))
    done < "$ALARM_FILE"
}

cancel_alarm() {
    if [ ! -s "$ALARM_FILE" ]; then
        info "No alarms to cancel."
        return
    fi

    view_alarms
    echo ""
    read -p "  Enter the PID to cancel: " cancel_pid

    if grep -q " $cancel_pid$" "$ALARM_FILE"; then
        kill "$cancel_pid" 2>/dev/null
        sed -i "/ $cancel_pid$/d" "$ALARM_FILE"
        success "Alarm cancelled."
    else
        failure "No alarm with that PID."
    fi
}

stop_all_alarms() {
    for pid in $(cut -d' ' -f2 "$ALARM_FILE"); do
        kill "$pid" 2>/dev/null
    done
}

while true; do
    show_menu
    read -p "  Choose an option [1-5]: " choice || continue
    echo ""

    case $choice in
        1) set_alarm ;;
        2) view_alarms ;;
        3) cancel_alarm ;;
        4) play_sound ;;
        5) stop_all_alarms
           success "All alarms stopped. Yee...you woke up! Have a great day! Goodbye!"
           echo ""
           exit 0 ;;
        *) failure "Invalid option. Choose 1 to 5." ;;
    esac
done
