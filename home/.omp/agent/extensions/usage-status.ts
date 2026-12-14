import type { ExtensionAPI, ExtensionContext } from "@oh-my-pi/pi-coding-agent";
import { quotaFromReports } from "@oh-my-pi/pi-coding-agent/modes/interactive/status-quota";
import {
  limitMatchesActiveAccount,
  sessionActiveAccount,
} from "@oh-my-pi/pi-coding-agent/slash-commands/helpers/active-oauth-account";

// Same thresholds as the built-in usage segment
const color = (percent: number, googleUltra = false) =>
  googleUltra
    ? percent >= 95
      ? "error"
      : percent >= 80
        ? "warning"
        : "muted"
    : percent >= 80
      ? "error"
      : percent >= 50
        ? "warning"
        : "muted";

// Like the built-in usage segment but without the inner space, e.g. 4h48m or 3d11h
function until(minutes: number): string {
  const text =
    minutes < 60
      ? `${minutes}m`
      : minutes < 1440
        ? `${Math.floor(minutes / 60)}h${minutes % 60}m`
        : `${Math.floor(minutes / 1440)}d${Math.floor((minutes % 1440) / 60)}h`;
  return text.replace(/(?<=[hd])0[mh]$/, "");
}

// omp caches usage reports for 5 minutes, so this rarely hits the network
async function update(ctx: ExtensionContext) {
  const { model, modelRegistry, ui } = ctx;
  if (!model) return;
  const auth = modelRegistry.authStorage;
  const quota = quotaFromReports(
    await auth.usage.reports?.(),
    {
      provider: model.provider,
      modelId: model.id,
      identity: sessionActiveAccount(
        auth,
        model.provider,
        ctx.sessionManager.getSessionId(),
      ),
    },
    { limitMatchesActiveAccount },
    Date.now(),
  );
  const googleUltra = model.provider === "google-ai-ultra";
  const part = (percent: number, minutes?: number) => {
    const shown = googleUltra
      ? Math.round(percent * 10) / 10
      : Math.round(percent);
    return (
      (minutes === undefined ? "" : ui.theme.fg("text", `${until(minutes)} `)) +
      ui.theme.fg(color(shown, googleUltra), `${shown}%`)
    );
  };
  const five = quota?.fiveHour;
  const week = quota?.sevenDay;
  const month = quota?.monthly;
  const text = [
    five && part(five.percent, five.resetMinutes),
    week && part(week.percent, week.resetHours && week.resetHours * 60),
    month && part(month.percent, month.resetHours && month.resetHours * 60),
  ]
    .filter(Boolean)
    .join(ui.theme.fg("dim", ui.theme.symbols.symbol("sep.dot")));
  ui.setStatus("usage", text || undefined);
}

export default function (pi: ExtensionAPI) {
  // Run in the background so startup and turns never wait on a fetch
  const schedule = (_event: unknown, ctx: ExtensionContext) => {
    ctx.setTimeout(() => update(ctx), 0);
  };
  pi.on("session_start", schedule);
  pi.on("turn_start", schedule);
  pi.on("turn_end", schedule);
}
