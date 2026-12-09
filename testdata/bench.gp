# plot poker evaluator throughput over time
# $ gnuplot script/bench.gp

datafile = "testdata/bench_results.csv"
outfile  = "testdata/bench_results.png"

configs = system(sprintf("awk -F, 'NR>1 {k=$2\":\"$3; if (!(k in t) || $1 > t[k]) {t[k]=$1; v[k]=$5}} END {for (k in v) print v[k], k}' %s | sort -rn | awk '{printf \"%%s \", $2}'", datafile))

set datafile separator ","

set terminal pngcairo size 1600,800 enhanced font "Sans,10"
set output outfile

set title "Poker evaluator throughput over time"
set ylabel "M hands/s"
set yrange [0:*]
set grid xtics ytics
set key outside right top font ",8"
set pointsize 0.8

set xdata
unset timefmt
set format x "%.0f"
set xtics 1
set xlabel "Run number (oldest on the left)"

plot for [c in configs] \
     sprintf("< awk -F, 'NR>1 && $2\":\"$3==\"%s\"' %s | sort -t, -k1,1", c, datafile) \
     using ($0+1):5 with linespoints lw 1.5 title c
