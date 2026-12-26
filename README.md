# Nexanor Technologies — HTML / CSS / JavaScript + Supabase + Cloudflare

This is a rebuilt, flat-root website starter. **There is no PHP and no MySQL.** Every HTML page and supporting file is placed directly in this one project directory. There are no `assets`, `css`, `js`, `functions`, `supabase` or other nested folders.

## Technology stack

- Frontend: HTML5, CSS3 and vanilla JavaScript
- Styling: `styles.css`
- Website behaviour and page rendering: `app.js`
- Service information and editable indicative pricing: `services-data.js`
- Backend database and authentication: Supabase (PostgreSQL + Supabase Auth + Row Level Security)
- Server-side chatbot API: Cloudflare Pages Advanced Mode (`_worker.js`) + OpenAI Responses API
- Supabase browser connection: `supabase-config.js` and `supabase-client.js`
- Hosting and deployment: Cloudflare Pages
- Cloudflare configuration: `_headers`, `_redirects`, `wrangler.toml`

## Root-level structure

All paths below are root-level files. No page or file is nested in a folder.

### Website pages

There are **71 HTML page files**, preserving the public, customer and administrator page endpoints from the supplied starter while converting PHP routes to HTML:

- Public pages: `index.html`, `about.html`, `services.html`, `website-development.html`, `software-development.html`, `application-development.html`, `cybersecurity.html`, `ai-automation.html`, `ui-ux-design.html`, `it-consulting.html`, `pricing.html`, `request-quote.html`, `projects.html`, `project.html`, `our-process.html`, `technologies.html`, `careers.html`, `career.html`, `faq.html`, `contact.html`, `blog.html`, `post.html`, `privacy-policy.html`, `terms.html`, `cookies.html`, `refund-policy.html`, `404.html`.
- Customer pages: `register.html`, `login.html`, `forgot-password.html`, `reset-password.html`, `dashboard.html`, `profile.html`, `quotations.html`, `quotation.html`, `negotiation.html`, `invoices.html`, `invoice.html`, `payment.html`, `payments.html`, `customer-projects.html`, `customer-project.html`, `notifications.html`, `support.html`, `security.html`, `logout.html`.
- Administrator pages: `admin-login.html`, `admin.html`, `admin-customers.html`, `admin-customer.html`, `admin-services.html`, `admin-service-new.html`, `admin-service-edit.html`, `admin-pricing.html`, `admin-quotations.html`, `admin-quotation.html`, `admin-negotiations.html`, `admin-invoices.html`, `admin-payments.html`, `admin-projects.html`, `admin-portfolio.html`, `admin-blog.html`, `admin-careers.html`, `admin-messages.html`, `admin-support.html`, `admin-notifications.html`, `admin-settings.html`, `admin-team.html`, `admin-roles.html`, `admin-activity-logs.html`, `admin-analytics.html`.

### Frontend and brand files

`styles.css`, `app.js`, `chatbot.js`, `services-data.js`, `nexanor-logo.svg`, `robots.txt`, `sitemap.xml`.

### Supabase files

`supabase-config.js`, `supabase-client.js`, `supabase-schema.sql`, `supabase-seed.sql`, `supabase-storage.sql`.

### Cloudflare and setup files

`_worker.js`, `_headers`, `_redirects`, `wrangler.toml`, `.env.example`, `.dev.vars.example`, `.gitignore`, `README.md`, `CHATBOT-SETUP.md`.

## 1. Configure Supabase

1. Create a Supabase project.
2. Open the Supabase SQL Editor.
3. Run `supabase-schema.sql` first. It creates the PostgreSQL tables, signup profile trigger, helper function and Row Level Security policies.
4. Run `supabase-seed.sql` to add the seven service records and their suggested starting prices.
5. Optionally run `supabase-storage.sql` after the schema if you want a public media bucket for portfolio and website images.
6. Open `supabase-config.js` and replace `https://YOUR-PROJECT-REF.supabase.co` and `YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY` with the Project URL and anon/publishable key from Supabase Project Settings → API.
7. Never put the `service_role` key in a website JavaScript file. The anon/publishable key is designed for browser use only when Row Level Security is correctly enabled.
8. In Supabase Authentication settings, add your final live website URL and `https://YOUR-DOMAIN/reset-password.html` to the allowed redirect URLs.
9. Create your own user account through `register.html` and verify its email if email confirmation is enabled.
10. To grant the first administrator role, locate your user ID in Supabase Authentication → Users and run this SQL in the SQL Editor, replacing the UUID:

```sql
update public.profiles
set role = 'admin'
where id = 'REPLACE-WITH-YOUR-AUTH-USER-UUID';
```

Do not expose administrator access through a public registration form. Only trusted owners should receive the admin role.

## 2. Run locally

Because this uses browser JavaScript modules/CDN libraries and Supabase, serve the files from a local web server rather than opening the HTML file directly. For example, install the VS Code Live Server extension, open the project root and choose **Open with Live Server**. Every file remains in the root directory.

## 3. Deploy with Cloudflare Pages

1. Upload the project to a GitHub repository, keeping all files at the repository root.
2. In Cloudflare, open Workers & Pages → Create → Pages → Connect to Git.
3. Select the repository.
4. Use the root directory (`/`) as the project root and build output directory. There is no build command for this plain HTML/CSS/JavaScript version.
5. Deploy and attach your domain in Cloudflare Pages → Custom domains.
6. Replace the placeholder domain in `robots.txt` and `sitemap.xml` with your actual domain.
7. Test the site over HTTPS, check all page links and confirm the Supabase forms and sign-in work.

`_headers` supplies basic browser security headers and `_redirects` provides a few clean URL aliases. `wrangler.toml` identifies the Cloudflare Pages project settings. You do not need PHP hosting or a MySQL database.

## 4. The seven services and sample starting prices

The website currently uses these editable preliminary figures (kept consistent between `services-data.js` and `supabase-seed.sql`):

| Service | Indicative starting price |
|---|---:|
| Website Design & Development | ₦45,000+ |
| Software Development | ₦85,000+ |
| Application Development | ₦95,000+ |
| Cybersecurity Solutions | ₦55,000+ |
| AI & Business Automation | ₦75,000+ |
| UI/UX & Digital Product Design | ₦30,000+ |
| IT Consulting & Technology Solutions | ₦25,000+ |

These figures are preliminary planning values only, not verified market averages. Review them and set your actual prices before publishing. The same values appear in `services-data.js` and `supabase-seed.sql`; update both when you change the public starting prices. You can also edit the service records in Supabase.

Every service card links to `request-quote.html` with that service pre-selected. Customers can share their budget and details so the final scope and fee can be discussed.

## 5. What currently works and what still needs setup

- Responsive website navigation and page layouts.
- Seven service descriptions, indicative price cards and request-quote links.
- Quote enquiry form and contact form, once Supabase is configured.
- Supabase Auth signup, sign-in, sign-out, password reset and password update flows.
- Customer profile update and basic customer/admin portal data loading where the relevant tables and RLS policies allow it.
- Customer support ticket submission.
- Supabase table structure for quotes, quote discussions, projects, invoices, payments, notifications, support, portfolio, blog, careers, site settings and activity logs.
- Basic Cloudflare Pages deployment configuration.
- Floating Nexanor Assist chatbot interface on public marketing pages.
- Root-level Cloudflare Worker backend route at `/api/chat`; the AI key is read only on the server.

This is a functional starter, not a fully completed production CRM, CMS, invoicing system or payment platform. Some administrator pages currently provide the page layout and protected record listing but do not yet implement every create/edit/delete workflow. Quote negotiation messaging, invoice generation, project updates and full CMS management need further development and testing.

## 6. Payments and security

**Online payment collection is intentionally not enabled.** A browser-only website must never contain a Paystack secret key or Supabase service-role key. Before receiving online payments, add a secure server-side payment initialization and webhook verification endpoint (for example, a Cloudflare Worker configured with secrets), and only mark an invoice paid after the provider signature and transaction status are verified. The `payments` table is prepared for that future integration, but the presence of a payments page does not mean card or bank payments are currently enabled.

The current public quote/contact forms rely on Supabase RLS policies that allow inserts but not public reads. Before a public launch, add anti-spam protection such as Cloudflare Turnstile with server-side token verification/rate limiting, review the legal pages, configure backups, verify email delivery, and complete a security review. Do not store card numbers, CVV, PINs or banking passwords.

## 7. Important file responsibilities

- `index.html` and the other `.html` files: individual root-level page endpoints.
- `styles.css`: all visual design and responsive layouts, including the chatbot widget.
- `app.js`: shared website rendering, navigation, forms and portal interactions.
- `chatbot.js`: public chatbot interface; it sends messages to the same-origin `/api/chat` endpoint.
- `_worker.js`: server-side chatbot proxy and API routes. It forwards non-API page requests to Cloudflare Pages static assets.
- `services-data.js`: the seven service descriptions, feature lists and frontend starting prices.
- `supabase-config.js`: public project URL and public anon/publishable key placeholders.
- `supabase-client.js`: Supabase client initialization.
- `supabase-schema.sql`: database tables, signup trigger, access helper and RLS policies.
- `supabase-seed.sql`: initial service catalogue.
- `supabase-storage.sql`: optional public image bucket with admin-only uploads.
- `_headers`, `_redirects`, `wrangler.toml`: Cloudflare Pages configuration.
- `.dev.vars.example`: local Worker secret template. Copy it to `.dev.vars`; do not commit the real `.dev.vars` file.
- `.gitignore`: prevents local secrets and tool output from being committed.

Every website link to another local page uses a root filename such as `about.html` or `admin.html`. No local page path uses a nested directory.


## Brand refresh update
- Added a top announcement strip with customer Log in and Sign up links.
- Added online service photographs from Unsplash to service cards and individual service pages.
- Added show/hide password controls to password fields.
- Revised all seven indicative starting prices to remain at or below ₦95,000 (none exceeds the requested ₦150,000 ceiling).
- Increased use of blue, cyan, and tinted section backgrounds to avoid an overly white design.
- Replace placeholder company contact details and review all prices before launch.


## 8. Nexanor Assist chatbot backend

The public site includes a floating chatbot named **Nexanor Assist**. Its interface is in `chatbot.js`; its API is implemented by the root-level `_worker.js`. The Worker calls the OpenAI Responses API from the server, so the OpenAI API key is never sent to the browser.

To activate it:

1. Create an OpenAI API key in the OpenAI Platform. API usage is billed separately from a ChatGPT subscription.
2. In the Cloudflare Pages project, open **Settings → Variables and Secrets** and add `OPENAI_API_KEY` as an encrypted secret. Set `OPENAI_MODEL` as a normal variable if you want to override the default model (`gpt-6.3-astra`).
3. Redeploy the Pages project. Check `https://YOUR-DOMAIN/api/health`; it should return `assistantConfigured: true`.
4. Open the public website, open the “Chat with us” widget and send a test message.

For local Worker testing, copy `.dev.vars.example` to `.dev.vars`, put your real key in `.dev.vars`, and run `npx wrangler pages dev .`. `.dev.vars` is ignored by `.gitignore`; do not upload it to GitHub. Opening `index.html` directly or using a static-only Live Server will display the site but will not run the chatbot backend.

The Worker validates message roles and lengths, applies a basic per-isolate request limit, rejects cross-origin browser requests, does not ask for or store sensitive credentials, and uses `store: false` for the OpenAI Responses API request. The in-memory rate limit is only a best-effort guard; add a Cloudflare rate-limiting rule for `/api/chat` before a public launch. Chat history is held in the visitor's browser memory for the active page session and is not written to the Supabase database.

The chatbot is not operational until the Cloudflare secret is configured and the deployed Worker is running. The rest of the website can still be previewed without an OpenAI key.

## 9. Flat-root project layout

All website pages, scripts, stylesheets, SQL files, logo assets, Cloudflare configuration and backend files are placed directly in the repository root. There are no `assets/`, `css/`, `js/`, `functions/`, `backend/` or `src/` directories. The `_worker.js` file uses Cloudflare Pages Advanced Mode, which supports a root-level Worker instead of a nested `functions/` directory.


## Visual update
The site now uses a dark navy visual system. Service illustrations are local SVG files in the repository root, so they do not depend on third-party image hosts. Replace them with approved brand photography whenever available.

## Enterprise customer workspace upgrade

The customer portal now has a responsive premium dark client workspace with project overview and detail pages, project conversations, quotations, invoice/payment history, private file centre, support tickets, notifications, profile and security screens.

### Required Supabase setup for the upgraded portal

1. Run `supabase-schema.sql` in the Supabase SQL Editor if you have not already installed the base schema.
2. Run `supabase-portal-enterprise.sql` after the base schema. This creates project milestones, project messages, customer file metadata and a private Storage bucket with owner/admin access policies.
3. Set the Supabase project URL and anon/publishable key in `supabase-config.js`. Never use a service-role key in browser code.
4. In Supabase Authentication → URL Configuration, add the deployed website URL and the password-reset redirect URL (for example, `https://YOUR-DOMAIN/reset-password.html`) to the allowed redirect URLs.
5. Create customer accounts through the registration page. Promote only a trusted account to administrator in the SQL Editor, replacing the email below with the actual admin login email:

   ```sql
   update public.profiles
   set role = 'admin'
   where id = (select id from auth.users where email = 'YOUR-ADMIN-LOGIN-EMAIL');
   ```

   A Nexanor administrator can then create projects, assign them to the correct customer profile, add milestones, issue invoices, share files and reply to conversations from the admin workspace.
6. Uploading and downloading files uses the private `nexanor-client-files` bucket and signed download URLs. The SQL migration must be applied first.

### Features requiring additional setup or further implementation

- **Online payments:** invoice and payment history are displayed, but checkout is intentionally not activated. Integrate a payment provider such as Paystack or Flutterwave through server-side payment creation and webhook verification before showing a live Pay button.
- **Email and push alerts:** in-app notifications are displayed. Configure an email provider and/or push notification service for delivery outside the portal.
- **Real-time messaging:** messages are persisted in Supabase and can be refreshed; configure Supabase Realtime subscriptions if instant delivery is required.
- **Admin project authoring:** the existing admin project list is retained. Project creation, milestone management and staff-side conversation tools need to be completed in the admin workspace before staff can manage these records entirely from the browser.
- **File policy:** the migration allows customers to upload into their own UUID folder and only see files associated with their own projects. Admins can manage all project files.

The portal does not create fake project records, invoices, milestones, messages or payments. Empty states are shown until real records are added.

### Administrator workflows added for client operations

- **Admin → Projects:** create a project against a registered customer, add milestones, and upload/share a private project file.
- **Admin → Project Messages:** send replies in a customer's project conversation.
- **Admin → Invoices:** issue an invoice that appears in the customer's billing centre. This does not process a payment.
- **Admin → Support:** inspect a selected ticket conversation and send a reply. Customers can continue the thread from their Support Centre.

These administrator screens require an authenticated account whose `profiles.role` is `admin`. Assign that role only to trusted staff using the Supabase SQL Editor; customers cannot promote themselves.

## December visual refinements
- Replaced the seven service-card/detail illustrations with locally bundled, generated photographic visuals: office collaboration, software teamwork, mobile-app use, cybersecurity operations, AI robotics, UI/UX design, and technology consulting.
- Updated service starting-price labels and pricing cards with high-contrast gold styling for visibility on the light service-card surfaces.
- Added a floating quick-contact rail on the Contact page for WhatsApp, Instagram, YouTube, email/Gmail, and direct phone calling. The links use the configured Nexanor contact destinations.
