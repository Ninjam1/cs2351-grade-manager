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
    echo "4) Quit"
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
        printf "%-20s %6.1f  %s\n", $1, avg, letter(avg / max * 100)
        total += avg; n++
    }
    END {
        class = total / n
        printf "%-20s %6.1f  %s\n", "Class average", class, letter(class / max * 100)
    }' "$DATA"
}

init_file
while true; do
    show_menu
    read -r -p "Choose 1-4: " choice
    case "$choice" in
        1) add_student ;;
        2) list_students ;;
        3) show_averages ;;
        4) echo "Bye."; break ;;
        *) echo "Please choose 1, 2, 3 or 4." ;;
    esac
done
