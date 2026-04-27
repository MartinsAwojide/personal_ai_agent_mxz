/* eslint-disable @typescript-eslint/no-explicit-any */
"use client";

import { GoogleLogin, GoogleOAuthProvider } from "@react-oauth/google";
import { useRouter } from "next/navigation";
import { useState } from "react";

import { getApiBaseUrl } from "@/lib/api/client";

const SignIn = () => {
  const router = useRouter();
  const [error, setError] = useState<string | null>(null);

  const handleSuccess = async (credentialResponse: any) => {
    const idToken = credentialResponse.credential;
    if (!idToken) {
      setError("Failed to get ID token from Google.");
      return;
    }

    try {
      const base = getApiBaseUrl().replace(/\/$/, "");
      const path = "/api/v1/auth/google";
      const url = base ? `${base}${path}` : path;

      const response = await fetch(url, {
        method: "POST",
        credentials: "include",
        headers: {
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ id_token: idToken }),
      });

      if (response.ok) {
        const data = (await response.json()) as { access_token?: string };
        if (data.access_token && typeof window !== "undefined") {
          sessionStorage.setItem("access_token", data.access_token);
        }
        router.push("/dashboard");
      } else {
        const errorText = await response.text();
        let message = "Login failed. Please try again.";
        try {
          const errorData = JSON.parse(errorText) as { detail?: string };
          message =
            (typeof errorData.detail === "string" && errorData.detail) ||
            message;
        } catch {
          if (response.status === 404) {
            message =
              "API not reachable from the dev server. Is the backend running on port 8000?";
          }
        }
        setError(message);
      }
    } catch (err) {
      setError("An error occurred during login.");
      console.error(err);
    }
  };

  const handleError = () => {
    setError("Login with Google failed. Please try again.");
  };

  return (
    <GoogleOAuthProvider
      clientId={
        process.env.GOOGLE_CLIENT_ID ||
        process.env.NEXT_PUBLIC_GOOGLE_CLIENT_ID ||
        ""
      }
    >
      <div className="flex flex-col items-center justify-center gap-4">
        <GoogleLogin
          onSuccess={handleSuccess}
          onError={handleError}
          useOneTap
        />
        {error && <p className="text-red-500">{error}</p>}
      </div>
    </GoogleOAuthProvider>
  );
};

export default SignIn;
