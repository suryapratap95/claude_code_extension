// trim-tool-output — a request-side transformer for @bridge-ai/claude-bridge.
// Walks the outgoing request and collapses any tool_result content block whose
// text exceeds MAX_TOOL_CHARS by keeping the head and tail with a clear elision
// marker. Lossless heuristic — no LLM summarization. Pairs well with Bash/grep/
// find tool calls that dump multi-thousand-line output.
//
// Register in your config.json:
//   "transformers": [
//     {
//       "path": "/abs/path/to/extensions/trim-tool-output.js",
//       "options": { "maxChars": 8000, "headChars": 2000, "tailChars": 2000 }
//     }
//   ]
//
// Then attach it to a provider:
//   "transformer": { "use": ["openrouter", "trim-tool-output"] }

class TrimToolOutputTransformer {
  static TransformerName = "trim-tool-output";

  constructor(options) {
    const o = options || {};
    this.name = "trim-tool-output";
    this.maxChars = Number.isFinite(o.maxChars) ? o.maxChars : 8000;
    this.headChars = Number.isFinite(o.headChars) ? o.headChars : 2000;
    this.tailChars = Number.isFinite(o.tailChars) ? o.tailChars : 2000;
  }

  trim(text) {
    if (typeof text !== "string" || text.length <= this.maxChars) return text;
    const removed = text.length - this.headChars - this.tailChars;
    return (
      text.slice(0, this.headChars) +
      `\n…[trimmed ${removed} chars by trim-tool-output]…\n` +
      text.slice(text.length - this.tailChars)
    );
  }

  // Tool results in Anthropic-style payloads sit on user messages as content
  // blocks of type "tool_result". OpenAI-style payloads use role "tool" with a
  // string content. Handle both shapes.
  trimMessage(msg) {
    if (!msg) return;
    if (msg.role === "tool" && typeof msg.content === "string") {
      msg.content = this.trim(msg.content);
      return;
    }
    if (!Array.isArray(msg.content)) return;
    for (const block of msg.content) {
      if (!block || typeof block !== "object") continue;
      if (block.type === "tool_result") {
        if (typeof block.content === "string") {
          block.content = this.trim(block.content);
        } else if (Array.isArray(block.content)) {
          for (const inner of block.content) {
            if (inner && inner.type === "text" && typeof inner.text === "string") {
              inner.text = this.trim(inner.text);
            }
          }
        }
      } else if (block.type === "text" && typeof block.text === "string" && msg.role === "tool") {
        block.text = this.trim(block.text);
      }
    }
  }

  async transformRequestIn(request) {
    if (request && Array.isArray(request.messages)) {
      for (const msg of request.messages) this.trimMessage(msg);
    }
    return request;
  }
}

module.exports = TrimToolOutputTransformer;
