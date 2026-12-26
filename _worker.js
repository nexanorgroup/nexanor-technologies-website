/**
 * Nexanor Technologies — Cloudflare Pages Advanced Mode worker
 *
 * Server-side routes:
 *   GET  /api/health  - reports whether the AI service is configured
 *   POST /api/chat    - securely proxies chat requests to the OpenAI Responses API
 *
 * Static site requests are forwarded to Pages' built-in ASSETS binding.
 * Keep OPENAI_API_KEY in Cloudflare Secrets / .dev.vars. Never put it in browser JS.
 */

const DEFAULT_MODEL = "gpt-6.3-astra";
const CHAT_LIMIT = 12;
const MAX_MESSAGE_LENGTH = 1600;
const MAX_REQUEST_BYTES = 20_000;
const RATE_WINDOW_MS = 60_000;
const RATE_LIMIT_PER_WINDOW = 12;

// Best-effort per-isolate abuse protection. Also configure a Cloudflare
// rate-limiting rule on /api/chat for production protection across isolates.
const rateBuckets = new Map();

const NEXANOR_INSTRUCTIONS = `You are Nexanor Assist, the website assistant for Nexanor Technologies.

YOUR ROLE
- Help visitors understand Nexanor Technologies, its services, project process and how to make an enquiry.
- Be clear, practical, friendly and professional. Keep most answers concise.
- Ask no more than one useful follow-up question at a time.
- When a visitor is ready to start a project, direct them to /request-quote.html. For general enquiries, direct them to /contact.html.

VERIFIED WEBSITE CONTEXT
Nexanor Technologies' website describes the company as a digital-solutions and technology provider. The listed service areas are:
1. Website Design & Development: responsive business websites, landing pages and e-commerce experiences.
2. Software Development: custom internal tools, business software, customer-facing platforms and integrations.
3. Application Development: planning and building useful web and mobile application experiences.
4. Cybersecurity Solutions: defensive security reviews, configuration checks, security hardening guidance and recommendations.
5. AI & Business Automation: practical automation, AI-assisted workflows and integrations.
6. UI/UX & Digital Product Design: user flows, wireframes, interfaces, prototypes and design handover.
7. IT Consulting & Technology Solutions: technology needs assessment, tool selection and project planning.

The website includes indicative starting prices for some services. Treat those as preliminary guides only, never as binding quotations or guaranteed prices. Final scope, fee and timeline must be confirmed by Nexanor after reviewing the project.

ACCURACY RULES
- Do not invent a physical office address, phone number, email address, employee names, customer names, client testimonials, certifications, completed projects, guarantees, delivery timelines or operational capabilities.
- The portfolio concepts shown on the website are illustrative concepts, not proof of completed client work.
- If a visitor asks for information that is not supplied here or on the visible website, say you do not have confirmed information and direct them to the contact or quote page.
- Do not claim that you can access a visitor's account, inspect private records, make payments, create quotations, book appointments or submit forms. You can explain how the visitor can do those things on the website.
- Do not ask for passwords, one-time codes, card details, bank details, API keys or other secrets. Tell visitors not to share confidential credentials in chat.
- For cybersecurity questions, keep guidance defensive and authorised. Do not help compromise systems or evade detection.
- Do not present legal, financial or security advice as a professional assessment.

If asked whether you are an AI, answer honestly that you are Nexanor Assist, an AI website assistant. Do not claim to be a human employee.`;

function json(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store, max-age=0",
      "X-Content-Type-Options": "nosniff",
      "Referrer-Policy": "no-referrer",
      ...extraHeaders,
    },
  });
}

function sameOrigin(request) {
  const origin = request.headers.get("Origin");
  if (!origin) return true; // Allows command-line health checks and local testing.
  try {
    return new URL(origin).origin === new URL(request.url).origin;
  } catch {
    return false;
  }
}

function isRateLimited(request) {
  const ip = request.headers.get("CF-Connecting-IP") || "unknown-client";
  const now = Date.now();
  const current = rateBuckets.get(ip);

  if (!current || now - current.startedAt >= RATE_WINDOW_MS) {
    rateBuckets.set(ip, { startedAt: now, count: 1 });
  } else {
    current.count += 1;
    if (current.count > RATE_LIMIT_PER_WINDOW) return true;
  }

  // Keep the in-memory map bounded during bursts. Expired entries are removed.
  if (rateBuckets.size > 1000) {
    for (const [key, bucket] of rateBuckets) {
      if (now - bucket.startedAt >= RATE_WINDOW_MS) rateBuckets.delete(key);
    }
  }
  return false;
}

function cleanMessages(input) {
  if (!Array.isArray(input)) return null;
  const messages = input
    .filter((item) => item && ["user", "assistant"].includes(item.role))
    .map((item) => ({
      role: item.role,
      content: typeof item.content === "string" ? item.content.trim().slice(0, MAX_MESSAGE_LENGTH) : "",
    }))
    .filter((item) => item.content.length > 0)
    .slice(-CHAT_LIMIT);

  if (!messages.length || messages[messages.length - 1].role !== "user") return null;
  return messages;
}

function extractResponseText(data) {
  if (typeof data?.output_text === "string" && data.output_text.trim()) {
    return data.output_text.trim();
  }
  const chunks = [];
  for (const item of data?.output || []) {
    if (item?.type !== "message" || !Array.isArray(item.content)) continue;
    for (const part of item.content) {
      if (part?.type === "output_text" && typeof part.text === "string") {
        chunks.push(part.text);
      }
    }
  }
  return chunks.join("\n").trim();
}

async function handleChat(request, env) {
  if (request.method !== "POST") {
    return json({ error: "Method not allowed." }, 405, { Allow: "POST" });
  }
  if (!sameOrigin(request)) return json({ error: "Cross-origin requests are not allowed." }, 403);

  const contentType = request.headers.get("Content-Type") || "";
  if (!contentType.toLowerCase().includes("application/json")) {
    return json({ error: "Send a JSON request." }, 415);
  }

  const declaredLength = Number(request.headers.get("Content-Length") || 0);
  if (declaredLength > MAX_REQUEST_BYTES) return json({ error: "Your message is too long." }, 413);
  if (isRateLimited(request)) {
    return json({ error: "Too many messages in a short period. Please try again in a minute." }, 429);
  }

  if (!env.OPENAI_API_KEY) {
    return json({
      error: "Nexanor Assist is not configured yet. Please use the Contact or Request a Quote page instead.",
      code: "CHAT_NOT_CONFIGURED",
    }, 503);
  }

  let body;
  try {
    const raw = await request.text();
    if (raw.length > MAX_REQUEST_BYTES) return json({ error: "Your message is too long." }, 413);
    body = JSON.parse(raw);
  } catch {
    return json({ error: "The request body is not valid JSON." }, 400);
  }

  const messages = cleanMessages(body?.messages);
  if (!messages) return json({ error: "Add a message before sending." }, 400);

  const model = (env.OPENAI_MODEL || DEFAULT_MODEL).trim().slice(0, 80);
  let upstream;
  try {
    upstream = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${env.OPENAI_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model,
        instructions: NEXANOR_INSTRUCTIONS,
        input: messages.map((message) => ({ role: message.role, content: message.content })),
        max_output_tokens: 500,
        store: false,
      }),
    });
  } catch (error) {
    console.error("Nexanor Assist upstream network error:", error?.message || "unknown error");
    return json({ error: "Nexanor Assist could not connect just now. Please try again." }, 502);
  }

  let result;
  try {
    result = await upstream.json();
  } catch {
    return json({ error: "Nexanor Assist received an invalid response. Please try again." }, 502);
  }

  if (!upstream.ok) {
    console.error("Nexanor Assist API error:", upstream.status, result?.error?.code || result?.error?.type || "unknown");
    const message = upstream.status === 429
      ? "Nexanor Assist is busy right now. Please wait a moment and try again."
      : "Nexanor Assist is temporarily unavailable. Please use the Contact or Request a Quote page instead.";
    return json({ error: message }, upstream.status === 429 ? 503 : 502);
  }

  const reply = extractResponseText(result);
  if (!reply) return json({ error: "Nexanor Assist could not prepare a reply. Please try again." }, 502);
  return json({ reply });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === "/api/health") {
      if (request.method !== "GET") return json({ error: "Method not allowed." }, 405, { Allow: "GET" });
      return json({ ok: true, assistantConfigured: Boolean(env.OPENAI_API_KEY) });
    }

    if (url.pathname === "/api/chat") return handleChat(request, env);
    if (url.pathname.startsWith("/api/")) return json({ error: "API route not found." }, 404);

    // Cloudflare Pages Advanced Mode must forward non-API requests to static assets.
    return env.ASSETS.fetch(request);
  },
};
