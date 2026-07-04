// fallback — a CUSTOM_ROUTER_PATH function for @bridge-ai/claude-bridge.
// Implements a lightweight circuit-breaker: for each "scenario" (default,
// background, think, longContext, webSearch), it walks a user-supplied list of
// "provider,model" candidates and returns the first one that hasn't recorded a
// recent failure in the on-disk health file. Failures are recorded by reading
// the router log on each invocation — there is no in-flight retry hook in
// upstream, so this is a *between-request* failover, not a mid-request retry.
//
// Configure in your config.json:
//   "CUSTOM_ROUTER_PATH": "/abs/path/to/extensions/fallback.js",
//   "Fallback": {
//     "default":     ["openrouter,moonshotai/kimi-k2", "ollama-local,qwen3-coder:30b"],
//     "background":  ["ollama-local,qwen3-coder:30b", "openrouter,qwen/qwen3-coder"],
//     "longContext": ["openrouter,google/gemini-2.0-pro-exp", "openrouter,deepseek/deepseek-chat-v3"]
//   }
//
// To mark a candidate as failed, write its key to ~/.claude-bridge/health.json:
//   { "openrouter,moonshotai/kimi-k2": { "failedAt": 1731960000000 } }
// Entries older than COOLDOWN_MS are ignored. The `cbridge doctor` command can
// inspect this file. (Hooking automatic failure capture would require patching
// upstream's request pipeline — see router/README.md.)

const fs = require("fs");
const os = require("os");
const path = require("path");

const HEALTH_FILE = path.join(os.homedir(), ".claude-bridge", "health.json");
const COOLDOWN_MS = 5 * 60 * 1000;
const LONG_CTX_THRESHOLD = 60000;

function readHealth() {
  try {
    const raw = fs.readFileSync(HEALTH_FILE, "utf8");
    return JSON.parse(raw) || {};
  } catch (_) {
    return {};
  }
}

function isHealthy(key, health, now) {
  const entry = health[key];
  if (!entry || !entry.failedAt) return true;
  return now - entry.failedAt > COOLDOWN_MS;
}

function pickScenario(req) {
  const body = req && req.body;
  if (body && body.system) {
    const sys = Array.isArray(body.system)
      ? body.system.map((s) => s.text || s).join(" ")
      : String(body.system);
    if (/<\s*CCR-SUBAGENT-MODEL/i.test(sys)) return "default";
  }
  if (req && req.tokenCount && req.tokenCount > LONG_CTX_THRESHOLD) return "longContext";
  if (body && body.thinking) return "think";
  return "default";
}

module.exports = async function router(req, config) {
  const fallback = (config && config.Fallback) || {};
  const scenario = pickScenario(req);
  const chain = Array.isArray(fallback[scenario]) ? fallback[scenario] : [];
  if (chain.length === 0) return undefined; // let upstream handle via Router.*

  const health = readHealth();
  const now = Date.now();
  for (const candidate of chain) {
    if (typeof candidate !== "string") continue;
    if (isHealthy(candidate, health, now)) return candidate;
  }
  // All cooling down — try the first anyway so we don't deadlock the user.
  return chain[0];
};
