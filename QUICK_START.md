# Quick Start Guide

Get your School Email Scanner running in **25 minutes** (or 45-60 minutes if creating accounts for the first time).

---

## Time & Cost Overview

### Setup Time

| If you have... | Time needed |
|----------------|-------------|
| All accounts ready | **25 minutes** |
| Need to create accounts | **45-60 minutes** |

### Monthly Cost

**~£3-6/month** after free tier credits run out

- Google Cloud Run: £2
- Twilio WhatsApp: £0.50
- Anthropic Claude: £0.50-2
- Other services: £0.16

---

## Before You Start

### Required Accounts (Create These First)

**1. Google Cloud Account** (2 minutes)
- Go to: https://console.cloud.google.com/
- Sign in with your Google account
- Accept terms
- **Cost:** Free (no credit card for first project)

**2. Anthropic API Key** (3-5 minutes)
- Go to: https://console.anthropic.com/
- Sign up → verify email
- Settings → API Keys → Create Key
- **Copy the key** (you can't see it again!)
- **Cost:** $5 free credit, then ~£0.50-2/month

**3. Twilio WhatsApp** (10-15 minutes)
- Go to: https://www.twilio.com/try-twilio
- Sign up → verify email + phone
- Navigate: Messaging → Try WhatsApp
- Send "join YOUR-SANDBOX-CODE" from your WhatsApp to +14155238886 (replace YOUR-SANDBOX-CODE with the code shown in Twilio console)
- Get your Account SID and Auth Token
- **Cost:** $15 free trial (credit card required), then ~£0.50/month

**4. gcloud CLI** (5-10 minutes, one-time)
- Download: https://cloud.google.com/sdk/docs/install
- Install and run: `gcloud auth login`
- **Cost:** Free

---

## Setup Steps

### Step 1: Create GCP Project (2 minutes)

1. Go to: https://console.cloud.google.com/projectcreate
2. Project name: `School Email Scanner`
3. Click "Create"
4. **Note your Project ID** (shown below project name)

---

### Step 2: Clone Repository (1 minute)

```bash
git clone <your-repo-url>
cd school-email-scanner/self-hosting/
```

---

### Step 3: Run Setup Script (20 minutes)

```bash
./setup.sh
```

The script will ask you for:
- Google Cloud Project ID
- Gmail address to monitor
- WhatsApp number (format: `whatsapp:+447459075305`)
- Anthropic API key
- Twilio Account SID
- Twilio Auth Token
- School email domains (at least one)

The script will:
- ✅ Install dependencies
- ✅ Enable Google Cloud APIs
- ✅ Handle OAuth authorization (browser opens automatically)
- ✅ Deploy scanner and bot to Cloud Run
- ✅ Set up daily scheduler
- ✅ Test connections

**Time:** ~20 minutes (mostly waiting for deployments)

---

### Step 4: Configure Twilio Webhook (1 minute)

After setup completes, you'll see:

```
📋 Final Step - Configure Twilio Webhook:

1. Go to: https://console.twilio.com/us1/develop/sms/settings/whatsapp-sandbox
2. In 'When a message comes in' field, enter:
   https://your-bot-url.run.app
3. Click Save
```

Just copy-paste the URL shown and save.

---

## Test It Works

### Test 1: WhatsApp Bot (30 seconds)

Send a message to your Twilio WhatsApp number:

```
week
```

You should get a response showing this week's calendar events.

Try:
- `week` - This week's events
- `month` - This month's events
- `when is daddies dancing` - Search for specific event

---

### Test 2: Email Scanner (2 minutes)

Trigger a manual scan:

```bash
curl -X POST https://your-scanner-url.run.app/scan
```

Check logs:
```bash
gcloud run logs read school-email-scanner --project=<your-project-id>
```

The scanner runs automatically every day at 9 PM UK time.

---

## What Gets Scanned?

The scanner looks for emails from senders you specified that contain keywords like:

- permission slip
- field trip
- RSVP
- parent teacher conference
- school event
- class party
- volunteer
- deadline
- early dismissal

Edit `config.yaml` to customize keywords and senders.

---

## Next Steps

### Customize Configuration

Edit: `../config.yaml`

```yaml
children:
  - name: "Emma"
  - name: "Oliver"

sender_filters:
  - school.edu
  - notifications@parentapp.com
  - teacher@school.org

keywords:
  - your custom keywords here
```

Redeploy after changes:
```bash
gcloud run services update school-email-scanner --source=.. --project=<your-project-id>
```

---

### Change Scan Schedule

The scanner automatically runs every day at **9 PM UK time** via Google Cloud Scheduler (already set up by the script).

**To change the time:**

```bash
# Delete existing job
gcloud scheduler jobs delete scanner-daily --location=europe-west2 --project=<your-project-id>

# Create new job with different time
gcloud scheduler jobs create http scanner-daily \
    --location=europe-west2 \
    --schedule="0 7 * * *" \
    --uri="https://your-scanner-url.run.app/scan" \
    --http-method=POST \
    --time-zone="Europe/London" \
    --project=<your-project-id>
```

**Schedule examples:**
- `0 7 * * *` - 7 AM daily
- `0 21 * * *` - 9 PM daily (default)
- `0 9 * * 1-5` - 9 AM Monday-Friday only
- `0 18 * * 0` - 6 PM Sundays only

**To change timezone:**

Replace `Europe/London` with your timezone:
- `America/New_York`
- `America/Los_Angeles`
- `Asia/Singapore`

Full list: https://en.wikipedia.org/wiki/List_of_tz_database_time_zones

**To disable automatic scanning:**

```bash
# Pause the job (keeps configuration)
gcloud scheduler jobs pause scanner-daily --location=europe-west2 --project=<your-project-id>

# Resume later
gcloud scheduler jobs resume scanner-daily --location=europe-west2 --project=<your-project-id>

# Or delete completely
gcloud scheduler jobs delete scanner-daily --location=europe-west2 --project=<your-project-id>
```

You can still trigger manual scans anytime with:
```bash
curl -X POST https://your-scanner-url.run.app/scan
```

---

### Monitor Usage & Costs

**Check costs:**
https://console.cloud.google.com/billing

**View logs:**
```bash
# Scanner logs
gcloud run logs read school-email-scanner

# Bot logs  
gcloud run logs read whatsapp-bot
```

**Trigger manual scan:**
```bash
curl -X POST https://your-scanner-url.run.app/scan
```

---

## Troubleshooting

### "Access blocked: This app hasn't verified"

During OAuth, click:
1. "Advanced" (bottom left)
2. "Go to School Email Scanner (unsafe)"
3. "Continue"

This is normal - you're the only user, so Google verification isn't needed.

---

### "No events found" when scanning

**Check:**
1. Are emails coming from domains in `config.yaml` sender_filters?
2. Do emails contain keywords from the keywords list?
3. Are emails in your Gmail inbox (not trash/spam)?

**Test specific email:**
Send yourself a test email from a school domain with keyword "permission slip" in the subject.

---

### WhatsApp bot doesn't respond

**Check:**
1. Did you configure the webhook in Twilio?
2. Is webhook URL correct (check it includes `https://`)?
3. Did you join the WhatsApp sandbox?

**Verify webhook:**
```bash
curl https://your-bot-url.run.app/health
```

Should return: `{"status":"healthy"}`

---

### Bot says "No events on that date"

Events must be in your Google Calendar. The bot reads from the calendar you authenticated with during OAuth setup.

---

### "Invalid credentials" errors

Your OAuth token may have expired. Re-run OAuth:

```bash
cd self-hosting/
python3 oauth_setup.py
```

Then update the secret:
```bash
base64 -i token.pickle | gcloud secrets versions add GOOGLE_TOKEN_BASE64 --data-file=-
```

---

## Advanced: Production WhatsApp

The sandbox works for testing but has limitations:
- Only 1 recipient (you)
- Messages say "Sent from your Twilio Sandbox"
- Sandbox expires after 3 days of inactivity

**To use production WhatsApp:**

1. Apply for WhatsApp Business approval:
   - https://console.twilio.com/us1/develop/sms/settings/whatsapp-sender
   - Requires business verification (~1-2 weeks)
   - Costs: $0.005/message

2. Update bot environment variable:
   ```bash
   gcloud run services update whatsapp-bot \
       --set-env-vars=TWILIO_PHONE_NUMBER=whatsapp:+14155238886 \
       --project=<your-project-id>
   ```

---

## Uninstall / Cleanup

To remove everything:

```bash
# Delete Cloud Run services
gcloud run services delete school-email-scanner --region=europe-west2
gcloud run services delete whatsapp-bot --region=europe-west2

# Delete scheduler job
gcloud scheduler jobs delete scanner-daily --location=europe-west2

# Delete secrets
gcloud secrets delete ANTHROPIC_API_KEY
gcloud secrets delete GOOGLE_TOKEN_BASE64
gcloud secrets delete TWILIO_ACCOUNT_SID
gcloud secrets delete TWILIO_AUTH_TOKEN

# Delete Firestore (optional, permanent!)
gcloud firestore databases delete --database="(default)"

# Delete entire project (nuclear option)
gcloud projects delete <your-project-id>
```

---

## Support

- 📖 [Full Documentation](README.md)
- 🔐 [OAuth Setup Guide](OAUTH_SETUP.md)
- 🐛 [Report Issues](https://github.com/yourusername/school-email-scanner/issues)

---

## Summary

✅ **Total time:** 25 minutes (with accounts) or 45-60 minutes (first time)  
✅ **Total cost:** ~£3-6/month  
✅ **Maintenance:** Zero - runs automatically  
✅ **Privacy:** Your data never leaves your Google Cloud  

The scanner runs daily at 9 PM, and you can query your calendar anytime via WhatsApp.
