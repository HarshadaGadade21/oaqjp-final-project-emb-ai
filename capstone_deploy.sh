#!/bin/bash
# Deploys the Dealership capstone app to the lab's Kubernetes cluster.
export MY_NAMESPACE=sn-labs-$USERNAME
cd /home/project
rm -rf xrwvm-fullstack_developer_capstone
git clone -q https://github.com/HarshadaGadade21/xrwvm-fullstack_developer_capstone.git
cd xrwvm-fullstack_developer_capstone/server
sed -i "s#MY_NAMESPACE#$MY_NAMESPACE#g" deployment.yaml services.yaml

echo "===== Building images (5-10 minutes) ====="
docker pull -q mongo:6 && docker tag mongo:6 us.icr.io/$MY_NAMESPACE/mongo:6 && docker push -q us.icr.io/$MY_NAMESPACE/mongo:6
(cd database && docker build -q . -t us.icr.io/$MY_NAMESPACE/nodeapp:latest && docker push -q us.icr.io/$MY_NAMESPACE/nodeapp:latest)
(cd djangoapp/microservices && docker build -q . -t us.icr.io/$MY_NAMESPACE/senti_analyzer:latest && docker push -q us.icr.io/$MY_NAMESPACE/senti_analyzer:latest)
docker build -q . -t us.icr.io/$MY_NAMESPACE/dealership:latest && docker push -q us.icr.io/$MY_NAMESPACE/dealership:latest

echo "===== Deploying to Kubernetes ====="
kubectl delete deployment dealership mongo-db dealer-api sentiment --ignore-not-found >/dev/null 2>&1
kubectl apply -f services.yaml
kubectl apply -f deployment.yaml
kubectl rollout status deployment/mongo-db --timeout=300s
kubectl rollout status deployment/dealer-api --timeout=300s
kubectl rollout status deployment/sentiment --timeout=300s
kubectl rollout status deployment/dealership --timeout=300s
kubectl get pods
sleep 15

echo "===== Creating a login user ====="
kubectl exec deploy/dealership -- python manage.py shell -c "
from django.contrib.auth.models import User
u, _ = User.objects.get_or_create(username='harshada', defaults={'first_name': 'Harshada', 'last_name': 'Gadade'})
u.set_password('Harshada@123'); u.save(); print('user ready: harshada / Harshada@123')"

echo "===== Starting port-forward on 8000 ====="
pkill -f "port-forward deployment.apps/dealership" >/dev/null 2>&1
nohup kubectl port-forward deployment.apps/dealership 8000:8000 > /tmp/pf.log 2>&1 &
sleep 5
curl -s -o /dev/null -w "App check: %{http_code}\n" http://localhost:8000/
echo
echo "################ DONE ################"
echo "Now: Skills Network Toolbox > OTHER > Launch Application > port 8000"
