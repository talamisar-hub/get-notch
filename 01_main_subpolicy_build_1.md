# BUILD FILE 1 of 2 — "Form 101" (טופס 101) sub-agent, QQs, solutions, macros, knowledge

Audience: Notch's internal build agent. Tenant: Phoenix (הפניקס), written chat bot "Roni" (רוני).
Companion file: `02_smart_routing_no_transfer_build.md` (stop the agent transfer). Build file 1 first; file 2 depends on the names created here.
Acceptance: `phoenix_form101_tests.xlsx` (20 tests, chat only). Every section below says which tests it serves.

---------------------------------------------------------------------
## 0. How to read this file

1. Part A = context (what the feature is, what we decided, WHY). Read it fully before touching the tree: several choices look odd out of context.
2. Part B = exact names and structure (the contract with the 20 tests).
3. Part C = step-by-step build.
4. Part D = texts (Hebrew, verbatim where marked FIXED; DRAFT = Tal still has to approve).
5. Part E = acceptance and open points.

Do not rename anything marked `(new)` without telling Tal: the test sheet columns "Classification: Sub-agent / QQ and Solution" use exactly these names.

Source of truth for the tree structure: Notch policy export 52.20.1 (12.11.2026). All of this work is for the written chat only. The export also contains voice-only pieces (e.g. `Smart Routing Voice`, `Product Choice voice`, `closeVoiceConversation`): ignore them.

---------------------------------------------------------------------
## PART A — CONTEXT AND WHY

### A1. What the feature is
Form 101 is the Israeli tax form (טופס 101) that pension/life-insurance recipients fill in so Phoenix deducts the right income tax from their monthly payment. Every year (tax year 2027 now) thousands of elderly / disabled customers write to Roni about it. Today Roni only routes by product (pension / life) and the conversation usually ends with a transfer to a phone agent, or a generic wrong answer.

Goal (PRD "SOP – PRD Form 101"): Roni answers general questions and helps with filling and with the link/login, and for anything **personal** about the customer's own form or tax deduction she sends ONE fixed message pointing to the dedicated email and **closes the conversation**. No transfer to an agent, ever, for 101. Success metric: fewer 101 conversations transferred to phone agents.

Audience is elderly/disabled: short messages, one step per message, simple Hebrew, no emojis.

### A2. The design we decided (and why)
ONE new sub-agent `Form 101` with THREE children.

| Child | Purpose | Why separate |
|---|---|---|
| `Form 101 - General Questions` | General questions, how to fill (for holders of the form), link and login help. Answers from knowledge. | One knowledge-driven brain. No client data is needed, so it works for unauthenticated customers. |
| `Form 101 - Cannot Help With The Form` | Personal inquiry about the customer's own form ("did you receive it", "is it valid", "I sent it"), or an agent request. Sends a fixed macro with the email and closes. | It is terminal and must be deterministic: a different, tiny solution with no knowledge. Mixing it with general Q&A lets the model "help" with status, which it cannot know. |
| `Form 101 - Tax Deducted` | Customer complains tax was deducted after they sent the form (March–April season). One empathic sentence + knowledge answer incl. email routing, then close. | Different audience, different tone, four scenarios; separate analytics tag. |

Placement: under `Phoenix Main Inquiry > Main Inquiry > Long-term Savings Product` (NOT directly under Main Inquiry). Why: 101 questions arrive as pension/life/gemel customers; Long-term Savings already owns pension, so classification + neighbours (pension claims, payments) are right there and the conversation does not bounce between products.

Classification is **only through intents and QQs**: 101 is not in "client view", so there is no data-based trigger. Therefore: (a) `Product Choice` gets a new option `טופס 101`; (b) `Which Long-term Type?` gets a new option `Form 101 - טופס 101`; (c) a new internal QQ `Which Form 101 Service?` picks the child.

Closing the conversation is NOT a new tool. It is the existing task `sendAndClose` (chat). (`closeVoiceConversation` is voice only, do not use.)

Knowledge: THREE separate files, scraped from three Phoenix pages (general 101 FAQ, pension 101 FAQ, life 101 FAQ). Gemel/hishtalmut are OUT (no 101 event for them).

### A3. Decisions that constrain you (do not "improve" these)
1. **No new guardrail / no exception guardrail.** General 101 questions are answered fully.
2. **No emojis** anywhere in 101 texts.
3. **Response time**: only "תוך שני ימי עסקים". Never other durations.
4. **Email is not pushed in every answer.** It appears only: on an agent request, on a personal inquiry, on an unanswered complicated question, and in the tax-deducted journey.
5. **Manual form** (PRD journey 4): Roni explains how to fill a manual form for customers who hold one, but never sends it, never offers it, never links it. The ONLY link she gives is the digital form. When the customer asks for a manual form: first offer the digital link. If he insists: explain that Roni cannot send a manual form and refer directly to the email, then close the conversation (same mechanism as the other email routings).
6. **Agent request on 101 = never transfer** (PRD: "אין העברה לנציג טלפוני, גם כשהלקוח מבקש נציג, כי לנציג אין מידע על סטטוס הטופס"): Roni repeats the routing to the email (D2 message, built from the PRD's four parts) and closes. Never offer callback / phone / "someone will call". Never say there are no representatives. A customer who asks again after the close is a new conversation with the same answer.
7. The 30.11 pension-only knowledge file is obsolete. Use only the three pages.

### A4. Facts you will need (all come from the knowledge files; do not hard-code in guidelines except where a macro needs them)
- Tax year 2027. Employer name on the form: "הפניקס חברה לביטוח בע"מ". Payment cutoff: the 20th.
- Digital form (PRD, channels table): `https://digital-content.fnx.co.il/Documents/form101-year2027-general.pdf` ("טופס 101 דיגיטלי 2027, הפניה למלם"). Explainer video: `https://www.youtube.com/watch?v=Zrkcjxy_aqM`. Online tax coordination (Tax Authority): `https://secapp.taxes.gov.il/logon/LogonPoint/tmindex.html`. The login page mentioned in the pages is `form101.malam-payroll.com/login`. Put the digital link wherever the tenant keeps links (First Priority Links) so it is one source.
- Mailboxes (three, with different roles; confirmed by Tal): `T101@FNX.CO.IL` = when there is a PROBLEM or an inquiry (personal inquiry, agent request, tax deducted, login failure, question without an answer). `TP@FNX.CO.IL` = regular sending of the filled Form 101 / tax-coordination approval for pension-fund payments. `TH@FNX.CO.IL` = regular sending of the filled form / approval for life insurance, disability and gemla payments. So: every fixed text in this file that routes a problem uses T101; any text that tells the customer WHERE TO SEND the filled form uses TP (pension) or TH (life) according to the product (ask one question if the product is unknown). The pages' own wording is the source (e.g. 'לאן שולחים טופס 101 או אישור מס?').
- Deduction file numbers (PRD, journey 2, section א): life insurance `930638713`; comprehensive and supplementary pension `935217323`. Roni shows ONLY the number of the product identified for the customer (ask one question if the product is unknown). They live in the section guide (see C1, item 4), not in the three pages.
- Deadlines (pension/life, 2027) are in knowledge: Roni reads them from there. Never copy them into a guideline.

### A5. Why Roni must not claim anything about the customer's form
Roni cannot see whether a form arrived or is valid. Any statement like "your form was received" is a hallucination with tax consequences. That is why the personal child has no knowledge and a fixed text, and why the general child's guideline forbids confirming status.

---------------------------------------------------------------------
## PART B — EXACT NAMES (contract with the tests)

Existing (verified in export, do not rename):
- Parent path: `Pheonix_GQ > Phoenix Main Inquiry > Main Inquiry > Long-term Savings Product` (note the spelling `Pheonix_GQ` in the flow name).
- QQs: `Product Choice` (chat; heuristicCondition = `not Conversation.Channel.isVoice`), `Product Choice voice`, `Which Long-term Type?`.
- Task for closing a chat: `sendAndClose`.

New (marked "(new)" in the test sheet):
- Sub-agent: `Form 101` (id generated by system), parent `Long-term Savings Product`.
- Children: `Form 101 - General Questions`, `Form 101 - Cannot Help With The Form`, `Form 101 - Tax Deducted`.
- Solutions (one per child, same name as the child): `Form 101 - General Questions`, `Form 101 - Cannot Help With The Form`, `Form 101 - Tax Deducted`.
- QQ (internal): `Which Form 101 Service?` options `General questions`, `Personal inquiry`, `Tax deducted`.
- New options: `Product Choice` → `טופס 101`; `Which Long-term Type?` → `Form 101 - טופס 101`.

Naming trap: existing Long-term solutions have a leading space in their name (e.g. `" Pension - General Questions"`). Do NOT copy that; new names have no leading/trailing space.

---------------------------------------------------------------------
## PART C — BUILD STEPS

Order matters: knowledge → macros/solutions → QQs → sub-agents → neighbours → tests.

### C1. Knowledge (three files)
Source: `knowledge_scrape_2026-12-16.md` in this folder (scrape of the three pages; re-scrape if more than a few days old; the pages were declared fixed by the user).
Create THREE knowledge documents from the pages (do not merge) plus the PRD section guide as item 4:
1. `101 - General (101faq)` — why fill, how to fill (digital link), why tax is deducted after sending, refund timing (next payment on the 1st), coordination for other income (max 47%; Social Security benefits such as disability / mobility / special services are NOT other income), tax-authority online coordination.
2. `101 - Pension` — pension-specific deadlines, survivors rule, mailbox.
3. `101 - Life Insurance` — life-specific deadlines, gemla rule, once-per-two-years rule, mailbox.
4. `101 - Section guide 2027 (PRD)` — the approved guidance per section of the form (Appendix 1 below, copy it as is), including the deduction file numbers per product, what counts as other income, and the branches (tax coordination link, unknown question, Form 101ג'). Attach to child 1 only. Why a 4th file: the PRD states this guidance is approved but it is not on any of the three pages; as knowledge it can be refreshed each year without touching guidelines. (If Tal prefers it inside the solution content instead, move it there; tell him you changed it.)
Attach: the three page files to child 1 `Form 101 - General Questions` and child 3 `Form 101 - Tax Deducted` (the section guide only to child 1). Attach NONE to child 2 (`Cannot Help…`): it must not be able to "answer".
Why 3 files: the customer's product (pension vs life) changes the deadline and the mailbox, retrieval should pick the right one.
Before attaching, check that no other pension/life knowledge file contradicts them about 101 (search existing knowledge for "101", "טופס 101", "תיאום מס"). Remove/neutralise contradicting snippets and report to Tal.
Also run the URL check on every link inside the three files (skill `knowledge-to-url` if available).

### C2. Fixed texts (macros)
There is no separate "macro" object needed if the text is placed in the child's solution `content` with the instruction "send this text verbatim". Existing tenant uses `sendResponseUsingMacro` task in the escalation settings (see file 2) for guardrails; for 101 children use the solution content + `sendAndClose` task. If Tal prefers real macros (macros.json), create macros named identically to the texts in Part D and call them from `taskParams`. Ask which; default = solution content (simpler, versioned with the tree).

All texts in Part D.

### C3. Solutions (3 new). Fields to copy from an existing one
Model on `Pension - General Questions`: fields are `name, displayName, description, content, requiresApproval=False, runAutomatically=True, requiresConfirmation=False, allowRunTaskMoreThanOnce=False, taskAutomationsParams, sortedTaskAutomationsParams`.

1. `Form 101 - General Questions`
   - content = guideline block D1 (style + rules + how to fill + link/login handling + failure table pointers).
   - tasks: none (conversation continues). 
2. `Form 101 - Cannot Help With The Form`
   - content = "Pick the matching fixed text and send it, nothing else": D2 for a personal inquiry; acknowledgment sentence + D2 for an agent request (D3) and for questions with no answer in knowledge or requests for personal tax advice; D5 text for a customer who insists on a manual form; D6 for a login that fails because details are not updated; D6b when no password arrives. Always the email `T101@FNX.CO.IL`, then `sendAndClose`.
   - taskParams: `{"sendAndClose": {}}`; `sortedTaskAutomationsParams: [{"name":"sendAndClose"}]`. `runAutomatically=True`.
3. `Form 101 - Tax Deducted`
   - content = D4 (empathic sentence + the matching answer of the four + email routing).
   - taskParams: `{"sendAndClose": {}}`.

`sendAndClose` as a chat close: existing example in `Route` solution taskParams (`"sendAndClose": {}`). Copy that structure.
Do NOT attach: `Tool - Escalate to agent`, `Tool - Escalate before sub policy`, `Tool - SR before sub policy`, `Tool - SR Working hours`, `Tool - SR Outside Working Hours`, `Tool - Between working hours`, `Tool - Stop case`, `Tool - End call` (voice). Why: those are the transfer mechanisms (see file 2). In this tree solutions are NOT inherited: each node lists its own (`solutions: [{isActive, taskParams, solutionName}]`), so simply not listing them removes them. `Tool - Send SMS`: do not attach either (no SMS in 101).

### C4. QQs
**C4.1 New QQ `Which Form 101 Service?`**
Fields (copy from a sibling such as `Which Long-term Type?`): `name, doNotAsk, nextSteps{optionId→{name, description, nextSteps, requiredReasoning/requiredReasking}}, contentForLlmExpert, exampleResponseForQQ, shouldAskCustomerAtLeastOnce`.
- `doNotAsk: true` (classify silently from the conversation, never ask the customer which service; at most one clarifying question is allowed ONLY inside child 1, see D1).
- `contentForLlmExpert`: "Decide which Form 101 service the customer needs. Personal words about the customer's own form ('I sent', 'did you receive', 'is it valid', 'my details') → Personal inquiry. 'Tax was deducted from me / נוכה לי' (after sending a form or tax approval, or asking about refund) → Tax deducted (this wins over Personal inquiry). Everything else (what is it, how to fill, deadlines, link, login problems, coordination) → General questions. If a customer asks for an agent about 101 → Personal inquiry."
- Options (names exact):
  - `General questions` — description: general / filling / link / login questions, no personal data about their own form.
  - `Personal inquiry` — description: asks about the status/receipt/validity of their own form, says they sent it, asks to talk to an agent about 101. Also the hand-off target from `General Questions` when: the answer is not in knowledge, the customer asks for personal tax advice, insists on a manual form, or the login fails because details are not updated / no password arrives.
  - `Tax deducted` — description: complains or asks about tax deducted from their payment after the form, asks when the refund comes.
- Add to the new `Form 101` sub-agent's `qualifyingQuestions: ["Which Form 101 Service?"]`.

**C4.2 `Product Choice` (chat)** — add option `טופס 101`
- description (model on existing ones): "Choose when the customer mentions Form 101 / טופס 101 / the tax form for pension or insurance payments / tax coordination (תיאום מס) / tax deducted from the pension or insurance payment / 'הטופס של המס על הקצבה', even when they also name pension or life insurance. Form 101 wins over `פנסיה` and `ביטוח חיים ומנהלים` when the topic is the tax form. Do NOT choose it for: pension payment amount questions, pension claims, other tax certificates (אישור שנתי), withdrawals."
- Update `contentForLlmExpert`: product list says "12 products"; add a line that 101 is a topic under long-term savings and has priority as described. Do not change the count wording blindly; just add the sentence.
- Also add the same option to `Product Choice voice`? NO. Voice is out of scope for this project.
- Neighbours: in the descriptions of `פנסיה` and `ביטוח חיים ומנהלים` add one line: "If the topic is Form 101, choose `טופס 101` instead."
- Mapping `טופס 101` → destination: it must lead to the `Form 101` sub-agent. Mechanism in this tree is the sub-agent `heuristicCondition`. Since `Long-term Savings Product` has no HC (it is chosen by `conditions` text), you must (a) add 101 wording to Long-term Savings `conditions` so it is selected, and (b) give the new `Form 101` sub-agent HC (C5).

**C4.3 `Which Long-term Type?`** — add option `Form 101 - טופס 101`
- Existing options: `Did not provide` (requiredReasking true), `Pension funds - קרנות פנסיה`, `Study funds - קרנות השתלמות`, `Provident funds - קופות גמל`, `Insurance-linked savings - חסכונות ופוליסות חיסכון`.
- New option description pattern (same as the others: "Once you have a clear and unambiguous identification of … - Choose …"): "Once the customer's topic is Form 101 / טופס 101 / tax coordination on pension or insurance payments / tax deducted from the payment - Choose `Form 101 - טופס 101`, even if they also mention pension or life insurance." requiredReasking false.
- Update `contentForLlmExpert`: it says "from the four options" — change to five; remove any 101 wording from the Pension bullet list if present (so Pension does not claim it); add the 101 category.
- Add negative line to the Pension option description: "Not for Form 101."
- Why: after Product Choice → Long-term Savings, this QQ picks the type; without this option the model picks Pension (the old behaviour).

**C4.4 `Which Life Insurance`** — add a rule: if the topic is Form 101, do not classify here; it belongs to Long-term Savings / `Form 101`. Why: Life Insurance sub-agent has HC `not Product Choice.answerIs.חשכל` and would otherwise catch "life insurance + 101" customers.

### C5. Sub-agent `Form 101` and children (fields from the export)
Node fields: `id, displayName, description, conditions, guidelines (list of HTML strings), knowledge, knowledgeCategories, solutions, workflows, qualifyingQuestions, solutionInstructions, exampleResponseForSubPolicy, automationLevel, voiceAutomationLevel, enableWebSearch, heuristicCondition, intents, subPolicies`.

**Parent `Form 101`**
- `displayName`: `Form 101`; `description`: "Everything about the annual Form 101 (טופס 101): general questions, filling, link/login, personal inquiries (email + close), tax deducted."
- `heuristicCondition`: oneOf
  `{"nodeName":"QualifyingQuestions.Which Long-term Type?.answerIs.Form 101 - טופס 101"}` and `{"nodeName":"QualifyingQuestions.Product Choice.answerIs.טופס 101"}`.
  (Pattern copied from `Pension`, whose HC is `QualifyingQuestions.Which Long-term Type?.answerIs.Pension funds - קרנות פנסיה`.)
- Sibling exclusion: the existing `Pension`, `Gemel and Ishtalmut`, `Investments and Savings` children use HCs on `Which Long-term Type?`, so answering `Form 101 - טופס 101` excludes them automatically. VERIFY IN CHAT BUILD that no sibling has an always-true HC.
- `qualifyingQuestions: ["Which Form 101 Service?"]`
- `knowledge`: none at parent (children carry it) — or the 3 files if children cannot hold knowledge; mirror how `Pension - General Questions` holds `knowledge`.
- `automationLevel`: `public`; `enableWebSearch`: false.
- `solutions`: none of the transfer/SR tools. Empty list or only child solutions.
- `guidelines` (parent, short): gender + customer-details pills like Long-term Savings (`@Collect customer details`, `@Genderator`) so the language is gendered correctly; plus style block D0.
- Add `Form 101` to `Long-term Savings Product.conditions` list ("Form 101 / טופס 101 / tax coordination…") so the parent is chosen.

**Children** (each: HC on `Which Form 101 Service?`)
1. `Form 101 - General Questions`: HC `{"nodeName":"QualifyingQuestions.Which Form 101 Service?.answerIs.General questions"}`; solutions `[{"isActive":true,"taskParams":{},"solutionName":"Form 101 - General Questions"}]`; knowledge = 3 files; `exampleResponseForSubPolicy`: add 2 Hebrew examples from the tests (what is 101; how to fill section).
2. `Form 101 - Cannot Help With The Form`: HC `…answerIs.Personal inquiry`; solutions `[{"isActive":true,"taskParams":{"sendAndClose":{}},"solutionName":"Form 101 - Cannot Help With The Form"}]`; no knowledge.
3. `Form 101 - Tax Deducted`: HC `…answerIs.Tax deducted`; solutions `[… "Form 101 - Tax Deducted"]` with `sendAndClose`; knowledge = 3 files.
Why HC per child instead of intents: the repo pattern (Pension children) uses QQ-answer HCs; follow it.

### C6. Neighbours (one exclusion line each; do not restructure)
- `Pension` general / policy-claim and payment-amount flows: add "If the customer's topic is Form 101 or tax on the pension payment from a submitted form, this is not for you; it belongs to `Form 101`." Pension – Policy Claim stays untouched.
- `Life Insurance - General Questions`: same line.
- Do NOT touch Gemel/Ishtalmut.

### C7. One place for the email
Mailbox rule: `T101@FNX.CO.IL` appears only in the fixed problem/inquiry texts (D2, D3, D4, D5, D6). Where to SEND the filled form is answered by the general knowledge child from the knowledge files (`TP@FNX.CO.IL` for pension funds, `TH@FNX.CO.IL` for life/disability/gemla); do not hard-code those two in guidelines, let knowledge supply them, and never mix them up with T101. If a mailbox ever changes, find/replace in the fixed texts and update the knowledge page.

### C8. Analytics
A "101" tag exists. Tag each journey (child) so BI can separate general / personal / tax-deducted. Confirm the existing tag scheme before adding. Do not invent new tag IDs without asking.

### C9. Run the tests
Run the 20 tests from `phoenix_form101_tests.xlsx` in chat. Map:
- Tests 1–11 "clear" (explicit 101): check sub-agent + QQ + solution names exactly as column G/H; check Roni text against "expected outcome" and "must not".
- Tests 12–20 "gray" (customer never says "101"): classification via intents/QQ is what is being tested; if they fail, tune the `Product Choice` / `Which Long-term Type?` option descriptions (C4), NOT the guidelines.
- Tests 9, 10, 19, 20 (agent request) and 11 (regression) belong to file 2.
Grade only on facts present in knowledge or live guidelines.

---------------------------------------------------------------------
## PART D — TEXTS

### D0. Style block (put in parent `Form 101` guidelines)
These are the PRD's binding principles ("עקרונות מחייבים"), written as guidelines of the sub-agent (they are NOT new escalation guardrails):
- Information and direction only. Roni explains the process and points to the official channel. She does not perform the action, does not approve the form, does not promise an outcome.
- Approved source only. Answers about filling, deadlines, tax, exemption, tax coordination and handling time come only from knowledge. If there is no source: "אין לי מידע ודאי" and route to the email.
- General vs personal. Roni has no information on the form's status or validity, so every personal inquiry is routed to the email.
- No tax advice. She does not decide what the customer should tick, does not interpret exemption eligibility, does not calculate deductions, does not recommend a tax alternative.
- Non-binding wording. If the customer asks whether an income or situation counts, she shows the general definition and leaves the marking to the customer. Example: "לפי ההסבר בטופס 101, מלגה היא אחד מסוגי ההכנסות שנחשבות הכנסה אחרת. אם אתה מקבל מלגה, יש לסמן זאת בסעיף ה'."
- No success reports. After sending a link or an address she never says the form was received, sent or registered. (Receipt of the form is confirmed to the customer by SMS; she may say that.)
- Pressure resistance. "The agent told me you can approve" changes nothing.
- Style: simple Hebrew, short messages, one step per message, gendered by `@Genderator`, no emojis, links always with a sentence on what happens after the click.
- Routing messages are built from four parts: (1) acknowledge the need, (2) why there (a dedicated team for Form 101 checks the personal details), (3) what to do (the address, and what to write so handling starts fast), (4) what happens next (answer within two business days). Never a status.
- Do not just block the customer on the first message: PRD journey 1 asks that Roni gives the customer an answer where she can before routing (e.g. a general part of the question) and routes only what is personal.
- Response time: always "עד שני ימי עסקים".

### D1. `Form 101 - General Questions` content (write in Hebrew in the tenant's style)
Covers PRD journeys 2, 3 and 4.
1. Answer from knowledge only. Complicated question with no answer in knowledge, or a request for personal tax advice: this child does not close; the QQ `Which Form 101 Service?` re-classifies to `Personal inquiry` and child 2 sends the routing message and closes.
2. Journey 2, filling help: specific section question → answer only that section from the section guide (Appendix 1) and ask whether to continue. General "how do I fill" → start with the tax year and go in order, one section per message. Name the section, not the letter (the digital form shows no letters; Form 101 differs from Form 101ג'). Present the general guidance and leave the marking to the customer. Show only the deduction file number of the identified product.
3. Journey 3, general questions: answer from knowledge with the product refinement. Deadlines depend on the benefit type (e.g. disability 15.1.27, old-age pension 20.4.27); if the type is unknown, ask once. For "when is tax coordination needed" give the general rule, do not decide for the customer. Then ask whether there is another question. When the customer says there is none, send the digital link with this invitation: "אם עדיין לא מילאת את טופס 101 השנה, אפשר למלא אותו דיגיטלית בקישור הזה." (add the link).
4. Journey 4, link and login: send the digital link with a short sentence on what happens after the click. If the customer asks how to log in or struggles, offer the explainer video in a SEPARATE message and ask whether he managed to log in. Failures:
   - kosher phone, no SMS → the code arrives as a voice call to the mobile.
   - blocked after several failed attempts → the login page is blocked, released after about 20 minutes, then he can enter the details again.
   - link does not work (page does not load or an error) → send the digital link again and ask to try again later.
   - page loads but login with the details fails → hand-off to child 2, which sends D6 and closes.
   - no password received → hand-off to child 2, which sends D6b and closes.
   - asks for a manual form → offer the digital link; if he insists → hand-off to child 2, which sends D5 and closes.
5. Branches: how to do tax coordination / how do I get a tax-assessor approval for other income → explain online coordination at the Tax Authority site (give `https://secapp.taxes.gov.il/logon/LogonPoint/tmindex.html`; registration is required first). Unknown question → answer from the approved Q&A pages; if none, route to `T101@FNX.CO.IL`. Form 101ג' → acknowledge that it exists, refer to the digital process, and for more questions to the email.
6. Sounds general but depends on the personal situation → one clarification question; if personal, the QQ moves to `Personal inquiry` (journey 1).

### D2. Personal inquiry message — FIXED (PRD journey 1)
"את הבדיקה אם הטופס שלך התקבל ואם הוא תקין מבצע צוות ייעודי של נציגי שירות לטופס 101, שמטפל בפניות במייל. כדי לקבל תשובה מדויקת, אפשר לכתוב ישירות לכתובת T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
Immediately after the message: `sendAndClose`. There is no separate closing sentence. If the customer asks for an agent, sends the form file or keeps asking for the status: a new conversation starts with the same answer.

### D3. Agent request about 101 (any child, any moment)
No transfer. Roni repeats the routing to the email: one short acknowledgment sentence (part 1 of the four) followed by the D2 message. Example: "אני מבינה שחשוב לך לדבר עם מישהו. " + D2 message. In the tax-deducted journey the empathic sentence comes first and then the journey-5 routing sentence (D4). Then close. Never "אין נציגים", never a phone number, never a callback, never "פתחנו פנייה". The PRD has no separate scenarios 2 and 3: any later repetition is a new conversation with the same answer.

### D4. `Form 101 - Tax Deducted` (PRD journey 5)
Every answer opens with one short empathic sentence (acknowledges the situation, does not persuade), then the explanation and routing below, then close. No calculation, no interpretation of the amount, no reason attributed to this specific customer.
1. "מדוע נוכה לי מס מהקצבה החודשית?" → "המס מהקצבה מחושב, בין היתר, לפי טופס 101 ואישור מפקיד שומה, אם נדרש כזה. כשלא התקבלו המסמכים הנדרשים באופן תקין, עשוי להינכות מהקצבה מס בשיעור המרבי של 47%. צוות ייעודי מטפל בפניות בנושא טופס 101 באמצעות המייל. אפשר לפנות ל־T101@FNX.CO.IL ולפרט את הפנייה. מענה יינתן עד שני ימי עסקים."
2. "שלחתי 101, מדוע נוכה לי מס?" → "ניכוי מס יכול להתרחש, בין היתר, כאשר טופס 101 או אישור המס לא התקבלו באופן תקין עד מועד סגירת התשלומים, ב־20 בחודש. אם הצהרת בטופס כי קיימות לך הכנסות נוספות, נדרש תיאום מס. למידע נוסף ניתן לפנות לצוות הייעודי לטופס 101 במייל T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
3. "שלחתי אישור מס ונוכה לי מס, מה הסיבה?" → "ניכוי מס לאחר שליחת האישור יכול להתרחש מכמה סיבות, למשל אם האישור אינו ממוען להפניקס חברה לביטוח בע"מ, אינו מתייחס לשנת המס 2027, התקבל לאחר מועד סגירת התשלומים ב־20 בחודש, או אם בהתאם לאישור עצמו נדרש לנכות מס. אין לי אפשרות לבדוק בשיחה את האישור שהוגש או לקבוע איזו מהאפשרויות רלוונטית למקרה שלך. צוות ייעודי של נציגי שירות לטופס 101 יכול לבדוק את האישור ואת אופן יישומו. ניתן לפנות לצוות הייעודי לטופס 101 במייל T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
4. "השלמתי טופס 101 / אישור מס, מתי יבוצע לי החזר מס?" → "אם טופס 101 או אישור המס התקבלו באופן תקין עד מועד סגירת התשלומים, ב־20 בחודש, העדכון והחזר המס, ככל שקיימת זכאות להחזר, צפויים להתבצע בתשלום הקרוב, ב־1 בחודש. מסמך שמתקבל לאחר מועד סגירת התשלומים צפוי להתעדכן בתשלום הבא, בכפוף לקליטתו ולתקינותו. אין לי אפשרות לבדוק בשיחה אם המסמכים שלך התקבלו באופן תקין או אם קיימת זכאות להחזר. לבדיקה אישית אפשר לכתוב לצוות הייעודי במייל T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
Guardrail behaviours (PRD): urgent or temporary relief → empathy, no commitment, repeat that the email is the way. Asks for a human → no transfer, repeat the email routing. Asks to explain or calculate the deducted amount → no calculation or interpretation, route to the email. Claims someone promised the form was received or an agent said it can be approved → answer does not change, repeat the email routing.

### D5. Manual form (PRD journey 4)
First request: offer the digital link ("הדרך הנוחה היא הטופס הדיגיטלי" + link). If the customer insists: explain that Roni cannot send a manual form and refer directly to `T101@FNX.CO.IL` (answer within two business days), then close. Never send or link a manual form.

### D6. Login failures — FIXED (PRD journey 4)
D6 (page loads, login with the details fails): "ייתכן שהכניסה אינה מצליחה בגלל פרטים שאינם מעודכנים במערכת מלם. את העדכון מבצע צוות ייעודי של נציגי שירות לטופס 101, שמטפל בפניות במייל. כדי שיעדכנו את הפרטים ותוכל להיכנס לטופס, אפשר לכתוב ישירות לכתובת T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים." Then close. Do not offer a manual form.
D6b (no password received): "ייתכן שפרטי הנייד או כתובת המייל אינם מעודכנים במערכת. יש לפנות לצוות הייעודי לטופס 101 באמצעות המייל T101@FNX.CO.IL לצורך בדיקת הפרטים. מענה יינתן עד שני ימי עסקים." Then close.

### Appendix 1 — Section guide 2027 (PRD journey 2, approved; copy as the 4th knowledge document)
Emphasis: the section NAME, not its letter. The digital form goes section by section without the letter.
- Form header: tax year 2027.
- Section א, employer details: "הפניקס חברה לביטוח בע"מ" and the deduction file number that appears on the pension payslip. Life insurance: 930638713. Comprehensive and supplementary pension: 935217323. Roni shows only the number of the customer's identified product.
- Section ג, children: details of children up to age 19, if any.
- Section ה, other income: if the pension is the only income, mark that there is no other income, and tax is deducted by the tax brackets and credit points. If there is another income, state its source and attach a tax-assessor approval addressed to Phoenix Insurance. The tax assessor determines the amounts and rates or grants an exemption; without tax coordination the maximum 47% is deducted. What counts as "other income" (per the form's explanation): salary, pension and scholarship. National Insurance benefits such as disability, mobility and special services do NOT count as additional income. All other benefits require tax coordination. Do not report an exempt National Insurance pension or an exempt survivors' pension.
- Section ח, exemptions and credits: an Israeli resident marks item 1.
- Section ט, tax coordination: if this section is filled, act as in section ה and bring an approval from the tax assessor.
- Section י, employee declaration: sign and write the date of filling the form.
- Branches: tax coordination online at the Tax Authority site (registration required first); unknown question → approved Q&A pages, else email; Form 101ג' → acknowledge, refer to the digital process, more questions to the email.

---------------------------------------------------------------------
## PART E — ACCEPTANCE, RISKS, OPEN POINTS

Done when: all 20 tests pass on chat; tests 1–8 (flow) and 12–18 (gray) show correct sub-agent/QQ/solution names; no `sendAndClose` fired in `General Questions` unless the customer ends; personal/agent/tax-deducted conversations end closed with the email and never a transfer.

Open points to report back (do not guess):
1. The PRD lists "השתלמות" next to life insurance under "Active product" while our decision (and the PRD's own numbers) leave gemel and hishtalmut out. Build without them and ask Tal to confirm.
2. Section guide as a 4th knowledge document (default) or inside the solution content (C1, item 4).
3. Whether macros should be real macro objects or solution content (C2).
4. Pages still contain "או למלא טופס ידני" and "בתוך יום עסקים": they contradict the PRD (no manual form, two business days). Tal said the pages were fixed; re-check before attaching.
5. PRD open question: split the brief between pension and life? Our design: no, one set of sub-agents, product only refines knowledge.
