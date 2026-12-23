#!/bin/bash
# many.sh part k k k ... : the same part for several KINDs at once, each with its own files
cd "$(dirname "$0")"; p=$1; shift
for k in "$@"; do (sed "s#next_\$i#many_$k#g;s#rm -f#: #" next.sh > .many_$k.sh; mkdir -p $TMPD/b$k; KIND=$k TMPD=$TMPD/b$k bash .many_$k.sh $p; rm -f .many_$k.sh) & done; wait
