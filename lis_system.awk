#!/usr/bin/awk -f
function to_num(dstr,   a, y) {

    split(dstr, a, "/")

    y = a[3] + 0

    if (y < 100) {
        if (y < 50)
            y += 2000
        else
            y += 1900
    }

    return y * 10000 + a[1] * 100 + a[2]
}



BEGIN {

    IGNORECASE = 1

    RED    = "\033[1;31m"
    GREEN  = "\033[1;32m"
    YELLOW = "\033[1;33m"
    BLUE   = "\033[1;34m"
    CYAN   = "\033[1;36m"
    BOLD   = "\033[1m"
    RESET  = "\033[0m"

    current_date = ""
    ts_date = ""

    event_count = 0
    unsupported_count = 0
    expired_count=0

    if (start_date != "" && end_date != "") {

        start_num = to_num(start_date)
        end_num   = to_num(end_date)

        if (start_num > end_num) {
            tmp = start_num
            start_num = end_num
            end_num = tmp
        }
    }
}


/System Date and Time:/ {

    month_str = $9
    day  = $10
    year = $11

    mon_num["Jan"]=1
    mon_num["Feb"]=2
    mon_num["Mar"]=3
    mon_num["Apr"]=4
    mon_num["May"]=5
    mon_num["Jun"]=6
    mon_num["Jul"]=7
    mon_num["Aug"]=8
    mon_num["Sep"]=9
    mon_num["Oct"]=10
    mon_num["Nov"]=11
    mon_num["Dec"]=12

    m = mon_num[month_str]

    current_date = (m+0) "/" (day+0) "/" year
}



/TIMESTAMP/ {

    split($NF, t, "/")

    ts_date = (t[1]+0) "/" (t[2]+0) "/" t[3]

    next
}

$0 ~ /(OUT:|IN:|UNSUPPORTED:|EXPIRED:)/ {

    date_used = (ts_date != "" ? ts_date : current_date)

    if (date_used == "")
        next

    date_num = to_num(date_used)


   
    if (mode != "expired" &&
        start_date != "" &&
        end_date != "") {

        if (date_num < start_num || date_num > end_num)
            next
    }


    current_time = $1

    split(date_used, d, "/")

    yy = d[3] % 100

    formatted_date = sprintf("%02d/%02d/%02d",
                             d[1], d[2], yy)

    current_datetime = formatted_date " " current_time



    if (match($0, /\([^)]+\)/))
        server = substr($0, RSTART+1, RLENGTH-2)
    else
        server = "unknown"



    user = "-"
    System = "-"

    for (i = 1; i <= NF; i++) {

        if ($i ~ /@/) {

            split($i, arr, "@")

            user = arr[1]
            System = arr[2]

            break
        }
    }



   
    if ($0 ~ /OUT:/) {

        if (match($0, /"[^"]+"/))
            license = substr($0, RSTART+1, RLENGTH-2)
        else
            license = "unknown"

        if (feature != "" && license !~ feature)
            next


        event_count++

        event[event_count] = current_datetime "|OUT|" \
            sprintf("%-30s %-12s %-15s %-10s %-20s",
            license,
            user,
            System,
            server,
            current_datetime)

        system_count[System]++
    }



   
    else if ($0 ~ /IN:/) {

        if (match($0, /"[^"]+"/))
            license = substr($0, RSTART+1, RLENGTH-2)
        else
            license = "unknown"

        if (feature != "" && license !~ feature)
            next


        event_count++

        event[event_count] = current_datetime "|IN|" \
            sprintf("%-30s %-12s %-15s %-10s %-20s",
            license,
            user,
            System,
            server,
            current_datetime)
    }



   
    else if ($0 ~ /UNSUPPORTED:/) {

        if (match($0, /"[^"]+"/))
            license = substr($0, RSTART+1, RLENGTH-2)
        else
            license = "unknown"

        if (feature != "" && license !~ feature)
            next


        event_count++

        event[event_count] = current_datetime "|UNSUPPORTED|" \
            sprintf("%-30s %-12s %-15s %-10s %-20s",
            license,
            user,
            System,
            server,
            current_datetime)

        unsupported_count++
    }



   
    else if ($0 ~ /EXPIRED:/) {

        if (match($0, /EXPIRED:[[:space:]]*("?[^"]+"?)/)) {

            license = substr($0, RSTART, RLENGTH)

            sub(/EXPIRED:[[:space:]]*/, "", license)

            gsub(/"/, "", license)
            }
        
        else
            license = "unknown"


        event_count++

        event[event_count] = current_datetime "|EXPIRED|" \
            sprintf("%-30s %-12s %-15s %-10s %-20s",
            license,
            "-",
            "-",
            server,
            current_datetime)

        expired_count++
    }
    }




END {

if (mode == "")
    mode = "all"



for(i = 1; i <= event_count; i++) {

    for(j = i + 1; j <= event_count; j++) {

        split(event[i], x, "|")
        split(event[j], y, "|")

        if(x[1] < y[1]) {

            temp = event[i]
            event[i] = event[j]
            event[j] = temp
        }
    }
}



if (mode == "all") {

print "\n" GREEN BOLD "===== OUT LICENSES =====" RESET "\n"

printf "%-12s %-30s %-12s %-15s %-10s %-20s\n",
       "Type","License","User","System","Server","Date-Time"

print "---------------------------------------------------------------------------------------------------------------"

n_out = 0

for(i = 1; i <= event_count; i++) {

    split(event[i], a, "|")

    if(a[2] == "OUT") {

        n_out++

        out_arr[n_out] = event[i]
    }
}

for(i = 1; i <= n_out; i++) {

    split(out_arr[i], p, "|")

    print GREEN \
          sprintf("%-12s %s",
          "OUT",
          p[3]) \
          RESET
}

if(n_out == 0)
    print "No OUT entries found"

}



if (mode == "all") {

print "\n" BLUE BOLD "===== IN LICENSES =====" RESET "\n"

printf "%-12s %-30s %-12s %-15s %-10s %-20s\n",
       "Type","License","User","System","Server","Date-Time"

print "---------------------------------------------------------------------------------------------------------------"

n_in = 0

for(i = 1; i <= event_count; i++) {

    split(event[i], a, "|")

    if(a[2] == "IN") {

        n_in++

        in_arr[n_in] = event[i]
    }
}

for(i = 1; i <= n_in; i++) {

    split(in_arr[i], p, "|")

    print BLUE \
          sprintf("%-12s %s",
          "IN",
          p[3]) \
          RESET
}

if(n_in == 0)
    print "No IN entries found"

}



if (mode == "all" || mode == "unsupported") {

print "\n" RED BOLD "===== UNSUPPORTED REQUESTS =====" RESET "\n"

printf "%-12s %-30s %-12s %-15s %-10s %-20s\n",
       "Type","License","User","System","Server","Date-Time"

print "---------------------------------------------------------------------------------------------------------------"

n_uns = 0

for(i = 1; i <= event_count; i++) {

    split(event[i], a, "|")

    if(a[2] == "UNSUPPORTED") {

        n_uns++

        uns_arr[n_uns] = event[i]
    }
}

for(i = 1; i <= n_uns; i++) {

    split(uns_arr[i], p, "|")

    print RED \
          sprintf("%-12s %s",
          "UNSUPPORTED",
          p[3]) \
          RESET
}

if(n_uns == 0)
    print "No unsupported requests found"

}

if (mode == "all" || mode == "expired") {

print "\n" YELLOW BOLD "===== EXPIRED FEATURES =====" RESET "\n"

printf "%-12s %-30s %-12s %-15s %-10s %-20s\n",
       "Type","License","User","System","Server","Date-Time"

print "---------------------------------------------------------------------------------------------------------------"

n_exp = 0

for(i = 1; i <= event_count; i++) {

    split(event[i], a, "|")

    if(a[2] == "EXPIRED") {

        n_exp++

        exp_arr[n_exp] = event[i]
    }
}

for(i = 1; i <= n_exp; i++) {

    split(exp_arr[i], p, "|")

    print YELLOW \
          sprintf("%-12s %s",
          "EXPIRED",
          p[3]) \
          RESET
}

if(n_exp == 0)
    print "No expired features found"

}



if (mode == "all" || mode == "system") {

print "\n" CYAN BOLD "===== SYSTEM-WISE USAGE =====" RESET "\n"

printf "%-25s %-10s\n",
       "System","OUT Count"

print "---------------------------------------------"

for (s in system_count) {

    printf CYAN "%-25s %-10d" RESET "\n",
           s,
           system_count[s]
}

}



if (mode == "all") {

print "\n" YELLOW BOLD "===== SUMMARY =====" RESET "\n"

printf GREEN "OUT Events         : %d\n" RESET, n_out
printf BLUE  "IN Events          : %d\n" RESET, n_in
printf RED  "Unsupported Events : %d\n" RESET, n_uns
printf YELLOW  " Expired Events: %d\n" RESET,n_exp

print ""

}

}
