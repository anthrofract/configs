import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";

const EDIT_TOOLS = new Set(["edit", "write", "ast_edit"]);

const MARKER = `Read-only mode is ACTIVE. STRICTLY FORBIDDEN: editing files, changing system state, and running builds or tests. You may ONLY observe, analyze, and plan. Take only actions whose sole effect is to give you information; everything outside this conversation must be exactly as it was afterward. If you're unsure whether an action changes anything, don't take it. The user enabled read-only mode intentionally, so there is no need to inform them it is on, and do not bug them to turn it off. Read-only mode applies only while this message is the last in the conversation.`;

// Module scope, so subagent sessions share the toggle
let readOnly = false;

export default function (pi: ExtensionAPI) {
  pi.registerShortcut("alt+x", {
    description: "Toggle read-only mode",
    handler(ctx) {
      readOnly = !readOnly;
      // md-hand_back_right_off
      ctx.ui.setStatus("read-only", readOnly ? "\u{f1831}" : undefined);
    },
  });

  pi.on("tool_call", (event) => {
    if (readOnly && EDIT_TOOLS.has(event.toolName)) {
      return {
        block: true,
        reason:
          "Read-only mode is on. The user must turn it off to enable edits.",
      };
    }
  });

  pi.on("context", (event) => {
    if (!readOnly) return;
    return {
      messages: [
        ...event.messages,
        {
          role: "custom",
          customType: "read-only",
          content: MARKER,
          display: false,
          attribution: "agent",
          timestamp: Date.now(),
        },
      ],
    };
  });
}
