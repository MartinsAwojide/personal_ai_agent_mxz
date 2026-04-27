/* eslint-disable @typescript-eslint/no-explicit-any */
import type { ApiResult } from "./types";
import { toast } from "sonner";

const API_BASE_URL = (process.env.NEXT_PUBLIC_API_URL ?? "").replace(/\/$/, "");

/**
 * Default `localhost` (not `127.0.0.1`) so `access_token` cookies match the usual dev URL
 * `http://localhost:3000`. Override with `NEXT_PUBLIC_DEV_API_FALLBACK` if you open the app on 127.0.0.1.
 */
const DEV_BROWSER_API_FALLBACK = (
  process.env.NEXT_PUBLIC_DEV_API_FALLBACK ?? "http://localhost:8000"
).replace(/\/$/, "");

/**
 * Base URL for browser and `apiFetch`. In development, when `NEXT_PUBLIC_API_URL` is unset, the browser
 * uses the FastAPI origin directly so long requests (e.g. chat) are not proxied by `next dev`, which
 * can reset with ECONNRESET. Server-side and production builds keep an empty base for same-origin `/api`.
 */
function resolveApiBaseUrl(): string {
  if (API_BASE_URL) return API_BASE_URL;
  if (
    process.env.NODE_ENV === "development" &&
    typeof window !== "undefined"
  ) {
    return DEV_BROWSER_API_FALLBACK;
  }
  return "";
}

export function getApiBaseUrl(): string {
  return resolveApiBaseUrl();
}

export async function apiFetch<T>(
  path: string,
  options: RequestInit = {}
): Promise<ApiResult<T>> {
  const base = resolveApiBaseUrl();
  const url = path.startsWith("http") ? path : `${base}${path}`;
  
  try {
    const response = await fetch(url, {
      ...options,
      credentials: options.credentials ?? "include",
      headers: {
        "Content-Type": "application/json",
        ...options.headers,
      },
    });

    if (!response.ok) {
      const errorText = await response.text();
      let errorMessage = `Error ${response.status}`;
      try {
        const errorJson = JSON.parse(errorText);
        errorMessage = errorJson.detail || errorJson.message || errorMessage;
        
        // Handle specific case where detail is an object (like my recent backend fix)
        if (typeof errorMessage === "object" && errorMessage !== null) {
          errorMessage = (errorMessage as any).message || JSON.stringify(errorMessage);
        }
      } catch {
        // Fallback to generic status error
      }

      if (response.status === 401) {
        toast.error(
          typeof errorMessage === "string" && errorMessage.length
            ? errorMessage
            : "Session expired. Please log in again.",
          { id: "auth-error" },
        );
      } else {
        toast.error(errorMessage);
      }

      return { success: false, error: errorMessage };
    }

    const data = (await response.json()) as T;
    return { success: true, data };
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error);
    toast.error(errorMessage);
    return { success: false, error: errorMessage };
  }
}
