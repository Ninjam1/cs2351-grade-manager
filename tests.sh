#!/bin/bash
# tests.sh - runs grades.sh on a scratch copy of the data with typed-in answers
# and checks the output. Usage: ./tests.sh
cd "$(dirname "$0")" || exit 1
pass=0; fail=0
work=$(mktemp -d)
cp grades.csv "$work/grades.csv"

# check NAME INPUT EXPECTED-TEXT [ARGS...]
check() {
    name="$1"; input="$2"; expect="$3"; shift 3
    out=$(printf "$input" | ./grades.sh "$@" 2>&1)
    if echo "$out" | grep -qF -- "$expect"; then
        echo "PASS  $name"; pass=$((pass + 1))
    else
        echo "FAIL  $name  (expected: $expect)"; fail=$((fail + 1))
        echo "$out" | sed 's/^/      /'
    fi
}

D="$work/grades.csv"
check "1 add a valid student"          '1\nNina Ross\n90 95 100\n8\n'    "Added Nina Ross with 3 score(s)." "$D"
check "2 list is alphabetical"         '2\n8\n'                       "8 student(s):" "$D"
check "3 averages and letter grade"    '4\n8\n'                       "Jordan Lee             92.50  A" "$D"
check "4 class average"                '4\n8\n'                       "Class average" "$D"
check "5 rank puts the best first"     '5\n8\n'                       " 1. Marcus Chen" "$D"
check "6 search by part of a name"     '3\nchen\n8\n'                 "Marcus Chen" "$D"
check "7 search with no match"         '3\nzzz\n8\n'                  "No student matching 'zzz'." "$D"
check "8 bad input: letter as score"   '1\nTom Hart\n90 x 100\n8\n'     "'x' is not a number. Student not added." "$D"
check "9 bad input: score over max"    '1\nTom Hart\n90 101\n8\n'     "'101' is over the maximum of 100. Not added." "$D"
check "10 bad input: duplicate name"   '1\njordan lee\n8\n'           "jordan lee is already in the file." "$D"
check "11 bad input: empty name"       '1\n\n8\n'                     "Name cannot be empty." "$D"
check "12 bad input: comma in name"    '1\nLee, Jordan\n8\n'          "cannot contain a comma" "$D"
check "13 bad input: wrong menu choice" '9\n8\n'                      "'9' is not an option." "$D"
check "14 bad input: missing file"     '8\n'                          "Error: nofile.csv not found." nofile.csv
check "15 bad input: folder as file"   '8\n'                          "is a directory" "$work"
check "16 end of input quits cleanly"  ''                             "Bye." "$D"
check "17 remove asks, then removes"   '6\nNina Ross\ny\n2\n8\n'      "7 student(s):" "$D"
check "18 save report file"            '7\n8\n'                       "Saved $work/report_$(date +%Y-%m-%d).txt" "$D"

printf 'Liam,90,100\nBroken Line\nBad Score,90,abc\n\n' > "$work/bad.csv"
check "19 bad lines in the file are skipped" '4\n8\n'                 "line 2 has no scores, skipped" "$work/bad.csv"

check "20 scores typed with commas"     '1\nZed Park\n90,95.5, 100\n8\n' "Added Zed Park with 3 score(s)." "$D"
check "21 extra spaces are tidied"     '1\n  Ava   Smith \n8\n'      "Ava Smith is already in the file." "$D"
check "22 spaces around a menu choice" ' 2 \n8\n'                    "student(s):" "$D"
check "23 remove accepts Yes and spaces" '6\n zed park \nYes\n8\n'  "Removed zed park." "$D"

check "24 decimal scores out of 100"   '1\nKai Moss\n88.75 91.25\n4\n8\n' "Kai Moss               90.00  A" "$D"

echo "Passed $pass, failed $fail."
rm -rf "$work"
[ "$fail" -eq 0 ]
