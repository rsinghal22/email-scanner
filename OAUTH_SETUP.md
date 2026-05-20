# Google OAuth Setup Guide

This guide walks you through creating OAuth credentials so the scanner can access your Gmail and Google Calendar.

**Time required:** 5 minutes  
**Cost:** Free

---

## What You're Creating

OAuth credentials let the scanner read your Gmail and add events to your calendar. You maintain full control - you can revoke access anytime.

**What the scanner CAN do:**
- ✅ Read emails from senders you specify
- ✅ Add events to your Google Calendar

**What the scanner CANNOT do:**
- ❌ Send emails on your behalf
- ❌ Delete or modify existing emails
- ❌ Access emails from senders you don't specify

---

## Step 1: Create a Google Cloud Project

1. Go to [Google Cloud Console](https://console.cloud.google.com/)

2. Click **"Select a project"** dropdown at the top

3. Click **"New Project"**

4. Enter project details:
   - **Project name:** `School Email Scanner`
   - **Organization:** Leave as "No organization"
   
5. Click **"Create"**

6. Wait 10-30 seconds for the project to be created

7. Select your new project from the dropdown

✅ **You now have a Google Cloud project!**

---

## Step 2: Enable Required APIs

Your project needs permission to access Gmail and Calendar APIs.

1. Go to [APIs & Services](https://console.cloud.google.com/apis/library)

2. Search for **"Gmail API"**

3. Click **"Gmail API"** from results

4. Click **"Enable"** button

5. Wait for it to enable (5-10 seconds)

6. Click the back arrow or go back to [API Library](https://console.cloud.google.com/apis/library)

7. Search for **"Google Calendar API"**

8. Click **"Google Calendar API"** from results

9. Click **"Enable"** button

✅ **APIs enabled!**

---

## Step 3: Configure OAuth Consent Screen

This is what you'll see when authorizing the app.

1. Go to [OAuth consent screen](https://console.cloud.google.com/apis/credentials/consent)

2. Select **"External"** (unless you have Google Workspace)

3. Click **"Create"**

4. Fill in **required fields only**:

   **App information:**
   - **App name:** `School Email Scanner`
   - **User support email:** (your email - select from dropdown)

   **Developer contact information:**
   - **Email addresses:** (your email)

5. Click **"Save and Continue"**

6. On **"Scopes"** page:
   - Click **"Add or Remove Scopes"**
   - Filter by "Gmail" and select:
     - `Gmail API .../auth/gmail.readonly` (Read all resources and metadata)
   - Filter by "Calendar" and select:
     - `Calendar API .../auth/calendar` (See, edit, share, and permanently delete all calendars)
   - Click **"Update"**
   - Click **"Save and Continue"**

7. On **"Test users"** page:
   - Click **"+ Add Users"**
   - Enter your Gmail address
   - Click **"Add"**
   - Click **"Save and Continue"**

8. Review summary and click **"Back to Dashboard"**

✅ **OAuth consent configured!**

**Note:** You'll see a warning "App not verified" - this is normal. You're the only user, so verification isn't needed.

---

## Step 4: Create OAuth Credentials

Now create the actual credentials file.

1. Go to [Credentials page](https://console.cloud.google.com/apis/credentials)

2. Click **"+ Create Credentials"** at the top

3. Select **"OAuth client ID"**

4. Choose application type:
   - Select **"Desktop app"**
   - **Name:** `School Scanner Desktop`

5. Click **"Create"**

6. You'll see "OAuth client created" popup:
   - Click **"Download JSON"**
   - Save file as `credentials.json` in your scanner folder

7. Click **"OK"** to close popup

✅ **Credentials downloaded!**

---

## Step 5: Authorize the Scanner

Now run the authorization script to get your access token.

1. Open terminal in your scanner folder

2. Make sure `credentials.json` is in this folder:
   ```bash
   ls credentials.json
   ```

3. Run the authorization script:
   ```bash
   python3 oauth_setup.py
   ```

4. **Your browser will open automatically** showing:
   ```
   Google hasn't verified this app
   
   This app hasn't been verified by Google yet.
   ```
   
5. Click **"Advanced"** (bottom left)

6. Click **"Go to School Email Scanner (unsafe)"**

7. Review permissions:
   - ✅ Read all your email messages and settings
   - ✅ See, edit, share, and permanently delete all calendars
   
8. Click **"Continue"**

9. You'll see:
   ```
   The authentication flow has completed. You may close this window.
   ```

10. Check terminal - you should see:
    ```
    ✅ Authorization successful!
    ✅ Token saved to token.pickle
    ```

✅ **Authorization complete!**

---

## Step 6: Verify It Works

Test that your credentials work:

```bash
python3 test_auth.py
```

You should see:
```
✅ Gmail API: Connected
✅ Calendar API: Connected
✅ Found 10 emails in last 7 days
✅ Found 5 upcoming calendar events

All systems operational!
```

If you see any ❌ errors, see [Troubleshooting](#troubleshooting) below.

---

## Files Created

After setup, you should have these files:

```
your-scanner-folder/
  credentials.json    # OAuth credentials (keep private!)
  token.pickle        # Access token (keep private!)
```

**⚠️ IMPORTANT:** These files contain access to your Gmail and Calendar.
- ✅ DO include them in your deployment
- ❌ DO NOT commit them to public Git repos
- ❌ DO NOT share them with others

Add to your `.gitignore`:
```
credentials.json
token.pickle
token_*.pickle
```

---

## Troubleshooting

### "credentials.json not found"

**Problem:** File isn't in the right location.

**Solution:**
```bash
# Check where you are
pwd

# Check if file exists
ls -la credentials.json

# Move to correct location if needed
mv ~/Downloads/credentials.json .
```

---

### "Access blocked: This app hasn't been verified"

**Problem:** You didn't add yourself as a test user.

**Solution:**
1. Go to [OAuth consent screen](https://console.cloud.google.com/apis/credentials/consent)
2. Click **"Edit App"**
3. Go to **"Test users"** section
4. Click **"+ Add Users"**
5. Enter your Gmail address
6. Click **"Save"**
7. Try authorization again

---

### "The user did not consent to the required scopes"

**Problem:** You clicked "Cancel" or didn't grant all permissions.

**Solution:**
1. Delete `token.pickle` if it exists:
   ```bash
   rm token.pickle
   ```
2. Run authorization again:
   ```bash
   python3 oauth_setup.py
   ```
3. This time click **"Continue"** to grant permissions

---

### "Invalid grant: Token has been expired or revoked"

**Problem:** Your token expired (happens after 7 days if not used, or 6 months of no use).

**Solution:**
1. Delete old token:
   ```bash
   rm token.pickle
   ```
2. Re-authorize:
   ```bash
   python3 oauth_setup.py
   ```

The scanner automatically refreshes tokens, but if you see this error during setup, just re-authorize.

---

### "Gmail API has not been used in project"

**Problem:** You didn't enable the Gmail API.

**Solution:**
1. Go to [Gmail API page](https://console.cloud.google.com/apis/library/gmail.googleapis.com)
2. Make sure your project is selected (check dropdown at top)
3. Click **"Enable"**
4. Wait 30 seconds
5. Try again

---

## Security Best Practices

### Revoking Access

If you ever want to revoke the scanner's access:

1. Go to [Google Account Permissions](https://myaccount.google.com/permissions)
2. Find "School Email Scanner"
3. Click **"Remove Access"**

Your credentials will stop working immediately.

### Token Refresh

- Access tokens expire after 1 hour
- Refresh tokens last 6 months (if unused) or indefinitely (if used regularly)
- The scanner automatically refreshes tokens - you don't need to do anything
- If you don't use the scanner for 6 months, you'll need to re-authorize

### Scope Minimization

The scanner only requests:
- `gmail.readonly` - NOT full Gmail access (can't send/delete emails)
- `calendar` - Full calendar access (needed to create events)

These are the minimum scopes needed for functionality.

---

## FAQ

**Q: Why "Desktop app" not "Web application"?**

A: Desktop apps run on your computer and don't need a public URL. Web apps require a redirect URL, which is more complex for self-hosting.

**Q: Do I need to verify my app with Google?**

A: No! Verification is only required if you're distributing to 100+ users. For personal use, you can stay in "Testing" mode forever.

**Q: Can I use the same credentials for multiple computers?**

A: Yes! Copy both `credentials.json` and `token.pickle` to each computer. But be aware: if you revoke access, ALL computers lose access.

**Q: What if I lose credentials.json?**

A: Just delete the old OAuth client in Google Console and create a new one. Follow steps 4-5 again.

**Q: What if I lose token.pickle?**

A: Just re-authorize: `python3 oauth_setup.py`. Your credentials.json can generate new tokens.

**Q: Why does Google show "unsafe"?**

A: Because the app isn't verified by Google. This is normal for personal apps. You're the developer AND the user, so you know it's safe.

**Q: Can I use a Google Workspace account?**

A: Yes! Just select "Internal" instead of "External" in step 3. You won't need to add test users - all accounts in your organization can use it.

---

## Next Steps

✅ OAuth setup complete!

Now continue with the main setup:
- [Main Setup Guide](README.md) - Deploy the scanner
- [Configuration Guide](CONFIGURATION.md) - Customize which emails to scan

---

## Need Help?

- 📖 [Full Documentation](../README.md)
- 🐛 [Report Issues](https://github.com/yourusername/school-email-scanner/issues)
- 💬 [Discussions](https://github.com/yourusername/school-email-scanner/discussions)
