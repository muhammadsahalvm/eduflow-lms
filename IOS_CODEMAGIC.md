# iOS TestFlight build with Codemagic

This repo now includes `codemagic.yaml` at the repository root. It builds the
Flutter app in `mobile/`, points it at the live Vercel API, signs it for App
Store distribution, uploads the IPA to App Store Connect, and leaves it ready
for TestFlight internal testing.

## Before you start

You need:

- An active **Apple Developer Program** membership.
- A Codemagic account connected to GitHub.
- Access to this GitHub repo:

  `https://github.com/sanjayksanthosh/eduflow-lms.git`

- An App Store Connect app record with this exact bundle ID:

  `com.sanjayksanthosh.eduflow`

If you want a different bundle ID, change it in both places before creating the
App Store Connect app record:

- `codemagic.yaml` → `BUNDLE_ID`
- `mobile/ios/Runner.xcodeproj/project.pbxproj` → `PRODUCT_BUNDLE_IDENTIFIER`

Bundle IDs are effectively permanent after the first TestFlight release, so
choose carefully.

## 1. Create the App Store Connect app record

1. Open <https://appstoreconnect.apple.com/apps>.
2. Click **My Apps** → **+** → **New App**.
3. Platform: **iOS**.
4. Name: **EduFlow LMS**.
5. Primary language: your preferred language.
6. Bundle ID: `com.sanjayksanthosh.eduflow`.
7. Create the app.

## 2. Create an App Store Connect API key

1. Open <https://appstoreconnect.apple.com/access/integrations/api>.
2. Click **+** to generate a key.
3. Name: `Codemagic`.
4. Access: **App Manager**.
5. Click **Generate**.
6. Download the `.p8` key. Apple only lets you download it once.
7. Copy the **Key ID** and **Issuer ID** shown on the page.

## 3. Prepare the distribution certificate private key

A signing private key has already been generated locally at:

`ios_distribution_private_key.pem`

It is gitignored. Codemagic uses it to create/fetch the iOS Distribution
certificate automatically.

Open the file in a text editor and copy the entire contents, including:

```text
-----BEGIN RSA PRIVATE KEY-----
...
-----END RSA PRIVATE KEY-----
```

Treat this like a password. Do not commit it or share it.

## 4. Add Codemagic secret variables

In Codemagic, open the app → **Environment variables** → create a group named:

`eduflow_appstore`

Add these four secret variables to that group:

| Variable | Value |
| --- | --- |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Full contents of the downloaded `.p8` file |
| `APP_STORE_CONNECT_KEY_IDENTIFIER` | Key ID from App Store Connect |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID from App Store Connect |
| `CERTIFICATE_PRIVATE_KEY` | Full contents of `ios_distribution_private_key.pem` |

Make sure every variable is marked **Secret**.

## 5. Push the config to GitHub

Codemagic reads `codemagic.yaml` from the repository, so these files need to be
committed and pushed by you:

- `codemagic.yaml`
- `IOS_CODEMAGIC.md`
- `mobile/ios/Runner.xcodeproj/project.pbxproj`

These files are committed and pushed to `main` as part of the repository
handoff. The signing secrets are not in Git; see [`HANDOFF.md`](HANDOFF.md).

## 6. Add and configure the Codemagic app

1. Open <https://codemagic.io/apps>.
2. Click **Add application**.
3. Connect `https://github.com/sanjayksanthosh/eduflow-lms.git`.
4. Finish adding the app.
5. In app settings, click **Check for configuration** to scan `codemagic.yaml`.
6. Confirm the workflow `EduFlow iOS - TestFlight` appears.

## 7. Start the build

1. Click **Start new build**.
2. Select branch `main`.
3. Select workflow `EduFlow iOS - TestFlight`.
4. Start the build.

The app is built with:

```text
EDUFLOW_API_URL=https://eduflow-lms-gamma-two.vercel.app/api
```

Update `API_URL` in `codemagic.yaml` if the production Vercel alias ever
changes.

## 8. Install on your iPhone

After a successful build:

1. Open App Store Connect → your app → **TestFlight**.
2. Find the uploaded build.
3. Add your own Apple ID under **Internal Testing**.
4. On your iPhone, open **TestFlight**.
5. Accept the invite and install **EduFlow LMS**.

`submit_to_testflight` is set to `false`, so there is no Apple beta review wait
for internal testing. If you later want to distribute to external testers, set
it to `true` and add your beta group names under `beta_groups`.
