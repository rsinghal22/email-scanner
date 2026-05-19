#!/bin/bash

# School Email Scanner - Self-Hosting Setup Script
# This script automates the deployment of your own instance

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}School Email Scanner - Self-Hosting Setup${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

# Function to print colored messages
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Check prerequisites
echo -e "${BLUE}Checking prerequisites...${NC}"

if ! command -v gcloud &> /dev/null; then
    print_error "gcloud CLI not found. Install: https://cloud.google.com/sdk/docs/install"
    exit 1
fi
print_success "gcloud CLI found"

if ! command -v node &> /dev/null; then
    print_error "Node.js not found. Install: https://nodejs.org/"
    exit 1
fi
print_success "Node.js found"

if ! command -v python3 &> /dev/null; then
    print_error "Python 3 not found"
    exit 1
fi
print_success "Python 3 found"

# Get configuration from user
echo ""
echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}Configuration${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

read -p "Enter your Google Cloud Project ID (or press Enter to create new): " PROJECT_ID
if [ -z "$PROJECT_ID" ]; then
    PROJECT_ID="school-scanner-$(date +%s)"
    echo -e "${YELLOW}Creating new project: $PROJECT_ID${NC}"
    gcloud projects create $PROJECT_ID
    print_success "Project created"
fi

read -p "Enter your Gmail address: " GMAIL_ADDRESS
read -p "Enter your WhatsApp number (format: whatsapp:+1234567890): " WHATSAPP_NUMBER
read -p "Enter your Anthropic API key: " ANTHROPIC_API_KEY

echo ""
print_info "We'll configure Twilio and Google OAuth in later steps"
echo ""

# Set project
echo -e "${BLUE}Setting up Google Cloud project...${NC}"
gcloud config set project $PROJECT_ID

# Enable billing (user must do this manually)
print_warning "Make sure billing is enabled for project: $PROJECT_ID"
print_info "Visit: https://console.cloud.google.com/billing/linkedaccount?project=$PROJECT_ID"
read -p "Press Enter when billing is enabled..."

# Enable required APIs
echo ""
echo -e "${BLUE}Enabling required APIs (this may take a few minutes)...${NC}"

APIS=(
    "run.googleapis.com"
    "cloudfunctions.googleapis.com"
    "cloudscheduler.googleapis.com"
    "secretmanager.googleapis.com"
    "firestore.googleapis.com"
    "gmail.googleapis.com"
    "calendar-json.googleapis.com"
)

for api in "${APIS[@]}"; do
    echo "Enabling $api..."
    gcloud services enable $api --project=$PROJECT_ID --quiet
done
print_success "APIs enabled"

# Create Firestore database
echo ""
echo -e "${BLUE}Creating Firestore database...${NC}"
gcloud firestore databases create --location=europe-west2 --project=$PROJECT_ID 2>/dev/null || print_info "Firestore database already exists"
print_success "Firestore ready"

# Create secrets
echo ""
echo -e "${BLUE}Creating secrets...${NC}"

echo -n "$ANTHROPIC_API_KEY" | gcloud secrets create ANTHROPIC_API_KEY --data-file=- --project=$PROJECT_ID 2>/dev/null || \
    echo -n "$ANTHROPIC_API_KEY" | gcloud secrets versions add ANTHROPIC_API_KEY --data-file=- --project=$PROJECT_ID
print_success "Anthropic API key stored"

print_info "You'll need to add these secrets manually after OAuth setup:"
echo "  - GOOGLE_TOKEN_BASE64 (after running oauth setup)"
echo "  - TWILIO_ACCOUNT_SID"
echo "  - TWILIO_AUTH_TOKEN"
echo ""

# Create config.yaml
echo -e "${BLUE}Creating configuration file...${NC}"

cat > ../config.yaml <<EOF
# School Email Scanner Configuration

children:
  - name: "Child1"
  # Add more children as needed

sender_filters:
  # Add your school email domains here
  # Example:
  # - school-name.edu
  # - notifications@parentapp.com

keywords:
  - permission slip
  - field trip
  - RSVP
  - parent teacher
  - school event
  - class party
  - important date
  - volunteer
  - deadline
  - school picture
  - early dismissal
  - no school

summary_email: $GMAIL_ADDRESS

# Days to scan (default: 7)
days_to_scan: 7
EOF

print_success "Configuration file created at ../config.yaml"
print_warning "Edit this file to add your school sender domains and children's names"

# Deploy scanner service
echo ""
echo -e "${BLUE}Deploying scanner service...${NC}"

cd ..
gcloud run deploy school-email-scanner \
    --source=. \
    --region=europe-west2 \
    --allow-unauthenticated \
    --set-secrets=ANTHROPIC_API_KEY=ANTHROPIC_API_KEY:latest \
    --set-env-vars=GCP_PROJECT_ID=$PROJECT_ID \
    --timeout=540s \
    --memory=512Mi \
    --project=$PROJECT_ID \
    --quiet

SCANNER_URL=$(gcloud run services describe school-email-scanner --region=europe-west2 --project=$PROJECT_ID --format="value(status.url)")
print_success "Scanner deployed: $SCANNER_URL"

# Deploy WhatsApp bot
echo ""
echo -e "${BLUE}Deploying WhatsApp bot...${NC}"

gcloud run deploy whatsapp-bot \
    --source=. \
    --region=europe-west2 \
    --allow-unauthenticated \
    --set-secrets=ANTHROPIC_API_KEY=ANTHROPIC_API_KEY:latest \
    --set-env-vars=GCP_PROJECT_ID=$PROJECT_ID,YOUR_WHATSAPP_NUMBER=$WHATSAPP_NUMBER \
    --timeout=60s \
    --memory=512Mi \
    --project=$PROJECT_ID \
    --quiet

BOT_URL=$(gcloud run services describe whatsapp-bot --region=europe-west2 --project=$PROJECT_ID --format="value(status.url)")
print_success "Bot deployed: $BOT_URL"

# Create Cloud Scheduler job
echo ""
echo -e "${BLUE}Creating daily scheduler job...${NC}"

gcloud scheduler jobs create http scanner-daily \
    --location=europe-west2 \
    --schedule="0 21 * * *" \
    --uri="$SCANNER_URL" \
    --http-method=POST \
    --time-zone="Europe/London" \
    --project=$PROJECT_ID \
    --quiet 2>/dev/null || print_info "Scheduler job already exists"

print_success "Scheduler configured (runs daily at 9 PM UK time)"

# Summary and next steps
echo ""
echo -e "${GREEN}============================================================${NC}"
echo -e "${GREEN}✅ Base Infrastructure Deployed!${NC}"
echo -e "${GREEN}============================================================${NC}"
echo ""

echo -e "${YELLOW}📋 Next Steps (Manual Configuration Required):${NC}"
echo ""
echo "1. Set up Google OAuth:"
echo "   - Go to: https://console.cloud.google.com/apis/credentials?project=$PROJECT_ID"
echo "   - Create OAuth 2.0 Client ID (Desktop application)"
echo "   - Download credentials.json"
echo "   - Run: python3 oauth_for_parent.py"
echo "   - This creates token.pickle"
echo ""

echo "2. Upload Google token to Secret Manager:"
echo "   - Run: base64 -i token.pickle | gcloud secrets create GOOGLE_TOKEN_BASE64 --data-file=- --project=$PROJECT_ID"
echo ""

echo "3. Update scanner with Google token:"
echo "   - Run: gcloud run services update school-email-scanner --set-secrets=GOOGLE_TOKEN_BASE64=GOOGLE_TOKEN_BASE64:latest --region=europe-west2 --project=$PROJECT_ID"
echo ""

echo "4. Set up Twilio WhatsApp:"
echo "   - Go to: https://console.twilio.com/us1/develop/sms/try-it-out/whatsapp-learn"
echo "   - Join sandbox: Send 'join <code>' to +14155238886"
echo "   - Get Account SID and Auth Token"
echo "   - Store in Secret Manager:"
echo "     echo -n 'YOUR_SID' | gcloud secrets create TWILIO_ACCOUNT_SID --data-file=- --project=$PROJECT_ID"
echo "     echo -n 'YOUR_TOKEN' | gcloud secrets create TWILIO_AUTH_TOKEN --data-file=- --project=$PROJECT_ID"
echo ""

echo "5. Update bot with Twilio secrets:"
echo "   - Run: gcloud run services update whatsapp-bot --set-secrets=TWILIO_ACCOUNT_SID=TWILIO_ACCOUNT_SID:latest,TWILIO_AUTH_TOKEN=TWILIO_AUTH_TOKEN:latest --region=europe-west2 --project=$PROJECT_ID"
echo ""

echo "6. Configure Twilio Webhook:"
echo "   - In Twilio Console, set WhatsApp Sandbox webhook to:"
echo "   $BOT_URL"
echo ""

echo "7. Edit config.yaml:"
echo "   - Add your school sender domains"
echo "   - Add your children's names"
echo ""

echo "8. Redeploy with your configuration:"
echo "   - Run: cd self-hosting && ./deploy.sh"
echo ""

echo -e "${BLUE}📖 For detailed instructions, see MANUAL_SETUP.md${NC}"
echo ""

print_success "Setup complete! Follow the steps above to finish configuration."
