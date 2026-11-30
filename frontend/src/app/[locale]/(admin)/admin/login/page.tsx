"use client";

import { useState } from "react";
import { useAuth } from "@/lib/auth";
import { api, ApiError } from "@/lib/api";
import { LanguageSwitcher } from "@/components/LanguageSwitcher";
import { useTranslations } from "next-intl";
import { useRouter, Link } from "@/i18n/navigation";
import { Button } from "@/components/ui/Button";
import { Input } from "@/components/ui/Input";
import { Card } from "@/components/ui/Card";
import { ErrorMessage } from "@/components/ui/ErrorMessage";

export default function AdminLoginPage() {
  const t = useTranslations("admin");
  const tc = useTranslations("common");
  const { login, isAuthenticated, isLoading } = useAuth();
  const router = useRouter();

  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  if (isAuthenticated && !isLoading) {
    router.push("/admin");
    return null;
  }

  const handleSubmit = async () => {
    if (!username.trim() || !password) {
      setError(t("errLogin"));
      return;
    }
    setError("");
    setLoading(true);
    try {
      const res = await api.adminLogin({
        username: username.trim(),
        password,
      });
      login(res.access_token, res.refresh_token, username.trim());
      router.push("/admin");
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("errLogin"));
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50 px-4">
      <div className="absolute top-4 end-4">
        <LanguageSwitcher />
      </div>
      <Card className="w-full max-w-sm">
        <div className="text-center mb-6">
          <h1 className="text-xl font-semibold text-gray-900">{t("loginTitle")}</h1>
          <p className="text-sm text-gray-500 mt-1">{t("loginSubtitle")}</p>
        </div>

        {error && (
          <div className="mb-4">
            <ErrorMessage message={error} />
          </div>
        )}

        <div className="flex flex-col gap-4">
          <Input
            label={t("username")}
            type="text"
            autoComplete="username"
            value={username}
            onChange={(e) => setUsername(e.target.value)}
            onKeyDown={(e) => e.key === "Enter" && handleSubmit()}
          />
          <Input
            label={t("password")}
            type="password"
            autoComplete="current-password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            onKeyDown={(e) => e.key === "Enter" && handleSubmit()}
          />
          <Button onClick={handleSubmit} loading={loading} className="w-full">
            {t("signIn")}
          </Button>
          <Link
            href="/login"
            className="text-center text-sm text-blue-600 hover:underline"
          >
            {t("otpLoginLink")}
          </Link>
          <p className="text-xs text-gray-400 text-center">{tc("appName")}</p>
        </div>
      </Card>
    </div>
  );
}
