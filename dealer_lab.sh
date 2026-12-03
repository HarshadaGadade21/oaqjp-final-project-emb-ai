#!/bin/bash
# Deploys the Dealer Evaluation microservices to IBM Code Engine (Skills Network lab).
cd /home/project
rm -rf dealer_evaluation_backend dealer_evaluation_frontend

echo "################ STEP 1: PRODUCT DETAILS (Python) ################"
echo "\$ git clone https://github.com/ibm-developer-skills-network/dealer_evaluation_backend.git"
git clone https://github.com/ibm-developer-skills-network/dealer_evaluation_backend.git
cd dealer_evaluation_backend/products_list
echo "\$ ibmcloud ce application create --name prodlist --image us.icr.io/\${SN_ICR_NAMESPACE}/prodlist --registry-secret icr-secret --port 5000 --build-context-dir . --build-source ."
ibmcloud ce application create --name prodlist --image us.icr.io/${SN_ICR_NAMESPACE}/prodlist --registry-secret icr-secret --port 5000 --build-context-dir . --build-source .
PROD_URL=$(ibmcloud ce application get -n prodlist -o url | tail -1)

echo "################ STEP 2: DEALER PRICING (Node.js) ################"
cd ../dealer_details
echo "\$ ibmcloud ce application create --name dealerdetails --image us.icr.io/\${SN_ICR_NAMESPACE}/dealerdetails --registry-secret icr-secret --port 8080 --build-context-dir . --build-source ."
ibmcloud ce application create --name dealerdetails --image us.icr.io/${SN_ICR_NAMESPACE}/dealerdetails --registry-secret icr-secret --port 8080 --build-context-dir . --build-source .
DEALER_URL=$(ibmcloud ce application get -n dealerdetails -o url | tail -1)

echo "################ STEP 3: GIT CLONE FRONTEND ################"
cd /home/project
echo "\$ git clone https://github.com/ibm-developer-skills-network/dealer_evaluation_frontend.git"
git clone https://github.com/ibm-developer-skills-network/dealer_evaluation_frontend.git
cd dealer_evaluation_frontend
ls -l

echo "################ STEP 4: UPDATE index.html ################"
sed -i "s#let produrl = \".*\"#let produrl = \"${PROD_URL}/\"#; s#let dealerurl = \".*\"#let dealerurl = \"${DEALER_URL}/\"#" html/index.html
grep -n "produrl =\|dealerurl =" html/index.html

echo "################ STEP 5: DEPLOY FRONTEND ################"
echo "\$ ibmcloud ce application create --name dealerevaluation --image us.icr.io/\${SN_ICR_NAMESPACE}/dealerevaluation --registry-secret icr-secret --port 5001 --build-context-dir . --build-source ."
ibmcloud ce application create --name dealerevaluation --image us.icr.io/${SN_ICR_NAMESPACE}/dealerevaluation --registry-secret icr-secret --port 5001 --build-context-dir . --build-source .
FRONT_URL=$(ibmcloud ce application get -n dealerevaluation -o url | tail -1)

echo
echo "################ URLS ################"
echo "PRODUCTS : $PROD_URL"
echo "DEALERS  : $DEALER_URL"
echo "FRONTEND : $FRONT_URL"
echo "################ DONE ################"
