# Shipping Stash from CI (no local Xcode needed)

This Mac is **Intel**, and the Xcode that targets the macOS 26 SDK is Apple-Silicon-only,
so it can't archive locally. Instead, [`.github/workflows/release.yml`](.github/workflows/release.yml)
archives Stash on a GitHub **Apple-Silicon** runner and uploads it to App Store Connect,
authenticating with an **App Store Connect API key** (a key file — never your Apple password).

You do the one-time account setup + add 4 secrets; after that, shipping is one button.

---

## One-time setup (≈15–20 min)

### 1. Put the repo on GitHub
```bash
cd ~/Stash
gh repo create stash --private --source=. --push      # needs `gh auth login` once
# …or create an empty repo on github.com, then:
# git remote add origin git@github.com:<you>/stash.git && git push -u origin HEAD
```

### 2. Register the App ID (Apple Developer)
developer.apple.com ▸ Certificates, IDs & Profiles ▸ **Identifiers ▸ +** ▸ App IDs ▸ App
- Bundle ID (explicit): **`com.hamiddesignstudio.stash`**
- Capabilities: **App Sandbox** (matches `Stash.entitlements`).

### 3. Create the app record (App Store Connect)
appstoreconnect.apple.com ▸ **Apps ▸ +** ▸ New App
- Platform **macOS**, name **Stash**, bundle ID `com.hamiddesignstudio.stash`, an SKU you pick.
- (Builds can't upload until this record exists.)

### 4. Generate an App Store Connect API key
App Store Connect ▸ **Users and Access ▸ Integrations ▸ App Store Connect API** ▸ **+**
- Access role: **App Manager** (Admin also works).
- **Download the `.p8`** (you only get one chance). Note the **Key ID** and the **Issuer ID**.

### 5. Find your Team ID
developer.apple.com ▸ **Membership** ▸ the 10-character **Team ID**.

### 6. Add the 4 GitHub secrets
Repo ▸ **Settings ▸ Secrets and variables ▸ Actions ▸ New repository secret**:

| Secret | Value |
|---|---|
| `ASC_KEY_ID` | the API Key ID (e.g. `2X9ABC3DEF`) |
| `ASC_ISSUER_ID` | the Issuer ID (a UUID) |
| `ASC_KEY_P8` | base64 of the key file → `base64 -i AuthKey_XXXX.p8 \| pbcopy` |
| `TEAM_ID` | your 10-char Team ID |

---

## Ship a build

GitHub ▸ **Actions ▸ "Release to App Store" ▸ Run workflow**.

It archives (build number = the run number, so it auto-increments), exports a signed
`.pkg`, and uploads it to App Store Connect. ~10–15 min. Then on the ASC website:
add screenshots + description for the version and **Submit for Review**.

To ship again later, just bump `MARKETING_VERSION` in `project.yml`, commit, and run the
workflow again.

---

## Notes & troubleshooting

- **Signing is automatic** via `-allowProvisioningUpdates` + the API key: xcodebuild
  creates the Apple Distribution cert and App Store profile on the runner. If the
  **export** step fails complaining about a *Mac Installer Distribution* certificate,
  create one once (developer.apple.com ▸ Certificates ▸ + ▸ Mac Installer Distribution)
  and re-run — automatic signing will then find it.
- **Runner cost:** macOS Actions minutes bill at 10× (free for public repos; private
  repos draw from your included minutes). One release ≈ 10–15 runner-minutes.
- **Couldn't be tested from here** (no GitHub repo / Apple account / Xcode on this Mac),
  so the first run may need one small tweak — the logs are explicit, send them to me.
- The local `./build-app.sh` flow still works for development on this Intel Mac.
