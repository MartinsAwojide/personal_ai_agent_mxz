"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { useChat } from "@/lib/hooks/useChat";
import { ChatInput } from "./ChatInput";
import { MessageList } from "./MessageList";
import { SuggestionsBar } from "./SuggestionsBar";

export function ChatInterface() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const initialSessionId = searchParams.get("session_id") ?? undefined;
  const initialPrompt = searchParams.get("prompt") ?? undefined;

  const { messages, pending, typing, currentAgent, transportReady, sendMessage } =
    useChat(initialSessionId);
  const [started, setStarted] = useState(false);
  const autoPromptHandledRef = useRef(false);

  // Auto-send preset prompt from Quick Actions only after WS handshake attempt finishes
  // (avoids racing connect vs send and spurious "WebSocket not connected" / duplicate sends).
  useEffect(() => {
    if (!initialPrompt || !transportReady || started || autoPromptHandledRef.current) return;
    autoPromptHandledRef.current = true;
    setStarted(true);
    const params = new URLSearchParams(searchParams.toString());
    params.delete("prompt");
    const next = params.toString();
    const path = next ? `/chat?${next}` : "/chat";
    window.history.replaceState(null, "", path);
    router.replace(path, { scroll: false });
    sendMessage(initialPrompt);
  }, [initialPrompt, transportReady, started, sendMessage, router, searchParams]);

  useEffect(() => {
    if (!initialPrompt) autoPromptHandledRef.current = false;
  }, [initialPrompt]);

  const handleSend = useCallback(
    (text: string) => {
      setStarted(true);
      sendMessage(text);
    },
    [sendMessage]
  );

  return (
    <div className="flex h-[calc(100vh-3.5rem)] flex-col">
      <MessageList messages={messages} typing={typing} />

      <div className="shrink-0 border-t border-zinc-200 bg-white px-4 pb-4 pt-3 dark:border-zinc-800 dark:bg-zinc-950">
        {messages.length === 0 && !typing && (
          <div className="mb-3">
            <SuggestionsBar onSelect={handleSend} />
          </div>
        )}
        <ChatInput onSend={handleSend} disabled={pending} />
        <p className="mt-2 text-center text-xs text-zinc-400">
          {typing ? (currentAgent || "Processing...") : "Online"}
          <br />
          Press{" "}
          <kbd className="rounded border border-zinc-200 px-1 font-mono dark:border-zinc-700">
            Enter
          </kbd>{" "}
          to send,{" "}
          <kbd className="rounded border border-zinc-200 px-1 font-mono dark:border-zinc-700">
            Shift+Enter
          </kbd>{" "}
          for new line
        </p>
      </div>
    </div>
  );
}
