"use client";

import { Suspense, useState, useCallback, useEffect } from "react";
import { useSearchParams } from "next/navigation";
import { useAuth } from "@/lib/auth";
import { api, ApiError } from "@/lib/api";
import {
  isValidIranMobileInput,
  formatPhoneError,
  normalizeToE164,
} from "@/lib/validation";
import { LanguageSwitcher } from "@/components/LanguageSwitcher";
import { useTranslations } from "next-intl";
import { useRouter } from "@/i18n/navigation";
import { Button } from "@/components/ui/Button";
import { Input } from "@/components/ui/Input";
import { Card } from "@/components/ui/Card";
import { ErrorMessage } from "@/components/ui/ErrorMessage";
import type { OtpChannel } from "@/types";

function LoginPageContent() {
  const t = useTranslations("login");
  const tc = useTranslations("common");
  const { login, isAuthenticated, isLoading } = useAuth();
  const router = useRouter();
  const searchParams = useSearchParams();
  const isDev = searchParams.has("dev");

  const [step, setStep] = useState<"phone" | "otp">("phone");
  const [phone, setPhone] = useState("");
  const [phoneError, setPhoneError] = useState("");
  const [channel, setChannel] = useState<OtpChannel>("bale");
  const [otp, setOtp] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);
  const [countdown, setCountdown] = useState(0);
  const [devOtp, setDevOtp] = useState("");
  const [fetchingDevOtp, setFetchingDevOtp] = useState(false);
  const [sentChannel, setSentChannel] = useState<OtpChannel>("bale");

  const e164Phone = normalizeToE164(phone) ?? "";

  const startCountdown = useCallback((seconds: number) => {
    setCountdown(seconds);
    const interval = setInterval(() => {
      setCountdown((prev) => {
        if (prev <= 1) {
          clearInterval(interval);
          return 0;
        }
        return prev - 1;
      });
    }, 1000);
  }, []);

  useEffect(() => {
    if (!isDev || step !== "otp" || !e164Phone || devOtp) return;
    setFetchingDevOtp(true);
    api
      .get<{ phone: string; code: string; expires_at: string }>(
        `/dev/otp/${encodeURIComponent(e164Phone)}`,
        true,
      )
      .then((data) => {
        setDevOtp(data.code);
        setOtp(data.code);
      })
      .catch(() => {
        /* dev endpoint unavailable */
      })
      .finally(() => setFetchingDevOtp(false));
  }, [isDev, step, e164Phone, devOtp]);

  if (isAuthenticated && !isLoading) {
    router.push("/dashboard");
    return null;
  }

  const handleSendOtp = async () => {
    const normalized = normalizeToE164(phone);
    if (!phone.trim()) {
      setError(t("errPhoneRequired"));
      return;
    }
    if (!normalized) {
      setError(t("errPhoneInvalid"));
      return;
    }
    setError("");
    setLoading(true);
    try {
      const res = await api.sendOtp({ phone: normalized, channel });
      setSentChannel(res.channel ?? channel);
      startCountdown(res.retry_after_seconds);
      setStep("otp");
      setDevOtp("");
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("errSendOtp"));
    } finally {
      setLoading(false);
    }
  };

  const handleVerifyOtp = async () => {
    if (!otp.trim()) {
      setError(t("errOtpRequired"));
      return;
    }
    const normalized = normalizeToE164(phone);
    if (!normalized) {
      setError(t("errPhoneInvalid"));
      return;
    }
    setError("");
    setLoading(true);
    try {
      const res = await api.verifyOtp({ phone: normalized, code: otp.trim() });
      login(res.access_token, res.refresh_token, normalized);
      router.push("/dashboard");
    } catch (e) {
      setError(e instanceof ApiError ? e.detail : t("errInvalidCode"));
    } finally {
      setLoading(false);
    }
  };

  const validatePhone = (value: string) => {
    // Keep digits only for Iran local entry; allow leading + for paste.
    const cleaned = value.replace(/[^\d+]/g, "");
    setPhone(cleaned);
    const err = formatPhoneError(cleaned);
    setPhoneError(err ? t("errPhoneInvalid") : "");
  };

  const sentLabel =
    sentChannel === "sms" ? t("codeSentViaSms") : t("codeSentViaBale");

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50 px-4">
      <div className="absolute top-4 end-4">
        <LanguageSwitcher />
      </div>
      <Card className="w-full max-w-sm">
        <div className="text-center mb-6">
          <h1 className="text-xl font-semibold text-gray-900">{tc("appName")}</h1>
          <p className="text-sm text-gray-500 mt-1">
            {step === "phone" ? t("subtitlePhone") : t("subtitleOtp")}
          </p>
        </div>

        {error && (
          <div className="mb-4">
            <ErrorMessage message={error} />
          </div>
        )}

        {step === "phone" ? (
          <div className="flex flex-col gap-4">
            <Input
              label={t("phone")}
              type="tel"
              inputMode="tel"
              placeholder={t("phoneHint")}
              value={phone}
              error={phoneError}
              onChange={(e) => validatePhone(e.target.value)}
              onKeyDown={(e) => e.key === "Enter" && handleSendOtp()}
            />

            <fieldset className="flex flex-col gap-2">
              <legend className="text-sm font-medium text-gray-700">
                {t("channelLabel")}
              </legend>
              <label className="flex items-center gap-2 text-sm text-gray-800 cursor-pointer">
                <input
                  type="radio"
                  name="otp-channel"
                  checked={channel === "bale"}
                  onChange={() => setChannel("bale")}
                  className="accent-blue-600"
                />
                {t("channelBale")}
              </label>
              <label className="flex items-center gap-2 text-sm text-gray-800 cursor-pointer">
                <input
                  type="radio"
                  name="otp-channel"
                  checked={channel === "sms"}
                  onChange={() => setChannel("sms")}
                  className="accent-blue-600"
                />
                {t("channelSms")}
              </label>
            </fieldset>

            <Button
              onClick={handleSendOtp}
              loading={loading}
              disabled={!isValidIranMobileInput(phone)}
              className="w-full"
            >
              {t("sendOtp")}
            </Button>
            <p className="text-xs text-gray-500 text-center leading-relaxed">
              {channel === "bale" ? t("baleHint") : t("smsHint")}
            </p>
          </div>
        ) : (
          <div className="flex flex-col gap-4">
            <p className="text-sm text-gray-500 text-center">
              {sentLabel}{" "}
              <span className="font-medium text-gray-900" dir="ltr">
                {phone}
              </span>
            </p>

            {isDev && (
              <div className="rounded border border-yellow-300 bg-yellow-50 px-3 py-2 text-xs text-yellow-800">
                {fetchingDevOtp
                  ? t("devFetching")
                  : devOtp
                    ? t("devFilled", { code: devOtp })
                    : t("devUnavailable")}
              </div>
            )}

            <Input
              label={t("otp")}
              type="text"
              inputMode="numeric"
              placeholder="123456"
              maxLength={6}
              value={otp}
              onChange={(e) => setOtp(e.target.value.replace(/\D/g, ""))}
              onKeyDown={(e) => e.key === "Enter" && handleVerifyOtp()}
            />
            <Button onClick={handleVerifyOtp} loading={loading} className="w-full">
              {t("verify")}
            </Button>
            <div className="flex items-center justify-between text-sm">
              <button
                onClick={() => setStep("phone")}
                className="text-blue-600 hover:underline"
              >
                {t("changeNumber")}
              </button>
              {countdown > 0 ? (
                <span className="text-gray-400">{t("resendIn", { sec: countdown })}</span>
              ) : (
                <button
                  onClick={handleSendOtp}
                  className="text-blue-600 hover:underline"
                >
                  {t("resendCode")}
                </button>
              )}
            </div>
          </div>
        )}

        <p className="text-xs text-gray-400 text-center mt-6">{t("footer")}</p>
      </Card>
    </div>
  );
}

export default function LoginPage() {
  const tc = useTranslations("common");
  return (
    <Suspense fallback={
      <div className="min-h-screen flex items-center justify-center bg-gray-50 px-4">
        <Card className="w-full max-w-sm">
          <div className="text-center mb-6">
            <h1 className="text-xl font-semibold text-gray-900">{tc("appName")}</h1>
            <p className="text-sm text-gray-500 mt-1">{tc("loading")}</p>
          </div>
        </Card>
      </div>
    }>
      <LoginPageContent />
    </Suspense>
  );
}
