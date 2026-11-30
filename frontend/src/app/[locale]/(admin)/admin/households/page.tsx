"use client";

import { Fragment, useEffect, useState } from "react";
import { useTranslations } from "next-intl";
import { api } from "@/lib/api";
import { Card } from "@/components/ui/Card";
import { Spinner } from "@/components/ui/Spinner";
import type { AdminHouseholdResponse } from "@/types";

export default function AdminHouseholdsPage() {
  const t = useTranslations("admin");
  const [households, setHouseholds] = useState<AdminHouseholdResponse[]>([]);
  const [loading, setLoading] = useState(true);
  const [expanded, setExpanded] = useState<string | null>(null);

  useEffect(() => {
    api
      .adminListHouseholds({ limit: 100 })
      .then((r) => setHouseholds(r.households))
      .finally(() => setLoading(false));
  }, []);

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <Spinner className="h-8 w-8" />
      </div>
    );
  }

  return (
    <div className="flex flex-col gap-4">
      <h1 className="text-xl font-semibold">{t("households")}</h1>
      <Card padding={false}>
        <table className="w-full text-sm">
          <thead className="border-b bg-gray-50">
            <tr>
              <th className="text-start p-3">Name</th>
              <th className="text-start p-3">{t("members")}</th>
              <th className="text-start p-3">{t("deviceCount")}</th>
              <th className="text-start p-3">Timezone</th>
            </tr>
          </thead>
          <tbody>
            {households.map((h) => (
              <Fragment key={h.id}>
                <tr
                  className="border-b last:border-0 cursor-pointer hover:bg-gray-50"
                  onClick={() =>
                    setExpanded((prev) => (prev === h.id ? null : h.id))
                  }
                >
                  <td className="p-3 font-medium">{h.name}</td>
                  <td className="p-3">{h.member_count}</td>
                  <td className="p-3">{h.device_count}</td>
                  <td className="p-3 text-gray-500">{h.timezone}</td>
                </tr>
                {expanded === h.id && (
                  <tr className="border-b bg-gray-50/80">
                    <td colSpan={4} className="p-3 text-xs space-y-2">
                      <div>
                        <span className="font-medium">{t("members")}: </span>
                        {(h.members ?? [])
                          .map((m) => `${m.phone} (${m.role})`)
                          .join(", ") || "—"}
                      </div>
                      <div>
                        <span className="font-medium">{t("deviceSerials")}: </span>
                        {(h.device_serials ?? []).join(", ") || "—"}
                      </div>
                    </td>
                  </tr>
                )}
              </Fragment>
            ))}
          </tbody>
        </table>
      </Card>
    </div>
  );
}
