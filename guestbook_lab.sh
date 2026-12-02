#!/bin/bash
# Runs the Guestbook (Docker + Kubernetes) final lab steps and saves each output file.
set -u
export MY_NAMESPACE=sn-labs-$USERNAME
OUT=/home/project/guestbook_answers
mkdir -p $OUT
cd /home/project
rm -rf guestbook
git clone -q https://github.com/ibm-developer-skills-network/guestbook.git
cd guestbook/v1/guestbook

# Clean up anything left from an earlier run
kubectl delete deployment guestbook --ignore-not-found >/dev/null 2>&1
kubectl delete hpa guestbook --ignore-not-found >/dev/null 2>&1
kubectl delete service guestbook --ignore-not-found >/dev/null 2>&1
kubectl delete pod load-generator --ignore-not-found >/dev/null 2>&1

echo "===== Step 1: Dockerfile ====="
cat > Dockerfile <<'EOF'
FROM golang:1.18 AS builder

WORKDIR /app

COPY main.go .

RUN go mod init guestbook
RUN go mod tidy

RUN go build -o main main.go

FROM ubuntu:18.04

COPY --from=builder /app/main /app/guestbook

COPY public/index.html /app/public/index.html
COPY public/script.js /app/public/script.js
COPY public/style.css /app/public/style.css
COPY public/jquery.min.js /app/public/jquery.min.js

WORKDIR /app

CMD ["./guestbook"]
EXPOSE 3000
EOF
cp Dockerfile $OUT/Dockerfile

# index.html v1
sed -i 's#<title>.*</title>#<title>Guestbook - v1</title>#; s#<h1>.*</h1>#<h1>Guestbook - v1</h1>#' public/index.html
cp public/index.html $OUT/app

echo "===== Building and pushing v1 ====="
docker build . -t us.icr.io/$MY_NAMESPACE/guestbook:v1
docker push us.icr.io/$MY_NAMESPACE/guestbook:v1
ibmcloud cr images 2>&1 | tee $OUT/crimages

echo "===== Deploying ====="
sed -i "s#<your sn labs namespace>#$MY_NAMESPACE#" deployment.yml
kubectl apply -f deployment.yml
kubectl expose deployment guestbook --type=NodePort --port=3000 >/dev/null 2>&1
kubectl rollout status deployment/guestbook --timeout=180s

echo "===== Autoscaling ====="
kubectl autoscale deployment guestbook --cpu-percent=5 --min=1 --max=10
sleep 20
kubectl get hpa guestbook 2>&1 | tee $OUT/hpa

echo "===== Generating load (can take up to 8 minutes) ====="
kubectl run load-generator --image=busybox:1.36.0 --restart=Never -- /bin/sh -c "while sleep 0.01; do wget -q -O- http://guestbook:3000 >/dev/null; done" >/dev/null
for i in $(seq 1 48); do
  R=$(kubectl get hpa guestbook -o jsonpath='{.status.currentReplicas}' 2>/dev/null)
  echo "  check $i: replicas=$R"
  if [ -n "$R" ] && [ "$R" -gt 1 ]; then sleep 30; break; fi
  sleep 10
done
kubectl get hpa guestbook --watch=false 2>&1 | tee $OUT/hpa2
kubectl delete pod load-generator --ignore-not-found >/dev/null 2>&1

echo "===== Updating to v2 ====="
sed -i 's#<title>.*</title>#<title>Guestbook - v2</title>#; s#<h1>.*</h1>#<h1>Guestbook - v2</h1>#' public/index.html
cp public/index.html $OUT/up-app
docker build . -t us.icr.io/$MY_NAMESPACE/guestbook:v1
docker push us.icr.io/$MY_NAMESPACE/guestbook:v1 2>&1 | tee $OUT/upguestbook

sed -i 's#cpu: 50m#cpu: 5m#; s#cpu: 20m#cpu: 2m#' deployment.yml
kubectl apply -f deployment.yml 2>&1 | tee $OUT/deployment
kubectl rollout status deployment/guestbook --timeout=180s

echo "===== Rollout history ====="
kubectl rollout history deployment/guestbook
kubectl rollout history deployments guestbook --revision=2 2>&1 | tee $OUT/rev

echo "===== Rollback ====="
kubectl rollout undo deployment/guestbook --to-revision=1
kubectl rollout status deployment/guestbook --timeout=180s
kubectl get rs 2>&1 | tee $OUT/rs

echo
echo "################ ANSWERS ################"
for f in Dockerfile crimages app hpa hpa2 upguestbook deployment up-app rev rs; do
  echo
  echo "=================== $f ==================="
  cat $OUT/$f
done
echo
echo "################ DONE ################"
