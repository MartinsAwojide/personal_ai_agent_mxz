"use client";

import { Suspense, useEffect, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { exchangeOAuthCode } from "@/lib/integrations/api";

function oauthDedupKey(code: string) {
  return `mcp-oauth-code-used:${code}`;
}

function CallbackContent() {
  const searchParams = useSearchParams();
  const router = useRouter();
  const [status, setStatus] = useState("Processing authorization...");
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const code = searchParams.get("code");
    const provider = searchParams.get("provider") || searchParams.get("state");

    if (!code) {
      setError("No authorization code found in URL.");
      return;
    }

    if (!provider) {
      setError("No provider specified in callback.");
      return;
    }

    // React 18 Strict Mode runs effects twice in dev; Google codes are single-use.
    const dedupKey = oauthDedupKey(code);
    if (typeof window !== "undefined" && sessionStorage.getItem(dedupKey)) {
      setStatus("Authorization already processed. Redirecting...");
      setTimeout(() => router.push("/integrations"), 800);
      return;
    }
    if (typeof window !== "undefined") {
      sessionStorage.setItem(dedupKey, "1");
    }

    const exchange = async () => {
      const redirectUri = `${window.location.origin}/integrations/callback`;
      try {
        const res = await exchangeOAuthCode(provider, code, redirectUri);

        if (res.success) {
          setStatus(`Authorization with ${provider} successful! Redirecting...`);
          setTimeout(() => router.push("/integrations"), 1500);
        } else {
          if (typeof window !== "undefined") {
            sessionStorage.removeItem(dedupKey);
          }
          setError(res.error);
        }
      } catch {
        if (typeof window !== "undefined") {
          sessionStorage.removeItem(dedupKey);
        }
        setError("Token exchange failed. Please try connecting again.");
      }
    };

    void exchange();
  }, [searchParams, router]);

  return (
    <div className="flex min-h-[400px] flex-col items-center justify-center p-4 text-center">
      {!error ? (
        <>
          <div className="mb-4 h-8 w-8 animate-spin rounded-full border-4 border-zinc-200 border-t-zinc-900" />
          <p className="text-zinc-600 dark:text-zinc-400">{status}</p>
        </>
      ) : (
        <div className="max-w-md rounded-2xl border border-red-200 bg-red-50 p-6 dark:border-red-900/50 dark:bg-red-950/30">
          <h1 className="text-lg font-semibold text-red-900 dark:text-red-100">
            Connection Failed
          </h1>
          <p className="mt-2 text-sm text-red-800 dark:text-red-200">{error}</p>
          <button
            onClick={() => router.push("/integrations")}
            className="mt-6 inline-flex h-10 items-center justify-center rounded-lg bg-red-900 px-4 text-sm font-semibold text-white transition hover:bg-red-800 dark:bg-red-800 dark:hover:bg-red-700"
          >
            Back to Integrations
          </button>
        </div>
      )}
    </div>
  );
}

export default function IntegrationCallbackPage() {
  return (
    <Suspense
      fallback={
        <div className="flex min-h-[400px] items-center justify-center">
          Loading...
        </div>
      }
    >
      <CallbackContent />
    </Suspense>
  );
}
