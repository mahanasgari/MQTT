"use client";

import { useEffect, useState, useRef, useCallback } from "react";
import { Link } from "@/i18n/navigation";
import { useTranslations } from "next-intl";
import { api, ApiError } from "@/lib/api";
import { Card } from "@/components/ui/Card";
import { Spinner } from "@/components/ui/Spinner";
import { ErrorMessage } from "@/components/ui/ErrorMessage";
import { Button } from "@/components/ui/Button";
import { Input } from "@/components/ui/Input";
import type { HouseholdResponse } from "@/types";

const CONFIRM_TIMEOUT = 5000;

export default function HouseholdsPage() {
  const t = useTranslations("households");
  const tc = useTranslations("common");

  const [households, setHouseholds] = useState<HouseholdResponse[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  // create
  const [showCreate, setShowCreate] = useState(false);
  const [newName, setNewName] = useState("");
  const [creating, setCreating] = useState(false);

  // rename
  const [renamingId, setRenamingId] = useState<string | null>(null);
  const [renameValue, setRenameValue] = useState("");
  const [renaming, setRenaming] = useState(false);

  // delete
  const [deletingId, setDeletingId] = useState<string | null>(null);
  const [confirmId, setConfirmId] = useState<string | null>(null);
  const confirmTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const fetchHouseholds = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const res = await api.listHouseholds();
      setHouseholds(res.households);
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("loadFailed"));
    } finally {
      setLoading(false);
    }
  }, [t]);

  useEffect(() => {
    fetchHouseholds();
  }, [fetchHouseholds]);

  const handleCreate = async () => {
    if (!newName.trim()) return;
    setCreating(true);
    setError("");
    try {
      await api.createHousehold({ name: newName.trim() });
      setNewName("");
      setShowCreate(false);
      fetchHouseholds();
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("createFailed"));
    } finally {
      setCreating(false);
    }
  };

  const startRename = (h: HouseholdResponse) => {
    setRenamingId(h.id);
    setRenameValue(h.name);
  };

  const handleRename = async () => {
    if (!renamingId || !renameValue.trim()) return;
    setRenaming(true);
    setError("");
    try {
      await api.updateHousehold(renamingId, { name: renameValue.trim() });
      setRenamingId(null);
      fetchHouseholds();
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("renameFailed"));
    } finally {
      setRenaming(false);
    }
  };

  const clearConfirm = useCallback(() => {
    setConfirmId(null);
    if (confirmTimer.current) {
      clearTimeout(confirmTimer.current);
      confirmTimer.current = null;
    }
  }, []);

  const requestConfirm = (id: string) => {
    clearConfirm();
    setConfirmId(id);
    confirmTimer.current = setTimeout(clearConfirm, CONFIRM_TIMEOUT);
  };

  const handleDelete = async (id: string) => {
    setDeletingId(id);
    clearConfirm();
    try {
      await api.deleteHousehold(id);
      fetchHouseholds();
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("deleteFailed"));
    } finally {
      setDeletingId(null);
    }
  };

  return (
    <div className="flex flex-col gap-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-xl font-semibold text-gray-900">{t("title")}</h1>
          <p className="text-sm text-gray-500 mt-1">{t("subtitle")}</p>
          <p className="text-xs text-gray-400 mt-1">{t("sharePageHint")}</p>
        </div>
        <Button onClick={() => setShowCreate((v) => !v)}>
          {showCreate ? tc("cancel") : t("create")}
        </Button>
      </div>

      {error && <ErrorMessage message={error} onRetry={fetchHouseholds} />}

      {showCreate && (
        <Card className="flex items-end gap-3">
          <div className="flex-1">
            <label className="text-sm font-medium text-gray-700 block mb-1">
              {t("householdName")}
            </label>
            <input
              value={newName}
              onChange={(e) => setNewName(e.target.value)}
              onKeyDown={(e) => e.key === "Enter" && handleCreate()}
              placeholder={t("namePlaceholder")}
              className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm outline-none focus:ring-2 focus:ring-blue-500/40 focus:border-blue-500"
              autoFocus
            />
          </div>
          <Button onClick={handleCreate} loading={creating}>{tc("create")}</Button>
        </Card>
      )}

      {loading ? (
        <div className="flex justify-center py-12">
          <Spinner className="h-8 w-8" />
        </div>
      ) : households.length === 0 ? (
        <Card className="text-center py-12">
          <p className="text-gray-500 text-sm">{t("empty")}</p>
          <p className="text-xs text-gray-400 mt-1">{t("emptyHint")}</p>
          <Button className="mt-4" onClick={() => setShowCreate(true)}>{t("create")}</Button>
        </Card>
      ) : (
        <div className="flex flex-col gap-3">
          {households.map((h) => (
            <Card key={h.id} className="flex items-center justify-between gap-4">
              <div className="min-w-0 flex-1">
                {renamingId === h.id ? (
                  <div className="flex items-center gap-2">
                    <Input
                      value={renameValue}
                      onChange={(e) => setRenameValue(e.target.value)}
                      onKeyDown={(e) => e.key === "Enter" && handleRename()}
                      className="flex-1"
                    />
                    <Button size="sm" loading={renaming} onClick={handleRename}>
                      {tc("rename")}
                    </Button>
                    <Button size="sm" variant="ghost" onClick={() => setRenamingId(null)}>
                      {tc("cancel")}
                    </Button>
                  </div>
                ) : (
                  <>
                    <p className="font-medium text-gray-900 truncate">{h.name}</p>
                    <p className="text-xs text-gray-500 mt-0.5">
                      {t("deviceCount", { count: h.device_count })} · {h.role}
                    </p>
                  </>
                )}
              </div>

              {renamingId !== h.id && (
                <div className="flex items-center gap-2 shrink-0">
                  <Link href={`/shares?household_id=${h.id}`}>
                    <Button size="sm" variant="secondary">{t("share")}</Button>
                  </Link>
                  <Button size="sm" variant="ghost" onClick={() => startRename(h)}>
                    ✏️ {tc("rename")}
                  </Button>
                  {h.device_count === 0 && (
                    confirmId === h.id ? (
                      <div className="flex items-center gap-1">
                        <span className="text-xs text-red-600">{t("deleteConfirm")}</span>
                        <Button
                          size="sm"
                          variant="danger"
                          loading={deletingId === h.id}
                          onClick={() => handleDelete(h.id)}
                        >
                          {tc("yes")}
                        </Button>
                        <Button size="sm" variant="ghost" onClick={clearConfirm}>
                          {tc("no")}
                        </Button>
                      </div>
                    ) : (
                      <Button
                        size="sm"
                        variant="danger"
                        loading={deletingId === h.id}
                        onClick={() => requestConfirm(h.id)}
                      >
                        {tc("delete")}
                      </Button>
                    )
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
