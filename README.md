# Grade Manager

A bash script for CS 2351 (UNIX Programming, Fall 2026) that keeps a class's scores in a CSV file and gives a menu to add, list, search, remove, average and rank students, and to save a dated report.

## Run it on CSX

```bash
tar -xzf project.tar.gz
cd grade-manager
chmod 700 grades.sh tests.sh
./grades.sh                # uses grades.csv in this folder
./grades.sh other.csv      # or any existing CSV file
./tests.sh                 # runs the 24 automatic tests
```

## Data format

One student per line: `name,score1,score2,...`. Scores are out of 100, and decimals like 87.5 are allowed (`MAX_SCORE` at the top of `grades.sh`). Letter grades use the syllabus cutoffs: A 90%, B 80%, C 70%, D 60%.

## Menu

1. Add student: scores can be separated by spaces or commas; rejects empty names, commas, duplicates, non-numbers and scores over the maximum
2. List students: alphabetical, with a count
3. Search for a student: any part of the name, any capitalization
4. Show averages: each student's average, percent and letter grade, plus the class average
5. Rank by average: highest first
6. Remove student: asks to confirm first
7. Save report file: writes `report_YYYY-MM-DD.txt`
8. Quit

Written by Max Furber.
