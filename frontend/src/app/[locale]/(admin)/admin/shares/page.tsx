"use client";

import { useEffect, useState } from "react";
import { useTranslations } from "next-intl";
import { api } from "@/lib/api";
import { Card } from "@/components/ui/Card";
import { Button } from "@/components/ui/Button";
import { Spinner } from "@/components/ui/Spinner";
import type { AdminShareResponse } from "@/types";

export default function AdminSharesPage() {
  const t = useTranslations("admin");
  const [shares, setShares] = useState<AdminShareResponse[]>([]);
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState<string | null>(null);

  const load = () => {
    setLoading(true);
    api
      .adminListShares({ limit: 100 })
      .then((r) => setShares(r.shares))
      .finally(() => setLoading(false));
  };

  useEffect(() => {
    load();
  }, []);

  const handleRevoke = async (id: string) => {
    setBusyId(id);
    try {
      await api.adminRevokeShare(id);
      load();
    } finally {
      setBusyId(null);
    }
  };

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <Spinner className="h-8 w-8" />
      </div>
    );
  }

  return (
    <div className="flex flex-col gap-4">
      <h1 className="text-xl font-semibold">{t("shares")}</h1>
      <Card padding={false}>
        <table className="w-full text-sm">
          <thead className="border-b bg-gray-50">
            <tr>
              <th className="text-start p-3">{t("grantee")}</th>
              <th className="text-start p-3">{t("scope")}</th>
              <th className="text-start p-3">{t("permission")}</th>
              <th className="text-start p-3">{t("status")}</th>
              <th className="text-start p-3">{t("actions")}</th>
            </tr>
          </thead>
          <tbody>
            {shares.map((s) => (
              <tr key={s.id} className="border-b last:border-0">
                <td className="p-3 font-mono">{s.grantee_phone}</td>
                <td className="p-3">
                  {s.scope}{" "}
                  <span className="text-xs text-gray-400 font-mono">
                    {s.scope_id.slice(0, 8)}…
                  </span>
                </td>
                <td className="p-3">{s.permission}</td>
                <td className="p-3">{s.status}</td>
                <td className="p-3">
                  {s.status !== "revoked" && (
                    <Button
                      size="sm"
                      variant="danger"
                      loading={busyId === s.id}
                      onClick={() => handleRevoke(s.id)}
                    >
                      {t("revoke")}
                    </Button>
                  )}
                </td>
              </tr>
            ))}
            {shares.length === 0 && (
              <tr>
                <td colSpan={5} className="p-6 text-center text-gray-400">
                  —
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </Card>
    </div>
  );
}
