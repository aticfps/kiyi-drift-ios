S=/tmp/claude-0/s/988608902158/scratchpad; G=$S/Godot_v4.8-stable_linux.x86_64; cd $S/v6/oyun
for n in ${NE:-back front run}; do NE=$n OUT=$S/v6/dusus/$n.dat timeout 100 $G --headless --path . --fixed-fps 60 --script $S/v6/dusme.gd 2>&1 | grep -E "OUT|ERROR|gd:" | head -5 & done; wait
for n in ${NE:-back front run}; do GIR=$S/v6/dusus/$n.dat timeout 60 $G --headless --path . --script $S/v6/sekil.gd 2>&1 | grep -E "ERROR|gd:" | head -3; done
python3 -I -c "
import json
o={}
for n in '${NE:-back front run}'.split():o.update(json.load(open('$S/v6/dusus/%s.dat.json'%n)))
json.dump(o,open('$S/v6/dusus/h.json','w'))"
python3 -I $S/v6/sekil.py $S/v6/dusus/h.json $S/v6/dusus/h.png ${ADIM:-5}
