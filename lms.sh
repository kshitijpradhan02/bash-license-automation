#!/usr/bin/bash
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export TERM="${TERM:-xterm-256color}"
export PATH="$PATH:/home/admin/cadence/Installs/IC251/tools.lnx86/bin/lmstat"
export LM_LICENSE_FILE="5280@192.168.29.234"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
FEATURE_AWK="$SCRIPT_DIR/features.awk"
LIS_AWK="$SCRIPT_DIR/lis_system.awk"

LIC_FILE="/home/admin/Documents/Kshitij_DV-11/Kshitij_DV11/License.dat.bk_18april2026"
LOG_FILE="/home/admin/Documents/Kshitij_DV-11/Kshitij_DV11/debug.log"
stty -echoctl
trap 'stty echoctl' EXIT

RED=$'\033[1;31m'
GREEN=$'\033[1;32m'
YELLOW=$'\033[1;33m'
CYAN=$'\033[1;36m'
BOLD=$'\033[1m'
DIM=$'\033[2m'
RESET=$'\033[0m'
TICK="[OK]"
CROSS="[ERR]"
WARN="[WARN]"
ARROW=">"

check_file() {
    local f=$1
    [ ! -e "$f" ] && { echo -e "${RED}${CROSS} '$f' not found${RESET}"; return 1; }
    [ ! -r "$f" ] && { echo -e "${RED}${CROSS} '$f' not readable${RESET}"; return 1; }
    return 0
}

INTERRUPTED=0
CTRL_MODE="RETURN"

handle_ctrlc() {
    echo -ne "\n\033[2K"

    if [ "$CTRL_MODE" = "EXIT" ]; then
        echo -e "${RED}Ctrl+C -> exiting LMS...${RESET}"
        sleep 1
        exit 0
    else
        echo -e "${YELLOW}Ctrl+C -> returning to menu...${RESET}"
        sleep 1
        INTERRUPTED=1
    fi
}
trap handle_ctrlc SIGINT

pause_if_needed() {
    if [ "$INTERRUPTED" -eq 1 ]; then
        INTERRUPTED=0
        return
    fi
    read -r -p "Press Enter to continue..."  2>/dev/null
}
show_help_interactive() {
    clear

    echo -e "${CYAN}${BOLD}"
    echo "  ===================================================================="
    echo "                 LMS - License Management System"
    echo "                          Interactive Help"
    echo "  ===================================================================="
    echo -e "${RESET}"

    echo -e "  ${DIM}LMS is a terminal-based license monitoring and analysis tool."
    echo -e "  Inspect availability, filter by expiry/prefix/qty, and track"
    echo -e "  real-time usage via lmstat - all from a single interactive menu.${RESET}"
    echo

    echo -e "${BOLD} MAIN MENU OPTIONS${RESET}"
    echo "--------------------------------------------------------------------"

    printf "  ${GREEN}[1]${RESET} %-20s ${DIM}-> %s${RESET}\n" "List Features"     "View full license inventory"
    printf "  ${GREEN}[2]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Search Feature"    "Regex / partial feature search"
    printf "  ${GREEN}[3]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Quantity Filter"   "Show licenses with qty >= value"
    printf "  ${GREEN}[4]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Expiry Filter"     "Filter licenses by expiry"
    printf "  ${GREEN}[5]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Prefix Filter"     "Group by common prefix"
    printf "  ${YELLOW}[6]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Active Licenses"   "Parse debug.log activity"
    printf "  ${YELLOW}[7]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Live Server Usage" "Real-time lmstat usage"
    printf "  ${GREEN}[8]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Help"              "Display this guide"
    printf "  ${GREEN}[9]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Toggle Ctrl+C"     "RETURN/EXIT mode"
    printf "  ${RED}[0]${RESET} %-20s ${DIM}-> %s${RESET}\n" "Exit"              "Close LMS"

    echo
    echo -e "${BOLD} EXPIRY INPUT FORMATS${RESET}"
    echo "--------------------------------------------------------------------"

    printf "  %-25s ${DIM}-> %s${RESET}\n" "0"                        "Expired licenses only"
    printf "  %-25s ${DIM}-> %s${RESET}\n" "30"                       "Next 30 days"
    printf "  %-25s ${DIM}-> %s${RESET}\n" "-10-30"                   "Past 10 days to next 30 days"
    printf "  %-25s ${DIM}-> %s${RESET}\n" "-365-365"                 "Full +/- 1 year range"
    printf "  %-25s ${DIM}-> %s${RESET}\n" "2025-01-01 2025-12-31"   "Exact date range"

    echo
    echo -e "${BOLD} LIVE TRACKING [7]${RESET}"
    echo "--------------------------------------------------------------------"

    echo -e "  ${DIM}* Runs lmstat against configured license server${RESET}"
    echo -e "  ${DIM}* Shows Total / Used / Free counts${RESET}"
    echo -e "  ${DIM}* Displays User@Host and checkout time${RESET}"
    echo -e "  ${DIM}* Supports feature regex and hostname filter${RESET}"
    echo -e "  ${DIM}* [R] Refresh  [S] New Search  [Q] Back${RESET}"

    echo
    echo -e "${BOLD} LESS COMMAND USAGE${RESET}"
    echo "--------------------------------------------------------------------"

    echo -e "${DIM}* Arrow Up / k      -> Scroll up${RESET}"
    echo -e "${DIM}* Arrow Down / j    -> Scroll down${RESET}"
    echo -e "${DIM}* Space             -> Next page${RESET}"
    echo -e "${DIM}* b                 -> Previous page${RESET}"
    echo -e "${DIM}* /pattern          -> Search text${RESET}"
    echo -e "${DIM}* n                 -> Next match${RESET}"
    echo -e "${DIM}* N                 -> Previous match${RESET}"
    echo -e "${DIM}* g                 -> Go to top${RESET}"
    echo -e "${DIM}* G                 -> Go to bottom${RESET}"
    echo -e "${DIM}* q                 -> Quit less viewer${RESET}"

    echo
    echo -e "${BOLD} TIPS${RESET}"
    echo "--------------------------------------------------------------------"

    echo -e "${DIM}* Use host filter in [7] for system-specific debugging${RESET}"
    echo -e "${DIM}* Regex supports partial names (virt -> virtuoso)${RESET}"
    echo -e "${DIM}* Toggle Ctrl+C mode before long searches${RESET}"

    echo
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "${DIM}Press Enter to return to menu...${RESET}"
}



show_help_terminal() {
    echo -e "${CYAN}${BOLD}"
    echo "===================================================================="
    echo "                 LMS - License Management System"
    echo "                        Command Line Help"
    echo "===================================================================="
    echo -e "${RESET}"

    section() {
        echo -e "${BOLD}$1${RESET}"
    }

    option_row() {
        printf "  ${GREEN}%-18s${RESET} %s\n" "$1" "$2"
    }

    example_row() {
        printf "  ${YELLOW}%-28s${RESET} %s\n" "$1" "$2"
    }

    note_row() {
        printf "  ${DIM}  %-24s${RESET} %s\n" "$1" "$2"
    }

    section "OVERVIEW"
    echo -e "${DIM}LMS is a command-line license monitoring and analysis utility.${RESET}"
    echo -e "${DIM}It processes license files and debug logs for listing, searching,${RESET}"
    echo -e "${DIM}filtering, expiry tracking, and live usage analysis.${RESET}"
    echo

    section "USAGE"
    echo -e "  ${YELLOW}$0${RESET} ${DIM}[OPTION] [ARG]${RESET}"
    echo

    section "CORE OPTIONS"
    option_row "-l"           "List all available license features"
    option_row "-s <regex>"   "Search features using regex pattern"
    option_row "-q <n>"       "Find licenses with minimum quantity"
    option_row "-e <expr>"    "Filter licenses by expiry range"
    option_row "-p <prefix>"  "Filter licenses using prefix"
    option_row "-a"           "Show active licenses from debug.log"
    option_row "-L <feature>" "Show live license activity by feature"
    option_row "-H <host>"    "Show live activity for a host"
    option_row "-h"           "Display this help page"
    echo

    section "COMMON USE CASES"
    example_row "$0 -l"           "View all license features"
    example_row "$0 -s virtuoso"  "Search features using regex"
    example_row "$0 -q 10"        "Find licenses with qty >= 10"
    example_row "$0 -e 300"       "Licenses expiring in next 300 days"
    example_row "$0 -e -300-300"  "Licenses within custom day range"
    example_row "$0 -a"            "Find menu options  for log file operations"     
    example_row "$0 -p X"         "Find licenses starting with X"
    example_row "$0 -L ^X"        "Live server usage for feature X"
    example_row "$0 -H pine-1"    "Live server usage for pine-1"
    echo

    section "EXPIRY INPUT FORMAT"
    note_row "300"                     "Next 300 days"
    note_row "-300-300"                "Custom day range"
    note_row "YYYY-MM-DD YYYY-MM-DD"   "Specific date range"
    echo

    section "LESS COMMANDS"
    note_row "Arrow Up / k"    "Scroll up"
    note_row "Arrow Down / j"  "Scroll down"
    note_row "Space"           "Next page"
    note_row "b"               "Previous page"
    note_row "/pattern"        "Search text"
    note_row "n"               "Next search match"
    note_row "N"               "Previous search match"
    note_row "g"               "Go to top"
    note_row "G"               "Go to bottom"
    note_row "q"               "Quit less viewer"
    echo

    section "FILE REQUIREMENTS"
    note_row "license.dat" "Required for feature operations"
    note_row "debug.log"   "Required for active license analysis"
    echo

    section "ERROR HANDLING"
    echo -e "${DIM}  - Missing files produce clear error messages${RESET}"
    echo -e "${DIM}  - Invalid input triggers retry or exit${RESET}"
    echo -e "${DIM}  - Incorrect formats are validated${RESET}"
    echo

    section "MODE SEPARATION"
    echo -e "${DIM}  - This is CLI mode help${RESET}"
    echo -e "${DIM}  - Run script without options for interactive mode${RESET}"
    echo

    echo -e "${CYAN}====================================================================${RESET}"
    echo
}


run_live_server() {
    local mode="$1"
    local feat="$2"
    local host_filter="$3"
    local feat_regex=""
    #local -a cmd=("home/admin/cadence/installs/LCUC43/tools.lnx86/bin/lmstat")
    local -a cmd=("/home/admin/cadence/Installs/IC251/tools.lnx86/bin/lmstat")
    if [[ "$mode" == "feature" ]]; then
        if [[ -z "$feat" ]]; then
            echo -e "${RED}${CROSS} Feature required${RESET}"
            return 1
        fi
        cmd+=("-f" "$feat" "-c" "$LM_LICENSE_FILE")
    elif [[ "$mode" == "regex" ]]; then
        feat_regex="$feat"
        cmd+=("-a" "-c" "$LM_LICENSE_FILE")
    else
        cmd+=("-a" "-c" "$LM_LICENSE_FILE")
    fi

    local output rc
    output=$("${cmd[@]}" 2>&1)
    rc=$?

    if [[ $rc -ne 0 ]]; then
        echo -e "${RED}${CROSS} lmstat failed (exit $rc)${RESET}"
        if echo "$output" | grep -qi "cannot connect"; then
            echo -e "${RED}  server unreachable${RESET}"
            return 1
        fi
        if echo "$output" | grep -qi "No such feature"; then
            echo -e "${YELLOW}${WARN} feature not found${RESET}"
            return 1
        fi
        echo "$output"
        return 1
    fi

    echo "$output" | awk -v host_filter="$host_filter" -v feat_regex="$feat_regex" '
    BEGIN {
    IGNORECASE=1
        RED     = "\033[1;31m"
        GREEN   = "\033[1;32m"
        YELLOW  = "\033[1;33m"
        CYAN    = "\033[1;36m"
        MAGENTA = "\033[1;35m"
        BOLD    = "\033[1m"
        DIM     = "\033[2m"
        RESET   = "\033[0m"

        printf "%s%-31s %-5s %-5s %-5s %-11s %-22s %-20s%s\n", \
               BOLD, "Feature", "Total", "Used", "Free", "Status", "User@Host", "Start", RESET
        print DIM \
              "--------------------------------------------------------------------------------"\
              "--------------------" RESET

        rows    = 0
        skipped = 0
        feature = ""
        total   = 0
        in_use  = 0
    }

    /^Users of/ {
        feature = gensub(/^Users of ([^:]+):.*/, "\\1", "g", $0)

        if (match($0, /Total of ([0-9]+) license[s]? issued/, a))
            total = a[1] + 0
        else
            total = 0

        if (match($0, /Total of ([0-9]+) license[s]? in use/, a))
            in_use = a[1] + 0
        else
            in_use = 0

   
        if (feat_regex != "" && feature !~ feat_regex) {
            feature = ""
            next
        }

       
        if (in_use == 0) {
            feature = ""
        }
        next
    }

    /start/ && feature != "" {
        temp_line = $0
        gsub(/^[ \t]+/, "", temp_line)

        user = $1
        host = $2

        if (user ~ /^"/)                                              next
        if (user ~ /vendor|lmstat|Flexible|Copyright|FLEXnet|cdslmd/) next
        if (host ~ /^v[0-9]/ || host ~ /,/ || host ~ /:/)             next
        if (temp_line ~ /vendor_string|floating|USER_BASED|HOSTID/)    next

temp_line=$0
user_num=1

if(match(temp_line, /, *([0-9]+) license[s]?/, arr)){
    user_num=arr[1]
}


start="?"
if(match(temp_line,
    /start[[:space:]]+([A-Za-z]{3}[[:space:]]+[0-9]{1,2}\/[0-9]{1,2}[[:space:]]+[0-9]{1,2}:[0-9]{2})/,
    s)){
    start=s[1]
}

        sub(/@.*/, "", host)

        

        if (host_filter != "" && \
            index(tolower(host), tolower(host_filter)) ==0 )  {
            skipped++
            next
        }

        free = total - in_use

        if (total == in_use && total > 0) {
            color  = RED
            status = "Full!"
        } else {
            color  = YELLOW
            status = "Active"
        }

        printf "%s%-31s%s %s%-5d %-5d %-5d %-11s%s %s%-22s%s %-20s\n", \
               BOLD, feature, RESET, \
               color, total, in_use, free, status, RESET, \
               MAGENTA, user"@"host, RESET, \
               start
        rows++
    }

    END {
        print DIM \
              "--------------------------------------------------------------------------------"\
              "--------------------" RESET
        if (host_filter != "")
            printf "%s%d row(s)%s  %s%d filtered%s\n", \
                   GREEN, rows, RESET, DIM, skipped, RESET
        else
            printf "%s%d row(s)%s\n", GREEN, rows, RESET
    }'
}

CLI_FEAT=""
CLI_HOST=""

while getopts "ls:q:e:p:aL:H:h" opt; do
    case $opt in
        l)
            check_file "$LIC_FILE" || exit 1
            awk -v mode=list -f "$FEATURE_AWK" "$LIC_FILE" | less -R
            exit 0 ;;
        s)
            check_file "$LIC_FILE" || exit 1
            awk -v mode=search -v pattern="$OPTARG" -f "$FEATURE_AWK" "$LIC_FILE" | less -R
            exit 0 ;;
        q)
            check_file "$LIC_FILE" || exit 1
            awk -v mode=qty -v min="$OPTARG" -f "$FEATURE_AWK" "$LIC_FILE" | less -R
            exit 0 ;;
        
    e)
    check_file "$LIC_FILE" || exit 1

    input="$OPTARG"

  
    if [ -z "$input" ]; then
        read -r -p "Expiry (0 | N | A-B | YYYY-MM-DD YYYY-MM-DD): " input 
    fi

    input=$(echo "$input" | xargs)


    if [[ "$input" == "0" ]]; then
        awk -v mode=expired_only -f "$FEATURE_AWK" "$LIC_FILE" | less -R

 
    elif [[ "$input" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]]+[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
        read start end <<< "$input"
        start_epoch=$(date -d "$start" +%s)
        end_epoch=$(date -d "$end" +%s)

        awk -v mode=expiry_exact \
            -v start_epoch="$start_epoch" \
            -v end_epoch="$end_epoch" \
            -f "$FEATURE_AWK" "$LIC_FILE" | less -R

       elif [[ "$input" =~ ^[0-9]+$ ]]; then
        awk -v mode=expiry_within -v days="$input" -f "$FEATURE_AWK"  "$LIC_FILE" | less -R
    elif [[ "$input" =~ ^(-?[0-9]+)-([0-9]+)$ ]]; then
        from="${BASH_REMATCH[1]}"
        to="${BASH_REMATCH[2]}"

        awk -v mode=expiry_range -v from="$from" -v to="$to" -f "$FEATURE_AWK" "$LIC_FILE" | less -R

       else
        echo -e "${RED}${CROSS} Invalid format${RESET}"
        exit 1
    fi
    exit 0
    ;;
 p)
       	prefix="$OPTARG"
       	check_file "$LIC_FILE" || exit 1
      awk -v mode=prefix -v prefix="$prefix" -f "$FEATURE_AWK" "$LIC_FILE" | less -R
      exit 0 
            ;;

    a)
          check_file "$LOG_FILE" || {
    pause_if_needed
    continue
}

echo "File Used : $LOG_FILE"

while true; do

    echo -e "\n${CYAN}--- License Activity Monitor (debug.log) ---${RESET}"

    echo -e "  ${GREEN}[1]${RESET} All Activity"
    echo -e "  ${GREEN}[2]${RESET} Unsupported Requests Only"
    echo -e "  ${GREEN}[3]${RESET} System-wise Usage Only"
    echo -e "  ${GREEN}[4]${RESET} Expired Features Only"

    echo

    read -r -p "Select mode: " mode_choice
    [ "$INTERRUPTED" -eq 1 ] && {
        INTERRUPTED=0
        break
    }

    case "$mode_choice" in

        1)
            awk_mode="all"
            ;;

        2)
            awk_mode="unsupported"
            ;;

        3)
            awk_mode="system"
            ;;

        4)
            awk_mode="expired"
            ;;

        *)
            echo -e "${RED}${CROSS} Invalid option${RESET}"
            continue
            ;;
    esac

    feature=""
    input=""

    if [ "$awk_mode" = "expired" ]; then
    feature=""
    input=""
    elif [ "$awk_mode"  != "system" ];then 

        read -r -p "Feature regex (Enter=all): " feature
        [ "$INTERRUPTED" -eq 1 ] && {
            INTERRUPTED=0
            break
        }

        read -r -p "Range MM/DD/YYYY-MM/DD/YYYY (Enter=all): " input
        [ "$INTERRUPTED" -eq 1 ] && {
            INTERRUPTED=0
            break
        }

        input=$(echo "$input" | xargs)
    fi


    while true; do

        echo

        if [ -z "$input" ]; then

            awk \
                -v mode="$awk_mode" \
                -v feature="$feature" \
                -f "$LIS_AWK" "$LOG_FILE" | less -R

        elif [[ "$input" =~ ^(0[1-9]|1[0-2])/(0[1-9]|[12][0-9]|3[01])/[0-9]{4}-(0[1-9]|1[0-2])/(0[1-9]|[12][0-9]|3[01])/[0-9]{4}$ ]]; then

            start=$(echo "$input" | cut -d- -f1)
            end=$(echo "$input" | cut -d- -f2)

            awk \
                -v mode="$awk_mode" \
                -v feature="$feature" \
                -v start_date="$start" \
                -v end_date="$end" \
                -f "$LIS_AWK" "$LOG_FILE" | less -R


        else

            echo -e "${RED}${CROSS} Invalid format${RESET}"
            echo -e "${YELLOW}Use:${RESET} MM/DD/YYYY-MM/DD/YYYY"
            break
        fi

       
        echo
        echo -e "${BOLD}What next?${RESET}"
        echo -e "  ${GREEN}[R]${RESET} Refresh same query"
        echo -e "  ${GREEN}[S]${RESET} New search"
        echo -e "  ${GREEN}[Q]${RESET} Back to menu"

        echo -ne "${CYAN}Choice: ${RESET}"

        read -r -n 1 action
        echo

        [ "$INTERRUPTED" -eq 1 ] && {
            INTERRUPTED=0
            break 2
        }

        case "${action,,}" in

            r)
                continue
                ;;

            s)
                break
                ;;

            q)
                break 2
                ;;

            *)
                echo -e "${RED}${CROSS} Invalid option${RESET}"
                ;;
        esac
    done
done
;;

L) CLI_FEAT="$OPTARG" ;;
        H) CLI_HOST="$OPTARG" ;;
        h)
            show_help_terminal | less -R
            exit 0
	    ;;
  
    *) 
	    echo  -e "${RED}${CROSS} Unknown option. Use -h for help.${RESET}"
            exit 1 ;;
    esac
done
shift $((OPTIND - 1))

    if [[ -n "$CLI_FEAT" || -n "$CLI_HOST" ]]; then
    if [ -z "$CLI_FEAT" ]; then
        run_live_server "all" "" "$CLI_HOST"
    else
        run_live_server "regex" "$CLI_FEAT" "$CLI_HOST"
    fi
    exit 0
fi
LIC_SIZE=$(wc -c <"$LIC_FILE" 2>/dev/null)
LOG_SIZE=$(wc -c < "$LOG_FILE" 2>/dev/null)


while true; do
    INTERRUPTED=0
    clear

echo -e "${CYAN}${BOLD}"
separator="\e[1;36m====================================================================\e[0m"
reset="\e[0m"

echo -e "$separator"

echo -e "\e[1;38;5;45m"
echo "        __    __  ___   _____ "
echo "       / /   /  |/  /  / ___/"
echo "      / /   / /|_/ /   \__ \ "
echo "     / /___/ /  / /   ___/ / "
echo "    /_____/_/  /_/   /____/  "
echo -e "${reset}"

echo -e "\e[1;32m  License Management System${reset}"

echo -e "$separator"
echo -e "\e[1;36m License File : ${reset}\e[1;32mLicense.dat${reset}"
echo -e "\e[1;36m License Size : ${reset}\e[1;32m${LIC_SIZE} bytes${reset}"
echo -e "\e[1;36m Log File     : ${reset}\e[1;32mDebug.log${reset}"
echo -e "\e[1;36m Log Size     : ${reset}\e[1;32m${LOG_SIZE} bytes${reset}"
echo -e "$separator"   
echo -e "${RESET}"
echo -e "${CYAN}License File Path : ${RESET} ${GREEN}${LIC_FILE} "
echo -e "${CYAN}Log File Path: ${RESET} ${GREEN}${LOG_FILE} "
 
echo -e "${RESET}"

  echo -e "${BOLD} License Operations${RESET}"
echo -e "  ${GREEN}[1]${RESET} List all features        ${DIM}->View complete license inventory${RESET}"
echo -e "  ${GREEN}[2]${RESET} Search feature          ${DIM}-> Regex-based search${RESET}"
echo -e "  ${GREEN}[3]${RESET} Quantity filter         ${DIM}->Find licenses with min qty${RESET}"
echo -e "  ${GREEN}[4]${RESET} Expiry filter           ${DIM}->Filter by time range${RESET}"
echo -e "  ${GREEN}[5]${RESET} Prefix filter           ${DIM}->Group similar licenses${RESET}"

echo
echo -e "${BOLD} Monitoring${RESET}"
echo -e "  ${GREEN}[6]${RESET} Active licenses         ${DIM}->From debug.log${RESET}"
echo -e "  ${GREEN}[7]${RESET} Live server usage       ${DIM}->Real-time lmstat${RESET}"

echo
echo -e "${BOLD} Utilities${RESET}"
echo -e "  ${GREEN}[8]${RESET} Help & Guide           ${DIM}->Detailed usage help${RESET}"
echo -e "  ${GREEN}[9]${RESET} Toggle Ctrl+C           ${DIM}-> Switch RETURN/EXIT${RESET}"
echo -e "  ${RED}[0]${RESET} Exit                    ${DIM}-> Close application${RESET}"

echo

    REPLY=""
  echo -ne "${CYAN}${BOLD}-> Select an option:${RESET} "
read -r REPLY  
    if [ "$INTERRUPTED" -eq 1 ]; then
        INTERRUPTED=0
        continue
    fi

    echo
    case "$REPLY" in
        1)
            check_file "$LIC_FILE" && \
            awk -v mode=list -f "$FEATURE_AWK" "$LIC_FILE" | less -R
            ;;
        2)
            read -r -p "Regex: " pat 
            [ "$INTERRUPTED" -eq 1 ] && { INTERRUPTED=0; continue; }
            check_file "$LIC_FILE" && \
            awk -v mode=search -v pattern="$pat" -f "$FEATURE_AWK" "$LIC_FILE" | less -R
            ;;
        3)
            read -r -p "Min qty: " min 
            [ "$INTERRUPTED" -eq 1 ] && { INTERRUPTED=0; continue; }
            check_file "$LIC_FILE" && \
            awk -v mode=qty -v min="$min" -f "$FEATURE_AWK" "$LIC_FILE" | less -R
            ;;
4)
    check_file "$FEATURE_AWK" || exit 1
    check_file "$LIS_AWK" || exit 1 
    echo -e "\n${CYAN}--- Expiry Filter ---${RESET}"
    echo "Examples:"
    echo "  0                    → expired only by today "
    echo "  30                   → next 30 days"
    echo "  -10-30               → past 10 + next 30 days"
    echo "  2024-01-01 2024-12-31 → exact date range entered by user "
    echo
    read -r -p "Expiry (0 | N | A-B | YYYY-MM-DD YYYY-MM-DD): " input   
    [ "${INTERRUPTED:-0}" -eq 1 ] && { INTERRUPTED=0; continue; }                 

    input=$(echo "$input" | xargs)


    if [[ "$input" == "0" ]]; then
        check_file "$LIC_FILE" && \
        awk -v mode=expired_only -f "$FEATURE_AWK" "$LIC_FILE" | less -R

  
    elif [[ "$input" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]]+[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then  
        read start end <<< "$input"                   
        start_epoch=$(date -d "$start" +%s)
        end_epoch=$(date -d "$end" +%s)               
        check_file "$LIC_FILE" && \
      awk -v mode=expiry_exact -v start_epoch="$start_epoch" -v end_epoch="$end_epoch" -f "$FEATURE_AWK" "$LIC_FILE" | less -R
  
    elif [[ "$input" =~ ^[0-9]+$ ]]; then             
        check_file "$LIC_FILE" && \
        awk -v mode=expiry_within -v days="$input" -f "$FEATURE_AWK" "$LIC_FILE" | less -R

 
    elif [[ "$input" =~ ^(-?[0-9]+)-([0-9]+)$ ]]; then
        from="${BASH_REMATCH[1]}"
        to="${BASH_REMATCH[2]}"
        check_file "$LIC_FILE" && \
        awk -v mode=expiry_range -v from="$from" -v to="$to" -f "$FEATURE_AWK" "$LIC_FILE" | less -R

   
    else
        echo -e "${RED}${CROSS} Invalid format${RESET}"
    fi
    ;;
5)
            read -r -p "Prefix: " pre 
            [ "$INTERRUPTED" -eq 1 ] && { INTERRUPTED=0; continue; }
            check_file "$LIC_FILE" && \
            awk -v mode=prefix -v prefix="$pre" -f "$FEATURE_AWK" "$LIC_FILE" | less -R
            ;;
        6)
    check_file "$LOG_FILE" || {
    pause_if_needed
    continue
}

echo "File Used : $LOG_FILE"

while true; do

    echo -e "\n${CYAN}--- License Activity Monitor (debug.log) ---${RESET}"

    echo -e "  ${GREEN}[1]${RESET} All Activity"
    echo -e "  ${GREEN}[2]${RESET} Unsupported Requests Only"
    echo -e "  ${GREEN}[3]${RESET} System-wise Usage Only"
    echo -e "  ${GREEN}[4]${RESET} Expired Features Only"

    echo

    read -r -p "Select mode: " mode_choice
    [ "$INTERRUPTED" -eq 1 ] && {
        INTERRUPTED=0
        break
    }

    case "$mode_choice" in

        1)
            awk_mode="all"
            ;;

        2)
            awk_mode="unsupported"
            ;;

        3)
            awk_mode="system"
            ;;

        4)
            awk_mode="expired"
            ;;

        *)
            echo -e "${RED}${CROSS} Invalid option${RESET}"
            continue
            ;;
    esac

    feature=""
    input=""

    if [ "$awk_mode" = "expired" ]; then
    feature=""
    input=""
    elif [ "$awk_mode"  != "system" ];then 

        read -r -p "Feature regex (Enter=all): " feature
        [ "$INTERRUPTED" -eq 1 ] && {
            INTERRUPTED=0
            break
        }

        read -r -p "Range MM/DD/YYYY-MM/DD/YYYY (Enter=all): " input
        [ "$INTERRUPTED" -eq 1 ] && {
            INTERRUPTED=0
            break
        }

        input=$(echo "$input" | xargs)
    fi


    while true; do

        echo

        if [ -z "$input" ]; then

            awk \
                -v mode="$awk_mode" \
                -v feature="$feature" \
                -f "$LIS_AWK" "$LOG_FILE" | less -R

        elif [[ "$input" =~ ^(0[1-9]|1[0-2])/(0[1-9]|[12][0-9]|3[01])/[0-9]{4}-(0[1-9]|1[0-2])/(0[1-9]|[12][0-9]|3[01])/[0-9]{4}$ ]]; then

            start=$(echo "$input" | cut -d- -f1)
            end=$(echo "$input" | cut -d- -f2)

            awk \
                -v mode="$awk_mode" \
                -v feature="$feature" \
                -v start_date="$start" \
                -v end_date="$end" \
                -f "$LIS_AWK" "$LOG_FILE" | less -R


        else

            echo -e "${RED}${CROSS} Invalid format${RESET}"
            echo -e "${YELLOW}Use:${RESET} MM/DD/YYYY-MM/DD/YYYY"
            break
        fi

       
        echo
        echo -e "${BOLD}What next?${RESET}"
        echo -e "  ${GREEN}[R]${RESET} Refresh same query"
        echo -e "  ${GREEN}[S]${RESET} New search"
        echo -e "  ${GREEN}[Q]${RESET} Back to menu"

        echo -ne "${CYAN}Choice: ${RESET}"

        read -r -n 1 action
        echo

        [ "$INTERRUPTED" -eq 1 ] && {
            INTERRUPTED=0
            break 2
        }

        case "${action,,}" in

            r)
                continue
                ;;

            s)
                break
                ;;

            q)
                break 2
                ;;

            *)
                echo -e "${RED}${CROSS} Invalid option${RESET}"
                ;;
        esac
    done
done
;;
	
	7)
            while true; do
                echo -e "\n${CYAN}--- Live Server Usage ---${RESET}"
                read -r -p "Feature regex (Enter=all): " lm_feat 
                [ "$INTERRUPTED" -eq 1 ] && { INTERRUPTED=0; break; }

                read -r -p "Host filter   (Enter=all): " lm_host 
                [ "$INTERRUPTED" -eq 1 ] && { INTERRUPTED=0; break; }

                while true; do
                    echo
                    if [ -z "$lm_feat" ]; then
                        run_live_server "all" "" "$lm_host"
                    else
                        run_live_server "regex" "$lm_feat" "$lm_host"
                    fi

                    echo
                    echo -e "${BOLD}What next?${RESET}"
                    echo -e "  ${GREEN}[R]${RESET} Refresh same query"
                    echo -e "  ${GREEN}[S]${RESET} New search"
                    echo -e "  ${GREEN}[Q]${RESET} Back to menu"
                    echo -ne "${CYAN}Choice: ${RESET}"
                    read -r -n 1 action 
                    echo
                    [ "$INTERRUPTED" -eq 1 ] && { INTERRUPTED=0; break 2; }

                    case "${action,,}" in
                        r) continue ;;        
                        s) break ;;   
                         q) break 2;;         
                        *) echo "Invalid Option";;
                    esac
                done
            done
            ;;
         
      8)
            show_help_interactive | less -R 
            ;;
        9)
            if [ "$CTRL_MODE" = "RETURN" ]; then
        CTRL_MODE="EXIT"
        echo -e "${CYAN}Ctrl+C will now EXIT script${RESET}"
    else
        CTRL_MODE="RETURN"
        echo -e "${CYAN}Ctrl+C will now RETURN to menu${RESET}"
    fi
    sleep 1
    continue;
    ;;
        0)
            exit 0
            ;;
        *)
            echo -e "${RED}${CROSS} Invalid choice${RESET}"
            ;;
    esac

    pause_if_needed
done
