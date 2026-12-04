import { streamSimple } from "@oh-my-pi/pi-ai";
import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";
import { type Reactive, signal } from "@oh-my-pi/pi-tui";
import { jsx } from "@oh-my-pi/pi-tui/jsx-runtime";

const MODEL = "openai-codex/gpt-6.2-astra";

const SYSTEM_PROMPT = `Rewrite the assistant's reply in clear, plain English, keeping its meaning. Use normal human English, easy to read, easy to parse, normal sentence structure, no invented terms, concise. Use the conversation for context. Output only the rewrite.`;

function textOf(content: string | readonly { type: string }[]): string {
  if (typeof content === "string") return content;
  return content
    .flatMap((part) =>
      part.type === "text" && "text" in part && typeof part.text === "string"
        ? [part.text]
        : [],
    )
    .join("\n");
}

function card(text: Reactive<string>) {
  return jsx("card", { head: "declaude", children: jsx("md", { text }) });
}

export default function (pi: ExtensionAPI) {
  pi.registerMessageRenderer("declaude", (message) =>
    card(textOf(message.content)),
  );

  pi.registerCommand("declaude", {
    description: "Rewrite the last reply into plain English with astra",
    async handler(_args, ctx) {
      if (!ctx.isIdle()) {
        ctx.ui.notify("Wait for the reply to finish", "warning");
        return;
      }

      const messages = ctx.sessionManager.getBranch().flatMap((entry) => {
        if (entry.type !== "message") return [];
        const { role, content } = entry.message;
        if (role !== "user" && role !== "assistant") return [];
        const text = textOf(content);
        return text ? [{ role, text }] : [];
      });
      const lastUser = messages.findLastIndex(
        (message) => message.role === "user",
      );
      const reply = messages
        .slice(lastUser + 1)
        .map((message) => message.text)
        .join("\n\n");
      if (!reply) {
        ctx.ui.notify("No reply to rewrite", "warning");
        return;
      }
      const conversation = messages
        .slice(0, lastUser + 1)
        .map(
          (message) =>
            `${message.role === "user" ? "User" : "Assistant"}: ${message.text}`,
        )
        .join("\n\n");

      const model = ctx.models.resolve(MODEL);
      if (!model) {
        ctx.ui.notify(`${MODEL} is not available`, "error");
        return;
      }

      ctx.ui.setStatus("declaude", "Translating from claudish...");
      const rewrite = signal("");
      ctx.ui.setWidget("declaude", () => card(rewrite));
      try {
        const stream = streamSimple(
          model,
          {
            systemPrompt: SYSTEM_PROMPT,
            messages: [
              {
                role: "user",
                content: `<conversation>\n${conversation}\n</conversation>\n\n<reply>\n${reply}\n</reply>`,
                timestamp: Date.now(),
              },
            ],
          },
          {
            apiKey: await ctx.modelRegistry.getApiKey(model),
            reasoning: "medium",
          },
        );
        for await (const event of stream) {
          if (event.type === "text_delta")
            rewrite.update((text) => text + event.delta);
        }
        const response = await stream.result();
        const text = textOf(response.content);
        if (response.stopReason !== "stop" || !text) {
          ctx.ui.notify(
            `declaude failed: ${response.errorMessage ?? response.stopReason}`,
            "error",
          );
          return;
        }
        pi.sendMessage({
          customType: "declaude",
          content: text,
          display: true,
        });
      } finally {
        ctx.ui.setWidget("declaude", undefined);
        ctx.ui.setStatus("declaude", undefined);
      }
    },
  });
}
