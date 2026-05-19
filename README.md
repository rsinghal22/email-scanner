# Self-Hosting School Email Scanner

This guide helps you deploy your own instance of the School Email Scanner for your family.

## What You'll Get

- 📧 **Daily email scanning** from your chosen school senders
- 📱 **WhatsApp summaries** every morning with upcoming events and action items
- 📅 **Automatic calendar integration** - events added to Google Calendar
- 💬 **WhatsApp Q&A bot** - ask questions about school emails anytime

## Cost

Running your own instance costs approximately **$2-5/month** in Google Cloud:
- Cloud Run: ~$1/month
- Cloud Functions: ~$1/month
- Cloud Scheduler: ~$0.10/month
- Firestore: Free tier (easily sufficient)
- Twilio WhatsApp Sandbox: Free (limited) or $1.50/month (production)

## Prerequisites

Before you start, you'll need:

1. **Google Cloud Account** - [Sign up here](https://cloud.google.com)
2. **Twilio Account** - [Sign up here](https://www.twilio.com/try-twilio)
3. **Anthropic API Key** - [Get it here](https://console.anthropic.com/)
4. **Command-line tools installed:**
   - `gcloud` CLI - [Install](https://cloud.google.com/sdk/docs/install)
   - `node` and `npm` - [Install](https://nodejs.org/)
   - `git`

## Architecture

Your self-hosted setup includes:

```
┌─────────────────────────────────────────────────────┐
│                  Google Cloud                        │
│                                                      │
│  ┌──────────────┐      ┌──────────────┐            │
│  │Cloud Scheduler│─────>│Scanner       │            │
│  │(Daily 9 PM)   │      │(Cloud Run)   │            │
│  └──────────────┘      └──────────────┘            │
│                              │                       │
│                              v                       │
│                        ┌──────────┐                 │
│                        │Firestore │                 │
│                        │(Database)│                 │
│                        └──────────┘                 │
│                              ^                       │
│  ┌──────────────┐           │                       │
│  │WhatsApp Bot  │───────────┘                       │
│  │(Cloud Run)   │<─────Twilio Webhook               │
│  └──────────────┘                                   │
│         │                                            │
└─────────┼────────────────────────────────────────────┘
          │
          v
    ┌──────────┐
    │ WhatsApp │
    │  (You)   │
    └──────────┘
```

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/school-email-scanner.git
cd school-email-scanner/self-hosting
```

### 2. Run the Setup Script

```bash
chmod +x setup.sh
./setup.sh
```

The setup script will:
- Create a Google Cloud project
- Enable required APIs
- Set up secrets
- Deploy Cloud Run services
- Create Cloud Scheduler job
- Guide you through manual configuration steps

### 3. Configure OAuth

The script will prompt you to:
1. Set up Google OAuth credentials
2. Authorize Gmail access
3. Configure your school sender filters
4. Set up Twilio WhatsApp

## Manual Setup (If You Prefer)

See [MANUAL_SETUP.md](./MANUAL_SETUP.md) for step-by-step instructions without the automation script.

## Configuration

### Email Senders to Monitor

Edit `config.yaml` to specify which email senders to scan:

```yaml
sender_filters:
  - school-name.edu
  - notifications@parentapp.com
  - classroom.google.com
```

### Children's Names

Add your children's names so the scanner can filter relevant events:

```yaml
children:
  - name: "Emma"
  - name: "James"
```

## Updating Your Instance

To update to the latest version:

```bash
git pull
./deploy.sh
```

## Troubleshooting

See [TROUBLESHOOTING.md](./TROUBLESHOOTING.md) for common issues and solutions.

## Support

- 📖 [Full Documentation](./docs/)
- 🐛 [Report Issues](https://github.com/yourusername/school-email-scanner/issues)
- 💬 [Discussions](https://github.com/yourusername/school-email-scanner/discussions)

## Privacy & Security

When you self-host:
- ✅ Your emails never leave your Google account (scanner reads, doesn't store)
- ✅ Event data stored in YOUR Firestore database
- ✅ OAuth tokens stored in YOUR Secret Manager
- ✅ No third parties have access to your data

## Next Steps

After deployment:
1. Test by sending yourself a test school email
2. Wait for the daily scan (9 PM) or trigger manually
3. Receive your first WhatsApp summary the next morning (8 AM)
4. Try asking questions via WhatsApp!

## License

MIT License - See [LICENSE](../LICENSE)
