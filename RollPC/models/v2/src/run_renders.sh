cd /tmp/r2
R=/tmp/r2/renders
for m in A B mix1 mix2; do for v in front back; do python3 render2.py -- $R/robot_${m}_${v}.png $m $v 28 >/dev/null 2>&1; done; done
python3 render2.py -- $R/lineup_front.png lineup front 28 >/dev/null 2>&1
python3 render2.py -- $R/lineup_back.png lineup back 28 >/dev/null 2>&1
for sl in legs torso head arms shoulders reactor wings core; do python3 render2.py -- $R/part_${sl}.png part:$sl front 24 >/dev/null 2>&1; done
python3 render2.py -- $R/part_reactor_back.png part:reactor back 24 >/dev/null 2>&1
python3 render2.py -- $R/part_wings_back.png part:wings back 24 >/dev/null 2>&1
echo ALLDONE > $R/done.txt
