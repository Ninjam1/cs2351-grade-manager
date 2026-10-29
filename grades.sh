#!/bin/bash
# Grade Manager - keeps a class's scores in grades.csv (name,score1,score2,...)

DATA="grades.csv"
MAX_SCORE=10    # every score is out of this many points

init_file() {
    if [ ! -f "$DATA" ]; then
        touch "$DATA"
    fi
    if [ ! -w "$DATA" ]; then
        echo "Error: $DATA is not writable." >&2
        exit 1
    fi
}

show_menu() {
    echo
    echo "==== Grade Manager ===="
    echo "1) Add student"
    echo "2) List students"
    echo "3) Show averages"
    echo "4) Rank by average"
    echo "5) Quit"
}

add_student() {
    read -r -p "Student name: " name
    if [ -z "$name" ]; then
        echo "Name cannot be empty."
        return
    fi
    if grep -qi "^$name," "$DATA"; then
        echo "$name is already in $DATA."
        return
    fi
    read -r -p "Scores (separated by spaces): " -a scores
    if [ ${#scores[@]} -eq 0 ]; then
        echo "Enter at least one score."
        return
    fi
    for s in "${scores[@]}"; do
        if ! [[ "$s" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
            echo "'$s' is not a number. Student not added."
            return
        fi
    done
    line="$name"
    for s in "${scores[@]}"; do
        line="$line,$s"
    done
    echo "$line" >> "$DATA"
    echo "Added $name."
}

list_students() {
    if [ ! -s "$DATA" ]; then
        echo "No students yet."
        return
    fi
    cut -d, -f1 "$DATA" | sort
}

show_averages() {
    if [ ! -s "$DATA" ]; then
        echo "No students yet."
        return
    fi
    awk -F, -v max="$MAX_SCORE" '
    # syllabus cutoffs: A 90%, B 80%, C 70%, D 60%
    function letter(pct) {
        if (pct >= 90) return "A"
        else if (pct >= 80) return "B"
        else if (pct >= 70) return "C"
        else if (pct >= 60) return "D"
        else return "F"
    }
    {
        sum = 0
        for (i = 2; i <= NF; i++) sum += $i
        avg = sum / (NF - 1)
        pct = avg / max * 100
        printf "%-20s %6.1f %6.1f%%  %s\n", $1, avg, pct, letter(pct)
        total += avg; n++
    }
    END {
        pct = total / n / max * 100
        printf "%-20s %6.1f %6.1f%%  %s\n", "Class average", total / n, pct, letter(pct)
    }' "$DATA"
}

rank_students() {
    if [ ! -s "$DATA" ]; then
        echo "No students yet."
        return
    fi
    # name,average on each line, then sort numerically on field 2, highest first
    awk -F, '
    {
        sum = 0
        for (i = 2; i <= NF; i++) sum += $i
        printf "%s,%.1f\n", $1, sum / (NF - 1)
    }' "$DATA" | sort -t, -k2 -nr | awk -F, '{ printf "%d. %-17s %6.1f\n", NR, $1, $2 }'
}

init_file
while true; do
    show_menu
    read -r -p "Choose 1-5: " choice
    case "$choice" in
        1) add_student ;;
        2) list_students ;;
        3) show_averages ;;
        4) rank_students ;;
        5) echo "Bye."; break ;;
        *) echo "Please choose 1, 2, 3, 4 or 5." ;;
    esac
done
