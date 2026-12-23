# Build StudyPro APK using only an Android phone

This source archive includes a GitHub Actions workflow that builds the APK in the cloud. You do not need to install Flutter on your phone.

1. In your phone browser, sign in to GitHub and create a **new public or private repository** named `StudyPro`.
2. Upload the contents of this ZIP to the repository. Keep the `StudyPro/` folder and the `.github/workflows/build-android.yml` file at the repository root. If GitHub's mobile upload page hides dot-folders, use the browser's **Desktop site** option so `.github` can be uploaded.
3. Open the repository's **Actions** tab. Select **Build StudyPro Android APK** and tap **Run workflow** (or wait for the first push workflow to start).
4. Wait until the workflow finishes successfully. Open the completed run and find **Artifacts** at the bottom.
5. Download `StudyPro-Android-APK`, extract it, and install `app-release.apk` on your Android phone. Android may ask you to allow installation from that browser/files app; only proceed with the APK you built from your own repository.

The APK has not been built or tested yet. GitHub Actions performs the actual build. The workflow uses the current stable Flutter channel and Java 17. Android version compatibility still needs testing on the target devices.
