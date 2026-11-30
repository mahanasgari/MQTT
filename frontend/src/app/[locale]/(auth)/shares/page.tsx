"use client";

import { useEffect, useState, useRef, useCallback } from "react";
import { useSearchParams } from "next/navigation";
import { Link } from "@/i18n/navigation";
import { useTranslations } from "next-intl";
import { api, ApiError } from "@/lib/api";
import { Card } from "@/components/ui/Card";
import { Spinner } from "@/components/ui/Spinner";
import { ErrorMessage } from "@/components/ui/ErrorMessage";
import { Button } from "@/components/ui/Button";
import { Input } from "@/components/ui/Input";
import { isValidE164, formatPhoneError } from "@/lib/validation";
import type { ShareResponse, HouseholdResponse } from "@/types";

const CONFIRM_TIMEOUT = 5000;

export default function MySharesPage() {
  const t = useTranslations("shares");
  const tc = useTranslations("common");
  const searchParams = useSearchParams();
  const preselectedHouseholdId = searchParams.get("household_id") ?? "";

  const [shares, setShares] = useState<ShareResponse[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [revokingId, setRevokingId] = useState<string | null>(null);
  const [confirmId, setConfirmId] = useState<string | null>(null);
  const confirmTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  // Household share form
  const [households, setHouseholds] = useState<HouseholdResponse[]>([]);
  const [showHouseholdForm, setShowHouseholdForm] = useState(!!preselectedHouseholdId);
  const [hhPhone, setHhPhone] = useState("");
  const [hhPhoneError, setHhPhoneError] = useState<string | null>(null);
  const [hhPermission, setHhPermission] = useState("control");
  const [hhHouseholdId, setHhHouseholdId] = useState(preselectedHouseholdId);
  const [hhSubmitting, setHhSubmitting] = useState(false);

  const scopeLabel = useCallback(
    (scope: string, scopeId: string): { text: string; href?: string } => {
      const short = scopeId.length > 8 ? `${scopeId.slice(0, 8)}…` : scopeId;
      const label = scope === "device" ? t("scopeDevice") : t("scopeHousehold");
      if (scope === "device") {
        return { text: `${label} · ${short}`, href: `/devices/${scopeId}` };
      }
      return { text: `${label} · ${short}` };
    },
    [t],
  );

  const statusLabel = (status: string) => {
    if (status === "accepted") return t("statusAccepted");
    if (status === "pending") return t("statusPending");
    if (status === "declined") return t("statusDeclined");
    return status;
  };

  const fetchShares = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const res = await api.listMyShares();
      setShares(res.shares);
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("loadFailed"));
    } finally {
      setLoading(false);
    }
  }, [t]);

  useEffect(() => {
    fetchShares();
    api.listHouseholds().then((r) => setHouseholds(r.households)).catch(() => {});
  }, [fetchShares]);

  const permLabel = (p: string) => {
    if (p === "view") return t("permView");
    if (p === "control") return t("permControl");
    if (p === "admin") return t("permAdmin");
    return p;
  };

  const handleHhPhoneChange = (v: string) => {
    setHhPhone(v);
    setHhPhoneError(v.trim() ? formatPhoneError(v) : t("phoneRequired"));
  };

  const handleCreateHouseholdShare = async () => {
    const err = formatPhoneError(hhPhone);
    if (err) { setHhPhoneError(err); return; }
    if (!hhHouseholdId) { setError(t("householdRequired")); return; }
    setHhSubmitting(true);
    setError("");
    try {
      await api.createShare({
        target_phone: hhPhone.trim(),
        scope: "household",
        scope_id: hhHouseholdId,
        permission: hhPermission,
      });
      setHhPhone("");
      setHhPhoneError(null);
      setShowHouseholdForm(false);
      fetchShares();
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("createFailed"));
    } finally {
      setHhSubmitting(false);
    }
  };

  const clearConfirm = useCallback(() => {
    setConfirmId(null);
    if (confirmTimer.current) {
      clearTimeout(confirmTimer.current);
      confirmTimer.current = null;
    }
  }, []);

  const requestConfirm = (shareId: string) => {
    clearConfirm();
    setConfirmId(shareId);
    confirmTimer.current = setTimeout(clearConfirm, CONFIRM_TIMEOUT);
  };

  const handleRevoke = async (shareId: string) => {
    setRevokingId(shareId);
    clearConfirm();
    try {
      await api.revokeShare(shareId);
      fetchShares();
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("revokeFailed"));
    } finally {
      setRevokingId(null);
    }
  };

  return (
    <div className="flex flex-col gap-6">
      <div className="flex items-center justify-between">
        <h1 className="text-xl font-semibold text-gray-900">{t("title")}</h1>
        <div className="flex items-center gap-2">
          <Button variant="secondary" onClick={() => setShowHouseholdForm((v) => !v)}>
            {showHouseholdForm ? tc("cancel") : t("shareHousehold")}
          </Button>
          <Link href="/shares/incoming">
            <Button variant="secondary">{t("incoming")}</Button>
          </Link>
        </div>
      </div>

      {showHouseholdForm && (
        <Card className="flex flex-col gap-4">
          <p className="text-sm font-medium text-gray-900">{t("shareHouseholdTitle")}</p>
          <div className="flex flex-col gap-1.5">
            <label className="text-sm font-medium text-gray-700">{t("householdLabel")}</label>
            <select
              value={hhHouseholdId}
              onChange={(e) => setHhHouseholdId(e.target.value)}
              className="rounded-lg border border-gray-300 px-3 py-2 text-sm outline-none focus:ring-2 focus:ring-blue-500/40"
            >
              <option value="">{t("selectHousehold")}</option>
              {households.map((h) => (
                <option key={h.id} value={h.id}>{h.name}</option>
              ))}
            </select>
          </div>
          <Input
            label={t("phone")}
            type="tel"
            placeholder="+1234567890"
            value={hhPhone}
            error={hhPhoneError ?? undefined}
            onChange={(e) => handleHhPhoneChange(e.target.value)}
          />
          <div className="flex flex-col gap-1.5">
            <label className="text-sm font-medium text-gray-700">{t("permission")}</label>
            <div className="flex gap-4">
              {(["view", "control", "admin"] as const).map((p) => (
                <label key={p} className="flex items-center gap-1.5 text-sm">
                  <input
                    type="radio"
                    name="hhPermission"
                    value={p}
                    checked={hhPermission === p}
                    onChange={() => setHhPermission(p)}
                    className="accent-blue-600"
                  />
                  {permLabel(p)}
                </label>
              ))}
            </div>
          </div>
          <Button
            onClick={handleCreateHouseholdShare}
            loading={hhSubmitting}
            disabled={!isValidE164(hhPhone) || !hhHouseholdId}
          >
            {t("sendInvitation")}
          </Button>
        </Card>
      )}

      {error && <ErrorMessage message={error} onRetry={fetchShares} />}

      {loading ? (
        <div className="flex justify-center py-12">
          <Spinner className="h-8 w-8" />
        </div>
      ) : shares.length === 0 ? (
        <Card className="text-center py-12">
          <p className="text-gray-500 text-sm">{t("emptyOutgoing")}</p>
          <p className="text-xs text-gray-400 mt-1">{t("emptyOutgoingHint")}</p>
          <Link href="/devices">
            <Button variant="secondary" className="mt-4">
              {t("browseDevices")}
            </Button>
          </Link>
        </Card>
      ) : (
        <div className="overflow-x-auto rounded-xl border bg-white shadow-sm">
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b bg-gray-50 text-left">
                <th className="px-4 py-3 font-medium text-gray-500">{t("grantee")}</th>
                <th className="px-4 py-3 font-medium text-gray-500">{t("scope")}</th>
                <th className="px-4 py-3 font-medium text-gray-500">{t("permission")}</th>
                <th className="px-4 py-3 font-medium text-gray-500">{t("status")}</th>
                <th className="px-4 py-3 font-medium text-gray-500">{t("created")}</th>
                <th className="px-4 py-3 font-medium text-gray-500">{t("actions")}</th>
              </tr>
            </thead>
            <tbody>
              {shares.map((s) => {
                const scope = scopeLabel(s.scope, s.scope_id);
                return (
                  <tr key={s.id} className="border-b last:border-0 hover:bg-gray-50">
                    <td className="px-4 py-3 font-mono text-sm max-w-[160px] truncate" title={s.grantee_phone}>
                      {s.grantee_phone}
                    </td>
                    <td className="px-4 py-3 text-sm">
                      {scope.href ? (
                        <Link href={scope.href} className="text-blue-600 hover:underline">
                          {scope.text}
                        </Link>
                      ) : (
                        <span className="text-gray-600">{scope.text}</span>
                      )}
                    </td>
                    <td className="px-4 py-3">{permLabel(s.permission)}</td>
                    <td className="px-4 py-3">
                      <span
                        className={`inline-block rounded-full px-2 py-0.5 text-xs font-medium ${
                          s.status === "accepted"
                            ? "bg-green-50 text-green-700"
                            : s.status === "pending"
                              ? "bg-yellow-50 text-yellow-700"
                              : "bg-gray-50 text-gray-500"
                        }`}
                      >
                        {statusLabel(s.status)}
                      </span>
                    </td>
                    <td className="px-4 py-3 text-gray-500 whitespace-nowrap text-xs">
                      {new Date(s.created_at).toLocaleDateString()}
                    </td>
                    <td className="px-4 py-3">
                      {confirmId === s.id ? (
                        <div className="flex items-center gap-1.5">
                          <span className="text-xs text-red-600 font-medium">
                            {t("revokeConfirm")}
                          </span>
                          <Button
                            variant="danger"
                            size="sm"
                            loading={revokingId === s.id}
                            onClick={() => handleRevoke(s.id)}
                          >
                            {tc("yes")}
                          </Button>
                          <Button variant="ghost" size="sm" onClick={clearConfirm}>
                            {tc("no")}
                          </Button>
                        </div>
                      ) : (
                        <Button
                          variant="danger"
                          size="sm"
                          loading={revokingId === s.id}
                          onClick={() => requestConfirm(s.id)}
                        >
                          {t("revoke")}
                        </Button>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
