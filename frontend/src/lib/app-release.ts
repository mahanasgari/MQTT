/** Android release metadata shown on the marketing landing page. */
export const APP_RELEASE = {
  versionName: "1.0.15",
  versionCode: 16,
  apkFileName: "aale-smartplug-1.0.15.apk",
  /** Served from Next.js `public/downloads` after deploy (and mirrored on GitHub Releases). */
  get apkPath() {
    return `/downloads/${this.apkFileName}`;
  },
  githubReleaseUrl:
    "https://github.com/mahanasgari/MQTT/releases/download/v1.0.15/aale-smartplug-1.0.15.apk",
} as const;
