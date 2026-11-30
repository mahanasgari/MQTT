"use client";

import { useEffect, useState, useCallback } from "react";
import { Link } from "@/i18n/navigation";
import { useTranslations } from "next-intl";
import { api, ApiError } from "@/lib/api";
import { Card } from "@/components/ui/Card";
import { Spinner } from "@/components/ui/Spinner";
import { ErrorMessage } from "@/components/ui/ErrorMessage";
import { Button } from "@/components/ui/Button";
import type { ShareResponse } from "@/types";

export default function IncomingSharesPage() {
  const t = useTranslations("shares");
  const tc = useTranslations("common");

  const [shares, setShares] = useState<ShareResponse[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [actionKey, setActionKey] = useState<string | null>(null);

  const fetchShares = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const res = await api.listIncomingShares();
      setShares(res.shares);
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("loadFailed"));
    } finally {
      setLoading(false);
    }
  }, [t]);

  useEffect(() => {
    fetchShares();
  }, [fetchShares]);

  const handleAction = async (shareId: string, newStatus: "accepted" | "declined") => {
    setActionKey(`${shareId}:${newStatus}`);
    setError("");
    try {
      await api.updateShare(shareId, { status: newStatus });
      fetchShares();
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("actionFailed"));
    } finally {
      setActionKey(null);
    }
  };

  const scopeLabel = (scope: string) =>
    scope === "device" ? t("scopeDevice") : t("scopeHousehold");

  const permLabel = (p: string) => {
    if (p === "view") return t("permView");
    if (p === "control") return t("permControl");
    if (p === "admin") return t("permAdmin");
    return p;
  };

  const statusBadge = (status: string) => {
    if (status === "accepted")
      return (
        <span className="inline-block rounded-full px-2 py-0.5 text-xs font-medium bg-green-50 text-green-700">
          {t("statusAccepted")}
        </span>
      );
    if (status === "declined")
      return (
        <span className="inline-block rounded-full px-2 py-0.5 text-xs font-medium bg-gray-50 text-gray-500">
          {t("statusDeclined")}
        </span>
      );
    return (
      <span className="inline-block rounded-full px-2 py-0.5 text-xs font-medium bg-yellow-50 text-yellow-700">
        {t("statusPending")}
      </span>
    );
  };

  return (
    <div className="flex flex-col gap-6">
      <div className="flex items-center justify-between">
        <h1 className="text-xl font-semibold text-gray-900">{t("incoming")}</h1>
        <Link href="/shares">
          <Button variant="secondary">{t("myShares")}</Button>
        </Link>
      </div>

      {error && <ErrorMessage message={error} onRetry={fetchShares} />}

      {loading ? (
        <div className="flex justify-center py-12">
          <Spinner className="h-8 w-8" />
        </div>
      ) : shares.length === 0 ? (
        <Card className="text-center py-12">
          <p className="text-gray-500 text-sm">{t("emptyIncoming")}</p>
          <p className="text-xs text-gray-400 mt-1">{t("emptyIncomingHint")}</p>
          <Link href="/dashboard">
            <Button variant="secondary" className="mt-4">
              {t("goDashboard")}
            </Button>
          </Link>
        </Card>
      ) : (
        <div className="flex flex-col gap-3">
          {shares.map((s) => (
            <Card key={s.id} className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
              <div className="flex flex-col gap-1">
                <div className="flex items-center gap-2 flex-wrap">
                  <span className="text-sm font-medium text-gray-900">
                    {scopeLabel(s.scope)}
                  </span>
                  <span className="text-xs text-gray-500 font-mono">
                    {s.scope_id.slice(0, 8)}…
                  </span>
                  <span className="inline-block rounded-full px-2 py-0.5 text-xs font-medium bg-blue-50 text-blue-700">
                    {permLabel(s.permission)}
                  </span>
                  {statusBadge(s.status)}
                </div>
                <p className="text-xs text-gray-400">
                  {new Date(s.created_at).toLocaleDateString()}
                </p>
              </div>

              {s.status === "pending" && (
                <div className="flex items-center gap-2 shrink-0">
                  <Button
                    size="sm"
                    loading={actionKey === `${s.id}:accepted`}
                    disabled={actionKey !== null}
                    onClick={() => handleAction(s.id, "accepted")}
                  >
                    {t("accept")}
                  </Button>
                  <Button
                    size="sm"
                    variant="secondary"
                    loading={actionKey === `${s.id}:declined`}
                    disabled={actionKey !== null}
                    onClick={() => handleAction(s.id, "declined")}
                  >
                    {t("decline")}
                  </Button>
                </div>
              )}
              {s.status === "accepted" && (
                <div className="shrink-0">
                  {s.scope === "device" ? (
                    <Link href={`/devices/${s.scope_id}`}>
                      <Button size="sm" variant="ghost">{tc("done")}</Button>
                    </Link>
                  ) : (
                    <Link href="/households">
                      <Button size="sm" variant="ghost">{tc("done")}</Button>
                    </Link>
                  )}
                </div>
              )}
            </Card>
          ))}
        </div>
      )}
    </div>
  );
}
