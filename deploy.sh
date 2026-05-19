#!/bin/bash

# Quick redeploy script for updates

set -e

BLUE='\033[0;34m'
GREEN='\033[0;32m'
NC='\033[0m'

echo -e "${BLUE}Redeploying School Email Scanner...${NC}"

PROJECT_ID=$(gcloud config get-value project)

cd ..

# Deploy scanner
echo "Deploying scanner..."
gcloud run deploy school-email-scanner \
    --source=. \
    --region=europe-west2 \
    --project=$PROJECT_ID \
    --quiet

# Deploy bot
echo "Deploying bot..."
gcloud run deploy whatsapp-bot \
    --source=. \
    --region=europe-west2 \
    --project=$PROJECT_ID \
    --quiet

echo -e "${GREEN}✅ Deployment complete!${NC}"
