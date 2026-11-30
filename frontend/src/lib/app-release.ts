/** Android release metadata shown on the marketing landing page. */
export const APP_RELEASE = {
  versionName: "1.0.7",
  versionCode: 8,
  apkFileName: "aale-smartplug-1.0.7.apk",
  /** Served from Next.js `public/downloads` after deploy (and mirrored on GitHub Releases). */
  get apkPath() {
    return `/downloads/${this.apkFileName}`;
  },
  githubReleaseUrl:
    "https://github.com/mahanasgari/MQTT/releases/download/v1.0.7/aale-smartplug-1.0.7.apk",
} as const;
