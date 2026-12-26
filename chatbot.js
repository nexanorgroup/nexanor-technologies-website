/* Nexanor Assist — public-site chatbot UI. The model API key is never stored here. */
(() => {
  const page = document.body?.dataset?.page || "home";
  const privatePages = new Set([
    "dashboard", "profile", "quotations", "quotation", "negotiation", "invoices",
    "invoice", "payment", "payments", "customer-projects", "customer-project",
    "notifications", "support", "security", "logout", "admin-login", "admin",
    "admin-customers", "admin-customer", "admin-services", "admin-service-new",
    "admin-service-edit", "admin-pricing", "admin-quotations", "admin-quotation",
    "admin-negotiations", "admin-invoices", "admin-payments", "admin-projects",
    "admin-portfolio", "admin-blog", "admin-careers", "admin-messages",
    "admin-support", "admin-notifications", "admin-settings", "admin-team",
    "admin-roles", "admin-activity-logs", "admin-analytics"
  ]);
  if (privatePages.has(page) || document.getElementById("nexanor-chat-widget")) return;

  const icons = {
    spark: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="m12 2 1.9 6.1L20 10l-6.1 1.9L12 18l-1.9-6.1L4 10l6.1-1.9L12 2Z"/><path d="m19 15 .9 2.1L22 18l-2.1.9L19 21l-.9-2.1L16 18l2.1-.9L19 15Z"/></svg>',
    send: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="m22 2-7 20-4-9-9-4 20-7Z"/><path d="M22 2 11 13"/></svg>',
    close: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="m18 6-12 12M6 6l12 12"/></svg>',
    message: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M21 11.5a8.5 8.5 0 0 1-8.5 8.5 9 9 0 0 1-4-.9L3 21l1.9-5.5a9 9 0 0 1-.9-4A8.5 8.5 0 0 1 12.5 3h.5a8.5 8.5 0 0 1 8 8v.5Z"/></svg>'
  };

  const widget = document.createElement("div");
  widget.id = "nexanor-chat-widget";
  widget.innerHTML = `
    <button class="nx-chat-launcher" id="nx-chat-open" type="button" aria-label="Open Nexanor Assist" aria-expanded="false">
      <span class="nx-chat-launcher-icon">${icons.message}</span><span class="nx-chat-launcher-label">Chat with us</span>
    </button>
    <section class="nx-chat-panel" id="nx-chat-panel" aria-label="Nexanor Assist" aria-hidden="true">
      <header class="nx-chat-header">
        <div class="nx-chat-avatar">${icons.spark}</div>
        <div class="nx-chat-heading"><strong>Nexanor Assist</strong><span><i></i> AI website assistant</span></div>
        <button class="nx-chat-close" id="nx-chat-close" type="button" aria-label="Close chat">${icons.close}</button>
      </header>
      <div class="nx-chat-intro"><strong>How can we help you move forward?</strong><p>Ask about our services, project process or how to get started.</p></div>
      <div class="nx-chat-messages" id="nx-chat-messages" aria-live="polite">
        <div class="nx-chat-message assistant"><div class="nx-chat-message-avatar">N</div><div class="nx-chat-bubble">Hello! I’m Nexanor Assist. What would you like to know about Nexanor Technologies?</div></div>
      </div>
      <div class="nx-chat-suggestions" id="nx-chat-suggestions">
        <button type="button" data-prompt="What services does Nexanor offer?">Explore services</button>
        <button type="button" data-prompt="How do I start a project with Nexanor?">Start a project</button>
      </div>
      <form class="nx-chat-form" id="nx-chat-form">
        <label class="nx-chat-sr-only" for="nx-chat-input">Your message</label>
        <input id="nx-chat-input" name="message" type="text" maxlength="1600" autocomplete="off" placeholder="Type your message…" required>
        <button type="submit" id="nx-chat-send" aria-label="Send message">${icons.send}</button>
      </form>
      <p class="nx-chat-disclaimer">AI-generated answers may be inaccurate. Do not share passwords or confidential information.</p>
    </section>`;
  document.body.appendChild(widget);

  const openButton = document.getElementById("nx-chat-open");
  const closeButton = document.getElementById("nx-chat-close");
  const panel = document.getElementById("nx-chat-panel");
  const form = document.getElementById("nx-chat-form");
  const input = document.getElementById("nx-chat-input");
  const sendButton = document.getElementById("nx-chat-send");
  const messagesBox = document.getElementById("nx-chat-messages");
  const suggestions = document.getElementById("nx-chat-suggestions");
  const conversation = [];
  let sending = false;

  function setOpen(open) {
    panel.classList.toggle("is-open", open);
    panel.setAttribute("aria-hidden", String(!open));
    openButton.setAttribute("aria-expanded", String(open));
    openButton.classList.toggle("is-active", open);
    if (open) window.setTimeout(() => input.focus(), 80);
  }

  function addMessage(role, text) {
    const row = document.createElement("div");
    row.className = `nx-chat-message ${role}`;
    if (role === "assistant") {
      const avatar = document.createElement("div");
      avatar.className = "nx-chat-message-avatar";
      avatar.textContent = "N";
      row.appendChild(avatar);
    }
    const bubble = document.createElement("div");
    bubble.className = "nx-chat-bubble";
    bubble.textContent = text;
    row.appendChild(bubble);
    messagesBox.appendChild(row);
    messagesBox.scrollTop = messagesBox.scrollHeight;
    return row;
  }

  async function sendMessage(message) {
    const content = String(message || "").trim();
    if (!content || sending) return;
    sending = true;
    suggestions.hidden = true;
    input.value = "";
    addMessage("user", content);
    conversation.push({ role: "user", content });
    const typing = addMessage("assistant", "Nexanor Assist is thinking…");
    typing.classList.add("is-typing");
    sendButton.disabled = true;
    input.disabled = true;

    try {
      const response = await fetch("/api/chat", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ messages: conversation.slice(-12) })
      });
      const data = await response.json().catch(() => ({}));
      typing.remove();
      if (!response.ok) throw new Error(data.error || "Nexanor Assist is temporarily unavailable.");
      const reply = String(data.reply || "I could not prepare a reply. Please try again.");
      conversation.push({ role: "assistant", content: reply });
      addMessage("assistant", reply);
    } catch (error) {
      typing.remove();
      addMessage("assistant", error.message || "I could not connect just now. Please use the Contact or Request a Quote page.");
    } finally {
      sending = false;
      sendButton.disabled = false;
      input.disabled = false;
      input.focus();
    }
  }

  openButton.addEventListener("click", () => setOpen(!panel.classList.contains("is-open")));
  closeButton.addEventListener("click", () => setOpen(false));
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    sendMessage(input.value);
  });
  suggestions.addEventListener("click", (event) => {
    const button = event.target.closest("[data-prompt]");
    if (button) sendMessage(button.dataset.prompt);
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && panel.classList.contains("is-open")) setOpen(false);
  });
})();
