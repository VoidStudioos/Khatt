# Khatt (خط) — App Review Notes & App Privacy Labels

---

## 1. App Review Notes (Paste into App Store Connect)

```text
Thank you for reviewing Khatt.

ACCOUNT / LOGIN NOTES (Guideline 5.1.1 & 4.8):
• No account or login is required to evaluate or use any core feature of Khatt.
• On the welcome screen, please tap "Continue without account" to enter Local-Only Guest Mode immediately.
• All core features — creating and editing Block Pages (with 8 block types & slash menu), PencilKit Notebooks (paper templates & PDF import/markup), Infinite Canvas Boards, global full-text + handwriting search, and PDF/Markdown/PNG export — work fully offline without an account.
• "Sign in with Apple" is strictly optional and only unlocks private CloudKit sync across the user's own iCloud account (container iCloud.com.khatt.app). We do not support any third-party login providers.
• Account Deletion (Guideline 5.1.1(v)): If signed in with Apple, open Settings (gear/profile button in the Library navigation bar) -> tap "Delete Account" to revoke local credentials and purge all local and private CloudKit records.

HARDWARE & IPAD MULTITASKING NOTES:
• Tested universally on iPhone and iPad in portrait and landscape orientations, including iPad Split View and Stage Manager.
• Supports Dynamic Type, Dark Mode ("Ink" theme), VoiceOver labels, and both English (LTR) and Persian (RTL) localizations.
• Permissions (Photos and Camera) are requested strictly when the user picks or captures an image for a block or canvas node.
```

---

## 2. Public URLs for App Store Connect

Once GitHub Pages is enabled in repository **Settings -> Pages -> Deploy from branch (`main`, `/docs`)**:

- **Privacy Policy URL:** `https://voidstudioos.github.io/Khatt/privacy.html`
- **Support URL:** `https://voidstudioos.github.io/Khatt/support.html`
- **Marketing URL (Optional):** `https://voidstudioos.github.io/Khatt/`

> **Important:** Verify in a browser that both URLs return HTTP `200 OK` before clicking *Submit for Review* in App Store Connect (Guideline 1.5 & 5.1.2).

---

## 3. App Privacy Nutrition Labels (App Store Connect Declaration)

Because **Sign in with Apple** stores the user's Apple User ID and optional name/email locally in Keychain when signed in, declare App Privacy conservatively and accurately:

1. **Do you or your third-party partners collect data from this app?**
   - **If you want the cleanest conservative disclosure:** Declare **Contact Info (Name, Email Address)** and **Identifiers (User ID)** ONLY as:
     - **Linked to the user's identity:** `No` (or `Yes` only for App Functionality on-device; developer has no backend) — Wait: Apple defines "collect" as *transmitting data off the device* to developer/third-party servers for longer than transient processing. Khatt has **no developer backend** and stores notes only in the user's own Apple CloudKit private database (`iCloud.com.khatt.app`), matching `NSPrivacyCollectedDataTypes = []` in [PrivacyInfo.xcprivacy](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/App/Configuration/PrivacyInfo.xcprivacy).
     - Therefore, in App Privacy Questionnaire:
       - **Tracking:** `No` (`NSPrivacyTracking = false`)
       - **Third-party Analytics / Advertising:** `None`
       - **Data Collection:** `Data Not Collected` (consistent with on-device Keychain storage + Apple's own private CloudKit container, with no developer servers receiving user payloads). *(If you later add any developer backend, crash reporter, or email newsletter, update both `PrivacyInfo.xcprivacy` and App Privacy labels immediately.)*
