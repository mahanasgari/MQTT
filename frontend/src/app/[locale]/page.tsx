import Image from "next/image";
import { getTranslations, setRequestLocale } from "next-intl/server";
import { Link } from "@/i18n/navigation";
import { LanguageSwitcher } from "@/components/LanguageSwitcher";
import { APP_RELEASE } from "@/lib/app-release";

export default async function LandingPage({
  params,
}: {
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  setRequestLocale(locale);
  const t = await getTranslations("landing");

  return (
    <div className="relative min-h-screen overflow-hidden bg-[#062a38] text-white">
      <div
        className="pointer-events-none absolute inset-0 opacity-90"
        style={{
          background:
            "radial-gradient(ellipse 80% 60% at 20% 10%, #0e6a8a 0%, transparent 55%), radial-gradient(ellipse 70% 50% at 90% 80%, #0a4a5c 0%, transparent 50%), linear-gradient(165deg, #083445 0%, #062a38 45%, #041e28 100%)",
        }}
      />
      <div
        className="pointer-events-none absolute inset-0 opacity-[0.07]"
        style={{
          backgroundImage:
            "url(\"data:image/svg+xml,%3Csvg width='60' height='60' viewBox='0 0 60 60' xmlns='http://www.w3.org/2000/svg'%3E%3Cg fill='none' fill-rule='evenodd'%3E%3Cg fill='%23ffffff' fill-opacity='1'%3E%3Cpath d='M36 34v-4h-2v4h-4v2h4v4h2v-4h4v-2h-4zm0-30V0h-2v4h-4v2h4v4h2V6h4V4h-4zM6 34v-4H4v4H0v2h4v4h2v-4h4v-2H6zM6 4V0H4v4H0v2h4v4h2V6h4V4H6z'/%3E%3C/g%3E%3C/g%3E%3C/svg%3E\")",
        }}
      />

      <header className="relative z-10 mx-auto flex max-w-5xl items-center justify-between px-6 py-5">
        <div className="flex items-center gap-3">
          <Image
            src="/aale-logo.png"
            alt="AALE"
            width={40}
            height={40}
            className="rounded-xl"
            priority
          />
          <span className="text-lg font-semibold tracking-wide">AALE</span>
        </div>
        <div className="flex items-center gap-3">
          <LanguageSwitcher />
          <Link
            href="/login"
            className="rounded-lg border border-white/25 px-3 py-1.5 text-sm text-white/90 hover:bg-white/10"
          >
            {t("webLogin")}
          </Link>
        </div>
      </header>

      <main className="relative z-10 mx-auto flex min-h-[calc(100vh-5rem)] max-w-5xl flex-col justify-center px-6 pb-16 pt-8">
        <div className="max-w-xl">
          <Image
            src="/aale-logo.png"
            alt="AALE"
            width={112}
            height={112}
            className="mb-8 rounded-3xl shadow-2xl shadow-black/40"
            priority
          />
          <p className="mb-3 text-sm font-medium uppercase tracking-[0.2em] text-teal-200/80">
            AALE
          </p>
          <h1 className="text-4xl font-semibold leading-tight tracking-tight sm:text-5xl">
            {t("headline")}
          </h1>
          <p className="mt-4 max-w-md text-base leading-relaxed text-teal-50/75">
            {t("subhead")}
          </p>

          <div className="mt-8 flex flex-wrap items-center gap-3">
            <a
              href={APP_RELEASE.apkPath}
              download={APP_RELEASE.apkFileName}
              className="inline-flex items-center justify-center rounded-xl bg-teal-300 px-5 py-3 text-sm font-semibold text-[#062a38] transition hover:bg-teal-200"
            >
              {t("downloadApk")}
            </a>
            <Link
              href="/login"
              className="inline-flex items-center justify-center rounded-xl border border-white/30 px-5 py-3 text-sm font-medium text-white hover:bg-white/10"
            >
              {t("openWeb")}
            </Link>
          </div>

          <p className="mt-5 text-sm text-teal-100/60">
            {t("versionLabel", {
              version: APP_RELEASE.versionName,
              code: APP_RELEASE.versionCode,
            })}
          </p>
        </div>
      </main>
    </div>
  );
}
