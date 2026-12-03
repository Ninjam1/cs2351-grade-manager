#!/bin/bash
# Grade Manager - CS 2351 UNIX Programming final project, Fall 2026
# Written by: Max Furber (CSX: mafurbe)
#
# Keeps a class's scores in a CSV file, one student per line:
#     name,score1,score2,...
# and gives a menu to add, list, search, remove, average and rank students,
# and to save a dated report file.
#
# Usage:  ./grades.sh            uses grades.csv next to this script (created if missing)
#         ./grades.sh FILE.csv   uses FILE.csv, which must already exist

MAX_SCORE=10    # every score is out of this many points

usage() {
    echo "Usage: $0 [grades-file.csv]" >&2
}

# ---------- data file ----------

# Pick the data file and make sure it exists and is writable (file tests).
init_file() {
    if [ $# -gt 1 ]; then
        usage
        exit 1
    fi
    if [ $# -eq 1 ]; then
        DATA="$1"
        if [ -z "$DATA" ]; then
            echo "Error: the file name is empty." >&2
            usage
            exit 1
        fi
        if [ -d "$DATA" ]; then
            echo "Error: $DATA is a directory, not a file." >&2
            exit 1
        fi
        if [ ! -f "$DATA" ]; then
            echo "Error: $DATA not found." >&2
            usage
            exit 1
        fi
    else
        # default: grades.csv in the same folder as the script,
        # so it works no matter which folder you run it from
        DATA="$(cd "$(dirname "$0")" && pwd)/grades.csv"
        if [ ! -f "$DATA" ]; then
            touch "$DATA" || exit 1
            echo "Created a new, empty $DATA"
        fi
    fi
    if [ ! -r "$DATA" ] || [ ! -w "$DATA" ]; then
        echo "Error: $DATA must be readable and writable." >&2
        exit 1
    fi
}

# True if the data file has at least one student line.
has_students() {
    if [ ! -s "$DATA" ] || ! grep -q '[^[:space:]]' "$DATA"; then
        echo "No students yet. Choose 1 to add one."
        return 1
    fi
    return 0
}

# ---------- shared calculation ----------

# Print "name,average,percent,letter" for every valid line of the data file.
# Lines that are blank or have a missing/non-numeric score are skipped
# with a warning, so one bad line cannot break the whole report.
# $1 (optional): only print students whose name contains this text.
student_stats() {
    awk -F, -v max="$MAX_SCORE" -v find="$1" '
    # letter grade cutoffs from the syllabus: A 90%, B 80%, C 70%, D 60%
    function letter(pct) {
        if (pct >= 90) return "A"
        else if (pct >= 80) return "B"
        else if (pct >= 70) return "C"
        else if (pct >= 60) return "D"
        else return "F"
    }
    /^[[:space:]]*$/ { next }                # ignore blank lines
    {
        if (NF < 2) {
            printf "Warning: line %d has no scores, skipped: %s\n", NR, $0 > "/dev/stderr"
            next
        }
        sum = 0; bad = 0
        for (i = 2; i <= NF; i++) {
            if ($i !~ /^[0-9]+([.][0-9]+)?$/) bad = 1
            sum += $i
        }
        if (bad) {
            printf "Warning: line %d has a score that is not a number, skipped: %s\n", NR, $0 > "/dev/stderr"
            next
        }
        if (find != "" && index(tolower($1), tolower(find)) == 0) next
        avg = sum / (NF - 1)
        pct = avg / max * 100
        printf "%s,%.4f,%.4f,%s\n", $1, avg, pct, letter(pct)
    }' "$DATA"
}

# Format "name,average,percent,letter" lines as a table, plus a class average.
print_table() {
    awk -F, -v max="$MAX_SCORE" '
    function letter(pct) {
        if (pct >= 90) return "A"
        else if (pct >= 80) return "B"
        else if (pct >= 70) return "C"
        else if (pct >= 60) return "D"
        else return "F"
    }
    BEGIN { printf "%-20s %7s %8s  %s\n", "Name", "Average", "Percent", "Grade" }
    {
        printf "%-20s %7.2f %7.1f%%  %s\n", $1, $2, $3, $4
        total += $2; n++
    }
    END {
        if (n == 0) { print "(no valid students)"; exit }
        avg = total / n
        pct = avg / max * 100
        printf "%-20s %7.2f %7.1f%%  %s\n", "Class average", avg, pct, letter(pct)
    }'
}

# ---------- menu options ----------

show_menu() {
    echo
    echo "==== Grade Manager ($(basename "$DATA")) ===="
    echo "1) Add student"
    echo "2) List students"
    echo "3) Search for a student"
    echo "4) Show averages"
    echo "5) Rank by average"
    echo "6) Remove student"
    echo "7) Save report file"
    echo "8) Quit"
}

# True if a student with exactly this name (any capitalization) is in the file.
name_exists() {
    cut -d, -f1 "$DATA" | grep -qixF -- "$1"
}

# Tidy typed text: tabs become spaces, runs of spaces become one,
# and spaces at both ends are removed ("  Nina   Ross " -> "Nina Ross").
clean() {
    echo "$1" | tr '\t' ' ' | tr -s ' ' | sed 's/^ //; s/ $//'
}

add_student() {
    read -r -p "Student name: " name || return
    name=$(clean "$name")
    if [ -z "$name" ]; then
        echo "Name cannot be empty. Student not added."
        return
    fi
    if [[ "$name" == *,* ]]; then
        echo "Name cannot contain a comma (it would break the CSV file). Student not added."
        return
    fi
    if name_exists "$name"; then
        echo "$name is already in the file. Student not added."
        return
    fi
    read -r -p "Scores out of $MAX_SCORE (spaces or commas between them): " score_line || return
    # accept "9 9 10", "9,9,10", "9, 9, 10" or "9;9;10": turn commas and
    # semicolons into spaces, then split the line into an array
    score_line=$(echo "$score_line" | tr ',;\t' '   ')
    read -r -a scores <<< "$score_line"
    if [ ${#scores[@]} -eq 0 ]; then
        echo "Enter at least one score. Student not added."
        return
    fi
    for s in "${scores[@]}"; do
        if ! [[ "$s" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
            echo "'$s' is not a number. Student not added."
            return
        fi
        # awk does the decimal comparison, since bash only compares whole numbers
        if awk -v s="$s" -v m="$MAX_SCORE" 'BEGIN { exit !(s > m) }'; then
            echo "'$s' is over the maximum of $MAX_SCORE. Not added."
            return
        fi
    done
    line="$name"
    for s in "${scores[@]}"; do
        line="$line,$s"
    done
    echo "$line" >> "$DATA"
    echo "Added $name with ${#scores[@]} score(s)."
}

list_students() {
    has_students || return
    count=$(grep -c '[^[:space:]]' "$DATA")
    echo "$count student(s):"
    grep '[^[:space:]]' "$DATA" | cut -d, -f1 | sort -f
}

search_student() {
    has_students || return
    read -r -p "Name (or part of a name) to search for: " term || return
    term=$(clean "$term")
    if [ -z "$term" ]; then
        echo "Search text cannot be empty."
        return
    fi
    # grep -F treats the text literally, so names like "O'Neil" or "J.R." are safe
    if ! cut -d, -f1 "$DATA" | grep -qiF -- "$term"; then
        echo "No student matching '$term'."
        return
    fi
    student_stats "$term" | print_table | sed '$d'   # drop the class-average line
}

show_averages() {
    has_students || return
    student_stats | sort -t, -k1,1 -f | print_table
}

rank_students() {
    has_students || return
    # sort on field 2 (the average), numerically, highest first
    student_stats | sort -t, -k2,2 -nr | awk -F, '
        { printf "%2d. %-20s %6.2f  %s\n", NR, $1, $2, $4 }'
}

remove_student() {
    has_students || return
    read -r -p "Name of the student to remove: " name || return
    name=$(clean "$name")
    if [ -z "$name" ] || ! name_exists "$name"; then
        echo "No student named '$name'. Nothing removed."
        echo "Tip: choose 2 to see the exact names."
        return
    fi
    read -r -p "Remove $name? (y/n): " answer || return
    answer=$(clean "$answer" | tr '[:upper:]' '[:lower:]')
    case "$answer" in
        y|yes)
            tmp=$(mktemp) || return
            # keep every line whose name is not this one (case-insensitive)
            awk -F, -v n="$name" 'tolower($1) != tolower(n)' "$DATA" > "$tmp" && mv "$tmp" "$DATA"
            echo "Removed $name."
            ;;
        *)
            echo "Cancelled. Nothing removed."
            ;;
    esac
}

save_report() {
    has_students || return
    dir=$(dirname "$DATA")
    report="$dir/report_$(date +%Y-%m-%d).txt"
    {
        echo "Grade Report - $(basename "$DATA")"
        echo "Created: $(date '+%Y-%m-%d %I:%M %p') by $USER"
        echo "Scores are out of $MAX_SCORE. Cutoffs: A 90%, B 80%, C 70%, D 60%."
        echo
        student_stats 2>/dev/null | sort -t, -k2,2 -nr | print_table
    } > "$report"
    echo "Saved $report"
}

# ---------- main ----------

init_file "$@"
while true; do
    show_menu
    # if input ends (Ctrl-D, or end of a piped file), quit instead of looping forever
    if ! read -r -p "Choose 1-8: " choice; then
        echo
        echo "Bye."
        break
    fi
    choice=$(clean "$choice")    # " 4 " works the same as "4"
    case "$choice" in
        1) add_student ;;
        2) list_students ;;
        3) search_student ;;
        4) show_averages ;;
        5) rank_students ;;
        6) remove_student ;;
        7) save_report ;;
        8|q|Q) echo "Bye."; break ;;
        *) echo "'$choice' is not an option." ;;
    esac
done
