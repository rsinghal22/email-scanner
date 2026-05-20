#!/usr/bin/env python3
"""
Test OAuth credentials
Verifies that Gmail and Calendar APIs are accessible
"""

import os
import sys
import pickle
from datetime import datetime, timedelta

try:
    from googleapiclient.discovery import build
    from google.auth.transport.requests import Request
except ImportError:
    print("❌ Required packages not installed.")
    print("   Run: pip install google-api-python-client google-auth-httplib2")
    sys.exit(1)

def test_credentials():
    print("=" * 60)
    print("Testing OAuth Credentials")
    print("=" * 60)
    print()

    # Check for token
    if not os.path.exists('token.pickle'):
        print("❌ token.pickle not found!")
        print()
        print("Run first: python3 oauth_setup.py")
        sys.exit(1)

    # Load token
    try:
        with open('token.pickle', 'rb') as token:
            creds = pickle.load(token)
    except Exception as e:
        print(f"❌ Error loading token: {e}")
        sys.exit(1)

    # Refresh if expired
    if creds.expired and creds.refresh_token:
        print("🔄 Token expired, refreshing...")
        try:
            creds.refresh(Request())
            # Save refreshed token
            with open('token.pickle', 'wb') as token:
                pickle.dump(creds, token)
            print("✅ Token refreshed")
            print()
        except Exception as e:
            print(f"❌ Token refresh failed: {e}")
            print()
            print("Your token may have been revoked.")
            print("Run: python3 oauth_setup.py")
            sys.exit(1)

    # Test Gmail API
    print("Testing Gmail API...")
    try:
        gmail = build('gmail', 'v1', credentials=creds)

        # Get profile
        profile = gmail.users().getProfile(userId='me').execute()
        email = profile.get('emailAddress')
        total_messages = profile.get('messagesTotal', 0)

        # Get recent emails
        week_ago = (datetime.now() - timedelta(days=7)).strftime('%Y/%m/%d')
        results = gmail.users().messages().list(
            userId='me',
            q=f'after:{week_ago}',
            maxResults=10
        ).execute()
        recent_count = len(results.get('messages', []))

        print(f"✅ Gmail API: Connected")
        print(f"   Email: {email}")
        print(f"   Total messages: {total_messages:,}")
        print(f"   Messages in last 7 days: {recent_count}")
        print()

    except Exception as e:
        print(f"❌ Gmail API: Failed")
        print(f"   Error: {e}")
        print()
        return False

    # Test Calendar API
    print("Testing Calendar API...")
    try:
        calendar = build('calendar', 'v3', credentials=creds)

        # List calendars
        calendars = calendar.calendarList().list().execute()
        calendar_list = calendars.get('items', [])

        # Get upcoming events
        now = datetime.utcnow().isoformat() + 'Z'
        week_later = (datetime.utcnow() + timedelta(days=7)).isoformat() + 'Z'

        events_result = calendar.events().list(
            calendarId='primary',
            timeMin=now,
            timeMax=week_later,
            maxResults=10,
            singleEvents=True,
            orderBy='startTime'
        ).execute()

        events = events_result.get('items', [])

        print(f"✅ Calendar API: Connected")
        print(f"   Calendars: {len(calendar_list)}")
        print(f"   Upcoming events (next 7 days): {len(events)}")

        if events:
            print(f"   Next event: {events[0].get('summary', 'Untitled')}")
        print()

    except Exception as e:
        print(f"❌ Calendar API: Failed")
        print(f"   Error: {e}")
        print()
        return False

    # Success
    print("=" * 60)
    print("✅ All Systems Operational!")
    print("=" * 60)
    print()
    print("Your credentials are working correctly.")
    print("You can now deploy the scanner.")
    print()
    return True

if __name__ == '__main__':
    success = test_credentials()
    sys.exit(0 if success else 1)
