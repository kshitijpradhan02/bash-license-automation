#!/usr/bin/awk -f
BEGIN {
    IGNORECASE = 1
    if (mode == "") mode = "list"
    count = 1
    RED    = "\033[1;31m"
    YELLOW = "\033[1;33m"
    RESET  = "\033[0m"

    split("jan feb mar apr may jun jul aug sep oct nov dec", m)
    for (i = 1; i <= 12; i++) mon_num[m[i]] = i

    "date +%s" | getline now_epoch
    close("date +%s")

    "date -d today +%s" | getline today_start
    close("date -d today +%s")

    printf "%s", RESET
    printf "%-5s %-35s %-10s %-15s %-15s\n", "S.No", "Feature", "Version", "Qty", "Expiry"
    print "--------------------------------------------------------------------------"
}

/^FEATURE/ {
    feature = $2
    version = $4
    expiry  = $5
    qty     = $6
    print_flag = 0

    if (tolower(expiry) == "permanent" || expiry == "0") next

    split(expiry, d, "-")
    day = d[1] + 0
    mon = mon_num[tolower(d[2])]
    yr  = d[3] + 0

    if (day == 0 || mon == 0 || yr == 0) next

    exp_epoch = mktime(sprintf("%04d %02d %02d 00 00 00", yr, mon, day))

    is_expired = (exp_epoch < now_epoch)

   
    days_left = int((exp_epoch - now_epoch) / 86400)
    if ((exp_epoch - now_epoch) < 0 && (exp_epoch - now_epoch) % 86400 != 0)
        days_left -= 1

    if (mode == "list")
        print_flag = 1
    else if (mode == "search" || mode == "regex")
        print_flag = (feature ~ pattern)
    else if (mode == "qty")
        print_flag = (qty >= min)
    else if (mode == "prefix")
        print_flag = (feature ~ "^" prefix)
    else if (mode == "expired_only")
        print_flag = is_expired
    else if (mode == "expiry_within") {
  
        end_epoch  = now_epoch + (days * 86400)
        print_flag = (exp_epoch >= today_start && exp_epoch <= end_epoch)
    }
    else if (mode == "expiry_range") {
        start_epoch = now_epoch + (from * 86400)
        end_epoch   = now_epoch + (to   * 86400)
        if (start_epoch > end_epoch) {
            tmp = start_epoch; start_epoch = end_epoch; end_epoch = tmp
        }
        print_flag = (exp_epoch >= start_epoch && exp_epoch <= end_epoch)
    }
    else if (mode == "expiry_exact") {
        if (start_epoch > end_epoch) {
            tmp = start_epoch; start_epoch = end_epoch; end_epoch = tmp
        }
        print_flag = (exp_epoch >= start_epoch && exp_epoch <= end_epoch)
    }

    if (print_flag) {
        line = sprintf("%-5d %-35s %-10s %-15s %-15s (%4d d)",
                       count, feature, version, qty, expiry, days_left)
        if (is_expired)
            printf "%s%s%s\n", RED, line, RESET
        else if (days_left <= 30)
            printf "%s%s%s\n", YELLOW, line, RESET
        else
            printf "%s\n", line
        count++
    }
}

END {
    print "--------------------------------------------------------------------------"
    printf "Total: %d feature(s)\n", count - 1
}
