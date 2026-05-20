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
echo -e "${YELLOW}⏱️  Time required: ~25 minutes${NC}"
echo ""
print_info "You'll need:"
echo "  ✅ Google Cloud Project (create manually first)"
echo "  ✅ Anthropic API key (get at: console.anthropic.com)"
echo "  ✅ Twilio account + WhatsApp sandbox (twilio.com)"
echo "  ✅ Gmail address to monitor"
echo ""
print_warning "First-time setup? Allow 45-60 minutes for account creation"
echo ""
read -p "Press Enter to continue..."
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

# Cleanup on error
cleanup() {
    if [ $? -ne 0 ]; then
        echo ""
        print_error "Setup failed!"
        print_info "Resources created so far:"
        print_info "  - Project: $PROJECT_ID"
        if [ ! -z "$SCANNER_URL" ]; then
            print_info "  - Scanner: $SCANNER_URL"
        fi
        if [ ! -z "$BOT_URL" ]; then
            print_info "  - Bot: $BOT_URL"
        fi
        echo ""
        print_info "To retry: gcloud config set project $PROJECT_ID && ./setup.sh"
    fi
}
trap cleanup EXIT

# Check prerequisites
echo -e "${BLUE}Checking prerequisites...${NC}"

if ! command -v gcloud &> /dev/null; then
    print_error "gcloud CLI not found. Install: https://cloud.google.com/sdk/docs/install"
    exit 1
fi
print_success "gcloud CLI found"

if ! command -v python3 &> /dev/null; then
    print_error "Python 3 not found"
    exit 1
fi
print_success "Python 3 found"

# Check Python packages
if ! python3 -c "import google_auth_oauthlib" 2>/dev/null; then
    print_warning "Required Python packages not installed"
    print_info "Installing from requirements.txt..."
    cd ..
    pip3 install -r requirements.txt
    cd self-hosting
    print_success "Python packages installed"
fi

# Check for OAuth setup files
if [ ! -f "oauth_setup.py" ]; then
    print_error "oauth_setup.py not found!"
    print_info "This file should be in the self-hosting directory"
    exit 1
fi
print_success "OAuth setup script found"

# Cost estimate
echo ""
print_warning "💰 Estimated Monthly Cost:"
echo "  - Cloud Run: ~£2-5/month"
echo "  - Cloud Scheduler: ~£0.10/month"
echo "  - Secret Manager: £0.06/month"
echo "  - Firestore: Free tier (sufficient)"
echo "  - TOTAL: ~£3-6/month"
echo ""
read -p "Continue with setup? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 0
fi

# Get configuration from user
echo ""
echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}Configuration${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

# Project ID (must be created manually)
print_info "First, create a Google Cloud Project manually:"
print_info "1. Go to: https://console.cloud.google.com/projectcreate"
print_info "2. Create a project (e.g., 'school-scanner')"
print_info "3. Note the Project ID (shown below project name)"
echo ""

read -p "Enter your Google Cloud Project ID: " PROJECT_ID
if [ -z "$PROJECT_ID" ]; then
    print_error "Project ID is required"
    print_info "Create project at: https://console.cloud.google.com/projectcreate"
    exit 1
fi

# Verify project exists
if ! gcloud projects describe $PROJECT_ID &>/dev/null; then
    print_error "Project '$PROJECT_ID' not found or you don't have access"
    print_info "Make sure:"
    print_info "  1. The project exists"
    print_info "  2. You're logged into the correct Google account: gcloud auth list"
    print_info "  3. You have owner/editor permissions on the project"
    exit 1
fi
print_success "Project found"

# Get user inputs
read -p "Enter your Gmail address: " GMAIL_ADDRESS
if [[ ! $GMAIL_ADDRESS =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
    print_error "Invalid email format"
    exit 1
fi

print_info "WhatsApp number format: whatsapp:+1234567890"
read -p "Enter your WhatsApp number: " WHATSAPP_NUMBER
if [[ ! $WHATSAPP_NUMBER =~ ^whatsapp:\+[0-9]{10,15}$ ]]; then
    print_error "Invalid format. Must be: whatsapp:+<country_code><number>"
    print_info "Example: whatsapp:+447459075305"
    exit 1
fi

read -s -p "Enter your Anthropic API key: " ANTHROPIC_API_KEY
echo ""
if [ -z "$ANTHROPIC_API_KEY" ]; then
    print_error "Anthropic API key is required"
    print_info "Get one at: https://console.anthropic.com/settings/keys"
    exit 1
fi

# Validate Anthropic API key
print_info "Validating Anthropic API key..."
if ! curl -s -f -H "x-api-key: $ANTHROPIC_API_KEY" \
     -H "anthropic-version: 2023-06-01" \
     -H "content-type: application/json" \
     -d '{"model":"claude-3-5-sonnet-20241022","max_tokens":1,"messages":[{"role":"user","content":"test"}]}' \
     https://api.anthropic.com/v1/messages > /dev/null 2>&1; then
    print_error "Invalid Anthropic API key"
    exit 1
fi
print_success "API key validated"

# Get at least one school sender domain
echo ""
print_info "Enter school email domains (at least one required)"
print_info "Examples: school.edu, notifications@parentapp.com"
echo ""
SENDER_DOMAINS=()
while true; do
    read -p "School sender domain ${#SENDER_DOMAINS[@]}: " SENDER
    if [ -z "$SENDER" ]; then
        if [ ${#SENDER_DOMAINS[@]} -eq 0 ]; then
            print_error "At least one sender domain is required"
            continue
        fi
        break
    fi
    SENDER_DOMAINS+=("$SENDER")
done

# Set project
echo ""
echo -e "${BLUE}Setting up Google Cloud project...${NC}"
gcloud config set project $PROJECT_ID

# Enable billing check
print_warning "Make sure billing is enabled for project: $PROJECT_ID"
print_info "Visit: https://console.cloud.google.com/billing/linkedaccount?project=$PROJECT_ID"
print_info "You'll need a payment method but won't be charged on free tier"
read -p "Press Enter when billing is enabled..."

# Enable required APIs
echo ""
echo -e "${BLUE}Enabling required APIs (this may take a few minutes)...${NC}"

APIS=(
    "run.googleapis.com"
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

# Create Firestore database with flexible region
echo ""
echo -e "${BLUE}Creating Firestore database...${NC}"

# Try user's default region, then fallback to common regions
DEFAULT_REGION=$(gcloud config get compute/region 2>/dev/null || echo "us-central1")

for region in $DEFAULT_REGION us-central1 us-east1 europe-west2; do
    if gcloud firestore databases create --location=$region --project=$PROJECT_ID 2>/dev/null; then
        print_success "Firestore created in $region"
        FIRESTORE_REGION=$region
        break
    fi
done

if [ -z "$FIRESTORE_REGION" ]; then
    print_warning "Firestore may already exist, continuing..."
fi

# OAuth Setup
echo ""
echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}Google OAuth Setup${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

print_info "Follow OAUTH_SETUP.md for detailed instructions"
print_info "Quick steps:"
echo "1. Go to: https://console.cloud.google.com/apis/credentials?project=$PROJECT_ID"
echo "2. Create OAuth 2.0 Client ID (Desktop application)"
echo "3. Download as credentials.json in this directory"
echo ""

# Check for credentials.json
while [ ! -f "credentials.json" ]; do
    read -p "Place credentials.json in this directory, then press Enter..."
    if [ ! -f "credentials.json" ]; then
        print_error "credentials.json not found"
    fi
done
print_success "credentials.json found"

# Run OAuth setup
print_info "Running OAuth authorization (browser will open)..."
if ! python3 oauth_setup.py; then
    print_error "OAuth setup failed"
    exit 1
fi

if [ ! -f "token.pickle" ]; then
    print_error "token.pickle not created"
    exit 1
fi
print_success "OAuth token created"

# Create secrets
echo ""
echo -e "${BLUE}Creating secrets...${NC}"

# Anthropic API key
echo -n "$ANTHROPIC_API_KEY" | gcloud secrets create ANTHROPIC_API_KEY --data-file=- --project=$PROJECT_ID 2>/dev/null || \
    echo -n "$ANTHROPIC_API_KEY" | gcloud secrets versions add ANTHROPIC_API_KEY --data-file=- --project=$PROJECT_ID
print_success "Anthropic API key stored"

# Google token
print_info "Uploading Google OAuth token..."
base64 -i token.pickle | gcloud secrets create GOOGLE_TOKEN_BASE64 --data-file=- --project=$PROJECT_ID 2>/dev/null || \
    base64 -i token.pickle | gcloud secrets versions add GOOGLE_TOKEN_BASE64 --data-file=- --project=$PROJECT_ID
print_success "Google token stored"

# Twilio setup
echo ""
echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}Twilio WhatsApp Setup${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

print_info "Set up Twilio WhatsApp:"
echo "1. Go to: https://console.twilio.com/us1/develop/sms/try-it-out/whatsapp-learn"
echo "2. Join sandbox: Send 'join <code>' to +14155238886 from your WhatsApp"
echo "3. Get Account SID and Auth Token from: https://console.twilio.com/"
echo ""

read -p "Enter Twilio Account SID: " TWILIO_SID
if [ -z "$TWILIO_SID" ]; then
    print_error "Twilio SID is required"
    exit 1
fi

read -s -p "Enter Twilio Auth Token: " TWILIO_TOKEN
echo ""
if [ -z "$TWILIO_TOKEN" ]; then
    print_error "Twilio Auth Token is required"
    exit 1
fi

# Store Twilio secrets
echo -n "$TWILIO_SID" | gcloud secrets create TWILIO_ACCOUNT_SID --data-file=- --project=$PROJECT_ID 2>/dev/null || \
    echo -n "$TWILIO_SID" | gcloud secrets versions add TWILIO_ACCOUNT_SID --data-file=- --project=$PROJECT_ID
print_success "Twilio SID stored"

echo -n "$TWILIO_TOKEN" | gcloud secrets create TWILIO_AUTH_TOKEN --data-file=- --project=$PROJECT_ID 2>/dev/null || \
    echo -n "$TWILIO_TOKEN" | gcloud secrets versions add TWILIO_AUTH_TOKEN --data-file=- --project=$PROJECT_ID
print_success "Twilio Auth Token stored"

# Create config.yaml
echo ""
echo -e "${BLUE}Creating configuration file...${NC}"

# Build sender_filters array for YAML
SENDER_YAML=""
for sender in "${SENDER_DOMAINS[@]}"; do
    SENDER_YAML="${SENDER_YAML}  - ${sender}\n"
done

cat > ../config.yaml <<EOF
# School Email Scanner Configuration

children:
  - name: "Child1"
  # Add more children as needed:
  # - name: "Child2"

sender_filters:
$(echo -e "$SENDER_YAML")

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
  - half day
  - assembly
  - sports day
  - book fair

summary_email: $GMAIL_ADDRESS

# Days to scan (default: 7)
days_to_scan: 7
EOF

print_success "Configuration file created at ../config.yaml"

# Add HTTP wrapper to scanner.py
echo ""
echo -e "${BLUE}Adding HTTP endpoint to scanner...${NC}"

cd ..

# Check if scanner already has Flask
if ! grep -q "from flask import Flask" scanner.py; then
    print_info "Adding Flask HTTP wrapper to scanner.py..."

    # Create HTTP wrapper
    cat > scanner_http.py <<'EOF'
#!/usr/bin/env python3
"""
HTTP wrapper for scanner.py - allows Cloud Scheduler to trigger scans
"""
from flask import Flask, request, jsonify
import scanner
import os

app = Flask(__name__)

@app.route('/', methods=['POST', 'GET'])
@app.route('/scan', methods=['POST', 'GET'])
def trigger_scan():
    """Trigger email scan"""
    try:
        # Import and run scanner
        result = scanner.main()

        return jsonify({
            "status": "success",
            "message": "Scan completed",
            "result": result
        }), 200
    except Exception as e:
        return jsonify({
            "status": "error",
            "message": str(e)
        }), 500

@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint"""
    return jsonify({"status": "healthy"}), 200

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    app.run(host='0.0.0.0', port=port)
EOF
    print_success "HTTP wrapper created"
fi

cd self-hosting

# Deploy scanner service
echo ""
echo -e "${BLUE}Deploying scanner service...${NC}"

cd ..
gcloud run deploy school-email-scanner \
    --source=. \
    --region=europe-west2 \
    --allow-unauthenticated \
    --set-secrets=ANTHROPIC_API_KEY=ANTHROPIC_API_KEY:latest,GOOGLE_TOKEN_BASE64=GOOGLE_TOKEN_BASE64:latest \
    --set-env-vars=GCP_PROJECT_ID=$PROJECT_ID,GMAIL_TOKEN=GOOGLE_TOKEN_BASE64 \
    --timeout=540s \
    --memory=512Mi \
    --command=python \
    --args=scanner_http.py \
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
    --set-secrets=ANTHROPIC_API_KEY=ANTHROPIC_API_KEY:latest,GOOGLE_TOKEN_BASE64=GOOGLE_TOKEN_BASE64:latest,TWILIO_ACCOUNT_SID=TWILIO_ACCOUNT_SID:latest,TWILIO_AUTH_TOKEN=TWILIO_AUTH_TOKEN:latest \
    --set-env-vars=GCP_PROJECT_ID=$PROJECT_ID,YOUR_WHATSAPP_NUMBER=$WHATSAPP_NUMBER \
    --timeout=60s \
    --memory=512Mi \
    --command=python \
    --args=whatsapp_bot_v2.py \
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
    --uri="$SCANNER_URL/scan" \
    --http-method=POST \
    --time-zone="Europe/London" \
    --project=$PROJECT_ID \
    --quiet 2>/dev/null || print_info "Scheduler job already exists"

print_success "Scheduler configured (runs daily at 9 PM UK time)"

# Test scanner
echo ""
echo -e "${BLUE}Testing scanner connection...${NC}"
if curl -s -f "$SCANNER_URL/health" > /dev/null; then
    print_success "Scanner is responding"
else
    print_warning "Scanner health check failed (may take a few seconds to start)"
fi

# Summary and next steps
echo ""
echo -e "${GREEN}============================================================${NC}"
echo -e "${GREEN}✅ Setup Complete!${NC}"
echo -e "${GREEN}============================================================${NC}"
echo ""

echo -e "${BLUE}📋 Your Services:${NC}"
echo ""
echo "Scanner: $SCANNER_URL"
echo "Bot: $BOT_URL"
echo ""

echo -e "${YELLOW}📋 Final Step - Configure Twilio Webhook:${NC}"
echo ""
echo "1. Go to: https://console.twilio.com/us1/develop/sms/settings/whatsapp-sandbox"
echo "2. In 'When a message comes in' field, enter:"
echo "   $BOT_URL"
echo "3. Click Save"
echo ""

echo -e "${BLUE}🧪 Testing:${NC}"
echo ""
echo "1. Send a WhatsApp message to your Twilio sandbox number:"
echo "   'week' - see this week's events"
echo "   'month' - see this month's events"
echo ""
echo "2. Trigger a manual scan:"
echo "   curl -X POST $SCANNER_URL/scan"
echo ""
echo "3. Check logs:"
echo "   gcloud run logs read school-email-scanner --project=$PROJECT_ID"
echo "   gcloud run logs read whatsapp-bot --project=$PROJECT_ID"
echo ""

echo -e "${BLUE}📖 Documentation:${NC}"
echo "  - OAUTH_SETUP.md - OAuth troubleshooting"
echo "  - ../config.yaml - Scanner configuration"
echo ""

print_success "Your School Email Scanner is ready!"
echo ""
