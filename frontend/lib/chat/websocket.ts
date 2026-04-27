import { apiFetch, getApiBaseUrl } from "@/lib/api/client";
import type { WsIncomingMessage } from "./types";

type ChatWebSocketOptions = {
  onStep: (step: Record<string, unknown>) => void;
  onFinalResponse: (message: string, sessionId: string) => void;
  onSessionCreated: (sessionId: string) => void;
  onError: (error: string) => void;
  onClose: () => void;
  /**
   * When true, a failed WS handshake does not call onError (REST fallback is normal in dev).
   * Runtime errors from frames still use onError.
   */
  suppressHandshakeError?: boolean;
};

export class ChatWebSocket {
  private ws: WebSocket | null = null;
  private opts: ChatWebSocketOptions;

  constructor(opts: ChatWebSocketOptions) {
    this.opts = opts;
  }

  /** Resolves true when the socket is open, false on error or timeout. */
  connect(timeoutMs = 5000): Promise<boolean> {
    let base = getApiBaseUrl();
    if (!base) {
      base = window.location.origin;
    }
    const wsBase = base.replace(/^http/, "ws");
    const token =
      typeof window !== "undefined"
        ? sessionStorage.getItem("access_token")
        : null;
    const qs = token
      ? `?access_token=${encodeURIComponent(token)}`
      : "";
    const socket = new WebSocket(`${wsBase}/ws/chat${qs}`);
    this.ws = socket;

    return new Promise((resolve) => {
      const timer = window.setTimeout(() => resolve(false), timeoutMs);

      const finish = (ok: boolean) => {
        window.clearTimeout(timer);
        resolve(ok);
      };

      socket.onopen = () => finish(true);

      socket.onerror = () => {
        if (!this.opts.suppressHandshakeError) {
          this.opts.onError("WebSocket connection error");
        }
        finish(false);
      };

      socket.onmessage = (event) => {
        try {
          const data = JSON.parse(event.data as string) as WsIncomingMessage;
          if ("error" in data && typeof data.error === "string") {
            this.opts.onError(data.error);
          } else if ("type" in data && data.type === "session_created") {
            this.opts.onSessionCreated(data.session_id);
          } else if ("type" in data && data.type === "final_response") {
            this.opts.onFinalResponse(data.message, data.session_id);
          } else {
            this.opts.onStep(data as Record<string, unknown>);
          }
        } catch {
          // non-JSON frame — ignore
        }
      };

      socket.onclose = () => {
        this.opts.onClose();
      };
    });
  }

  send(message: string, sessionId?: string) {
    if (!this.ws || this.ws.readyState !== WebSocket.OPEN) {
      this.opts.onError("WebSocket not connected");
      return;
    }
    this.ws.send(JSON.stringify({ message, session_id: sessionId ?? null }));
  }

  close() {
    this.ws?.close();
    this.ws = null;
  }

  get readyState() {
    return this.ws?.readyState ?? WebSocket.CLOSED;
  }
}

/** REST fallback for environments where WebSocket is unavailable. */
export async function sendMessageRest(
  message: string,
  sessionId?: string
): Promise<{ response: string; session_id: string }> {
  const result = await apiFetch<{ response: string; session_id: string }>("/api/v1/chat/", {
    method: "POST",
    body: JSON.stringify({ message, session_id: sessionId ?? null }),
  });

  if (!result.success) {
    throw new Error(result.error);
  }
  return result.data;
}
