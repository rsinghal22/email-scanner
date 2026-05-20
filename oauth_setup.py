#!/usr/bin/env python3
"""
OAuth Setup Script for School Email Scanner
Handles Google OAuth authorization and saves token for scanner use.
"""

import os
import sys
import pickle
from pathlib import Path

# Check prerequisites
try:
    from google_auth_oauthlib.flow import InstalledAppFlow
    from google.auth.transport.requests import Request
    from googleapiclient.discovery import build
except ImportError:
    print("❌ Required packages not installed.")
    print("   Run: pip install google-auth-oauthlib google-auth-httplib2 google-api-python-client")
    sys.exit(1)

# OAuth scopes
SCOPES = [
    'https://www.googleapis.com/auth/gmail.readonly',
    'https://www.googleapis.com/auth/calendar'
]

def main():
    print("=" * 60)
    print("School Email Scanner - OAuth Setup")
    print("=" * 60)
    print()

    # Check for credentials.json
    if not os.path.exists('credentials.json'):
        print("❌ credentials.json not found!")
        print()
        print("You need to create OAuth credentials first.")
        print("Follow the guide: OAUTH_SETUP.md")
        print()
        print("Quick steps:")
        print("1. Go to: https://console.cloud.google.com/apis/credentials")
        print("2. Create OAuth 2.0 Client ID (Desktop app)")
        print("3. Download as credentials.json")
        print("4. Place in this folder")
        sys.exit(1)

    print("✅ Found credentials.json")
    print()

    # Check if token already exists
    token_file = 'token.pickle'
    creds = None

    if os.path.exists(token_file):
        print("⚠️  Existing token found.")
        response = input("   Delete and create new token? (y/n): ")
        if response.lower() != 'y':
            print("   Keeping existing token.")
            return
        os.remove(token_file)
        print("   Deleted old token.")
        print()

    # Load credentials from file
    try:
        flow = InstalledAppFlow.from_client_secrets_file(
            'credentials.json',
            SCOPES
        )
    except Exception as e:
        print(f"❌ Error loading credentials.json: {e}")
        print()
        print("Make sure you downloaded the file correctly from Google Cloud Console.")
        sys.exit(1)

    print("Opening browser for authorization...")
    print()
    print("You'll see:")
    print('  "Google hasn\'t verified this app"')
    print()
    print("This is normal! Click:")
    print('  1. "Advanced" (bottom left)')
    print('  2. "Go to School Email Scanner (unsafe)"')
    print('  3. "Continue"')
    print()

    try:
        # Run OAuth flow
        creds = flow.run_local_server(
            port=8080,
            success_message='Authorization successful! You can close this window.',
            open_browser=True
        )
    except Exception as e:
        print(f"❌ Authorization failed: {e}")
        print()
        print("Common issues:")
        print("  - You clicked 'Cancel' - try again and click 'Continue'")
        print("  - Port 8080 is in use - close other applications")
        print("  - You're not a test user - add yourself in OAuth consent screen")
        sys.exit(1)

    # Save token
    try:
        with open(token_file, 'wb') as token:
            pickle.dump(creds, token)
        print()
        print("✅ Authorization successful!")
        print(f"✅ Token saved to {token_file}")
        print()
    except Exception as e:
        print(f"❌ Error saving token: {e}")
        sys.exit(1)

    # Test the credentials
    print("Testing credentials...")
    print()

    try:
        # Test Gmail API
        gmail_service = build('gmail', 'v1', credentials=creds)
        profile = gmail_service.users().getProfile(userId='me').execute()
        email = profile.get('emailAddress')
        print(f"✅ Gmail API: Connected as {email}")

        # Test Calendar API
        calendar_service = build('calendar', 'v3', credentials=creds)
        calendars = calendar_service.calendarList().list().execute()
        calendar_count = len(calendars.get('items', []))
        print(f"✅ Calendar API: Found {calendar_count} calendar(s)")
        print()

    except Exception as e:
        print(f"⚠️  API test failed: {e}")
        print()
        print("The token was saved, but API access isn't working.")
        print()
        print("Check:")
        print("  - Gmail API is enabled in Google Cloud Console")
        print("  - Google Calendar API is enabled in Google Cloud Console")
        print()
        print("To enable:")
        print("  https://console.cloud.google.com/apis/library")
        print()
        sys.exit(1)

    print("=" * 60)
    print("✅ Setup Complete!")
    print("=" * 60)
    print()
    print("Files created:")
    print(f"  - {token_file} (your access token)")
    print()
    print("⚠️  Keep these files private:")
    print("  - credentials.json")
    print(f"  - {token_file}")
    print()
    print("Next steps:")
    print("  1. Continue with main setup: ./setup.sh")
    print("  2. Or test manually: python3 test_auth.py")
    print()

if __name__ == '__main__':
    main()
