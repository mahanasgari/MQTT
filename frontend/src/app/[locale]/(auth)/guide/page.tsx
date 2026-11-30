"use client";

import { Link } from "@/i18n/navigation";
import { useTranslations } from "next-intl";
import { Card } from "@/components/ui/Card";
import { Button } from "@/components/ui/Button";

const SECTION_IDS = [
  "login",
  "household",
  "addDevice",
  "control",
  "share",
  "troubleshoot",
] as const;

export default function GuidePage() {
  const t = useTranslations("guide");

  return (
    <div className="max-w-2xl mx-auto flex flex-col gap-6">
      <div>
        <Link href="/dashboard" className="text-sm text-blue-600 hover:underline">
          {t("backDashboard")}
        </Link>
        <h1 className="text-xl font-semibold text-gray-900 mt-2">{t("title")}</h1>
        <p className="text-sm text-gray-500 mt-1">{t("subtitle")}</p>
      </div>

      <div className="flex gap-2">
        <Link href="/devices/add">
          <Button size="sm">{t("addDevice")}</Button>
        </Link>
        <Link href="/shares">
          <Button variant="secondary" size="sm">{t("manageShares")}</Button>
        </Link>
      </div>

      <Card>
        <h2 className="text-base font-semibold text-gray-900">{t("pathsTitle")}</h2>
        <p className="text-sm text-gray-600 mt-2 leading-relaxed">{t("pathsIntro")}</p>
        <div className="mt-4 overflow-x-auto">
          <table className="w-full text-sm text-left border-collapse">
            <thead>
              <tr className="border-b text-gray-500">
                <th className="py-2 pr-3 font-medium">{t("pathsColPath")}</th>
                <th className="py-2 pr-3 font-medium">{t("pathsColWhen")}</th>
                <th className="py-2 pr-2 font-medium">{t("pathsColWeb")}</th>
                <th className="py-2 font-medium">{t("pathsColMobile")}</th>
              </tr>
            </thead>
            <tbody className="text-gray-700">
              <tr className="border-b">
                <td className="py-2 pr-3 font-medium text-gray-900">{t("pathSoftapName")}</td>
                <td className="py-2 pr-3">{t("pathSoftapWhen")}</td>
                <td className="py-2 pr-2">{t("pathNo")}</td>
                <td className="py-2">{t("pathYes")}</td>
              </tr>
              <tr className="border-b">
                <td className="py-2 pr-3 font-medium text-gray-900">{t("pathLanName")}</td>
                <td className="py-2 pr-3">{t("pathLanWhen")}</td>
                <td className="py-2 pr-2">{t("pathNo")}</td>
                <td className="py-2">{t("pathYes")}</td>
              </tr>
              <tr>
                <td className="py-2 pr-3 font-medium text-gray-900">{t("pathCloudName")}</td>
                <td className="py-2 pr-3">{t("pathCloudWhen")}</td>
                <td className="py-2 pr-2">{t("pathYes")}</td>
                <td className="py-2">{t("pathYes")}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </Card>

      <div className="flex flex-col gap-4">
        {SECTION_IDS.map((id) => {
          const steps = t.raw(`sections.${id}.steps`) as string[];
          return (
            <div key={id} id={id}>
              <Card>
                <h2 className="text-base font-semibold text-gray-900">
                  {t(`sections.${id}.title`)}
                </h2>
                <ol className="mt-3 list-decimal list-inside flex flex-col gap-2">
                  {steps.map((step) => (
                    <li key={step} className="text-sm text-gray-600 leading-relaxed">
                      {step}
                    </li>
                  ))}
                </ol>
              </Card>
            </div>
          );
        })}
      </div>
    </div>
  );
}
