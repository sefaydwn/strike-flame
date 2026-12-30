# Android test APK signing

Android only accepts an in-place APK update when the package ID and signing certificate match, and the incoming version code is not lower than the installed one.

The manual Android workflow uses one persistent debug keystore. Never commit the keystore or its password to this repository.

## One-time GitHub Actions setup

Open **Settings → Secrets and variables → Actions → New repository secret** and add these four repository secrets:

| Secret | Value |
|---|---|
| `STRIKE_FLAME_ANDROID_KEYSTORE_B64` | The complete single-line Base64 content of the generated `strike-flame-debug.keystore.b64` file |
| `STRIKE_FLAME_ANDROID_KEYSTORE_PASSWORD` | The keystore password |
| `STRIKE_FLAME_ANDROID_KEY_ALIAS` | `strikeflame-debug` |
| `STRIKE_FLAME_ANDROID_KEY_PASSWORD` | The key password (same as the keystore password for this test key) |

The APK workflow stops with an explicit error if any secret is missing. It does not silently generate a new key.

## Installing the first stable-signed build

Earlier test APKs were signed with a temporary key created during each workflow run. Their certificates differ, so Android cannot update them in place.

1. Save any local game progress if needed. Uninstall the currently installed STRIKE FLAME test app once.
2. Run the **Android debug APK** workflow from the Actions tab.
3. Install the APK from the generated release.
4. Future builds keep the same package ID and signing certificate and receive an automatically increasing version code, so they can be installed over the previous build.

The signing key is for private test builds only. Keep a secure backup of the keystore and its password; losing either means future APKs cannot update installations signed with this key.
