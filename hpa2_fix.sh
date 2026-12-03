#!/bin/bash
# Generate load on the guestbook app and capture the autoscaled HPA output.
OUT=/home/project/guestbook_answers
mkdir -p $OUT
kubectl delete pod load-generator --ignore-not-found >/dev/null 2>&1
kubectl get hpa guestbook >/dev/null 2>&1 || kubectl autoscale deployment guestbook --cpu-percent=5 --min=1 --max=10

pkill -f "port-forward deployment/guestbook" >/dev/null 2>&1
kubectl port-forward deployment/guestbook 3000:3000 >/dev/null 2>&1 &
PF=$!
sleep 5
echo "App check: $(curl -s -o /dev/null -w '%{http_code}' http://localhost:3000/)"

echo "Generating load (up to 8 minutes)..."
PIDS=""
for n in 1 2 3 4 5 6 7 8; do
  ( while true; do curl -s -o /dev/null http://localhost:3000/ ; curl -s -o /dev/null http://localhost:3000/env ; done ) &
  PIDS="$PIDS $!"
done

for i in $(seq 1 48); do
  R=$(kubectl get hpa guestbook -o jsonpath='{.status.currentReplicas}' 2>/dev/null)
  T=$(kubectl get hpa guestbook --no-headers 2>/dev/null | awk '{print $3,$4}')
  echo "  check $i: replicas=$R  targets=$T"
  if [ -n "$R" ] && [ "$R" -gt 1 ]; then sleep 20; break; fi
  sleep 10
done

kubectl get hpa guestbook 2>&1 | tee $OUT/hpa2
kill $PIDS $PF >/dev/null 2>&1
echo
echo "=================== hpa2 ==================="
cat $OUT/hpa2
echo "################ DONE ################"
