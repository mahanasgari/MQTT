/** Android release metadata shown on the marketing landing page. */
export const APP_RELEASE = {
  versionName: "1.0.9",
  versionCode: 10,
  apkFileName: "aale-smartplug-1.0.9.apk",
  /** Served from Next.js `public/downloads` after deploy (and mirrored on GitHub Releases). */
  get apkPath() {
    return `/downloads/${this.apkFileName}`;
  },
  githubReleaseUrl:
    "https://github.com/mahanasgari/MQTT/releases/download/v1.0.9/aale-smartplug-1.0.9.apk",
} as const;
