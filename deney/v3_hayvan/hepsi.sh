cd /tmp/claude-0/s/988608902158/scratchpad/v7
A=walk@2,trot@1.5,run@2.3,walk@1.2
B=alert@.9,graze@2.2,lie@2.4,stand@1.1,act@1.6,stand@.4,fall@2.2
K=walk@1.4,graze@1.6,trot@1,fly@2,walk@1
T=trot@.8,run@1.3,fall@2.2
printf "%s\n" "OYUN eA0 0.1 2.8 $A" "OYUN eA3 3 2.1 $A" "OYUN eA13 13 3 $A" "OYUN eA8 8 2.7 $A" \
 "OYUN eB0 0.1 2.8 $B" "OYUN eB3 3 2.1 $B" "OYUN eB13 13 3 $B" "OYUN eB8 8 2.7 $B" \
 "YENI A0 0.1 2.8 $A" "YENI A3 3 2.1 $A" "YENI A13 13 3 $A" "YENI A8 8 2.7 $A" "YENI B0 0.1 2.8 $B" "YENI B3 3 2.1 $B" "YENI B13 13 3 $B" "YENI B8 8 2.7 $B" \
 "YENI A2 2 2.1 $A" "YENI A9 9 1.6 $A" "YENI A10 10 2 $A" "YENI A11 11 1.2 $A" "YENI B2 2 2.1 $B" "YENI B9 9 1.6 $B" "YENI B10 10 2 $B" "YENI B11 11 1.2 $B" \
 "YENI A6 6 2.1 $A" "YENI A12 12.1 2.1 $A" "YENI A1 1 1.1 $A" "YENI A7 7 1.1 $A" "YENI B6 6 2.1 $B" "YENI B12 12.1 2.1 $B" "YENI B1 1 1.1 $B" "YENI B7 7.1 1.1 $B" \
 "YENI K4 4 1.3 $K" "YENI K5 5.1 1.3 $K" "YENI T0 0 2.8 $T" "YENI T3 3 2.1 $T" "YENI T13 13 3 $T" "YENI T2 2 2.1 $T" \
 | xargs -P 4 -L 1 bash cekim.sh
echo BITTI; grep -L "OUT ok" f/{e,}[ABKT]*.txt; grep -h "ERROR" f/{e,}[ABKT]*.txt | sort | uniq -c | head
