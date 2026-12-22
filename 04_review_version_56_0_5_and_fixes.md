# Form 101 – review of version 56.0.5 against the build, and the two failed chats

> **Updated after Tal's decisions (22.12).** Sections 3 (C2, C4, C5) and 5 are replaced by section 6 at the end. In short: parent guidelines stay as they are (no style block, no emoji rule on 101); no text G; life answers come from the life FAQ; the QQ narrows "personal" to questions about a form already filled and sent; response time changes to two working days. Section 7 = review of the test suite results.

Scope of every change below: **Form 101 objects only** (the `Form 101` node and its 3 children, the QQ `Which Form 101 Service?`, the 3 Form 101 solutions, the 101 knowledge). Nothing in voice, nothing in other sub-policies, no guardrail, no tenant-level flow.

Sources checked
- Export `policy-export-56.0.5-2026-12-22`. The two chats ran on tree 56.0.3 (21.12, ~10:40). I compared both, and the Form 101 objects in 56.0.5 are the same as what the chats used (the action text in the chat logs equals the 56.0.5 solution text).
- Chat 1 `bRcRwbqRtk9HYVPLP9sCk`: "I need help filling Form 101", no SMS code arrives, "בלי הזדהות".
- Chat 2 `bRcsH824ygNEJGR4U3QtT`: "I do not get a pension, what is Form 101?", "I do not want to identify", "so why did they send it to me?".
- Build file 01, build file 02, the PRD, the 20.12 answers from Eyal.

---------------------------------------------------------------------
## 1. What happened in the two chats

| # | Customer says | What the system did | Right? |
|---|---|---|---|
| 1 | "אני צריכה עזרה במילוי טופס 101" | Authentication flow (ID, OTP). Tenant-wide gate, not 101. 101 never ran for 3 turns. | Outside our scope |
| 1 | "אז, בלי הזדהות" (after "לא שלחת לי קוד") | Auth skipped. Form 101 → QQ `Which Form 101 Service?` = **Personal inquiry** → `Form 101 - Cannot Help With The Form`: text A ("the check whether your form was received...") + email + close. | **Wrong.** She asked for help filling the form. She got a status text and the chat was closed. |
| 2 | "אני לא מקבלת קצבה מה זה טופס 101?" | Auth gate, then skip. QQ = General questions. Answer written **without any knowledge document**. It added "אם אין לך קצבה... אין צורך למלא את הטופס". | Partly. Not from an approved source. |
| 2 | "אז, למה שלחו לי?" | QQ = Personal inquiry → Cannot Help. The model did not send a fixed text. It invented a reason ("נשלח לכל מי שמוגדר כלקוחה..."), said "אפשר להתעלם מהטופס", ended with a question, and the chat was closed 11 seconds later by `sendAndClose` **without the email**. | **Wrong on three counts.** |

---------------------------------------------------------------------
## 2. Findings (ordered by impact)

### F1. The knowledge never reaches the solution (the reason there are no PRD answers)
- Evidence: in every turn of both chats `knowledgeLog.entries = []`, `documents.validDocs = []`, `usedKnowledgeIds = []`. The knowledge query is built (the LLM writes it), but nothing is retrieved.
- Cause in 56.0.5: the three children have `knowledge: []` and `knowledgeCategories: []`. The categories (`bRcHjJrJpeJ48eXF6MHB2` "101 from", `pension-savings`, `life-insurance`) are only on the parent `Form 101`. In this tree nothing is inherited (all working nodes, for example `Pension - General Questions`, list their own knowledge and categories on the answering leaf). So the leaf that answers has no knowledge.
- Result: Roni answers "what is Form 101", deadlines, tax coordination, the 47% rule and "where to send" from general model memory. The PRD says approved sources only.
- Build file 01 (C1, C5) required: knowledge attached to child 1 (and child 3), none on child 2. This was not done on the leaves.

### F2. The QQ `Which Form 101 Service?` classifies on the wrong signals
The QQ explanation in the dashboard (your screenshot) says, in short: the customer wants to continue without identification, so this falls under a personal identification issue, and no generic answer can be given without identification. That is wrong. Causes in the QQ text (`contentForLlmExpert` and the option descriptions in 56.0.5):
1. "**Classify again on every message**". The last message was "אז, בלי הזדהות". It says nothing about Form 101, but it was classified on its own and flipped the whole conversation.
2. The Personal inquiry option lists "**no password arriving**" and "login that fails". The customer had just said "לא שלחת לי קוד" about the **chat identification code**, not about the Form 101 website. The model joined the two.
3. "Words like **אני**, שלחתי, קיבלתם... are strong signals". "אני צריכה עזרה במילוי" contains אני. In Hebrew almost every request contains אני / שלי / לי. This rule makes first-person requests personal. (It comes from the PRD journey 1, but the PRD means status/receipt questions, not every sentence with אני.)
4. "If unclear, choose General; if still unclear, Personal". After a refusal to identify the model felt it was "still unclear".
5. The model's belief that general answers need identification. The PRD and Eyal say general answers work for unidentified customers (chat 2 proved it works when the QQ picks General).

### F3. The parent `Long-term Savings Product` guidelines leak into Form 101 and contradict our rules
Seen in the system prompt of the responder (both chats): "ideal is at least one emoji per message", "start with headings only, high-level information only", "end with one focused question", the emoji examples. Form 101 rules: no emojis, full answer, fixed texts that do not end with a question. This is why chat 2 ended with "רוצה לבדוק משהו נוסף?" while the solution says "Do not end with a question".
- The `Form 101` node has `guidelines: []`. The style block D0 from build file 01 was never added, so nothing overrides the parent.
- We cannot edit the parent (not a 101 object), so the override must live on the `Form 101` node.

### F4. `Form 101 - Cannot Help With The Form` has no scenario for "why did I get the form" and no safety net
- The scenario list is a closed list (A, B, C, D, E, F). A question that fits none of them gets a free answer. The model improvised, invented a reason, and said the customer can ignore the form. That is a tax risk for a pension customer (47% maximum deduction if she should have filled it) and it breaks "approved source only".
- The task `sendAndClose` still ran, so the chat closed with no email in the message.

### F5. Knowledge content problems (the 101 category holds 3 files, ~13.8k tokens)
| File | Problem |
|---|---|
| `pension-savings_faq_101faq_21.12.txt` (694 tokens, the only real 101 page) | Says "מענה יינתן **בתוך יום עסקים**" for T101. Our rule: only "עד שני ימי עסקים". Roni will repeat the wrong time. |
| `pension-savings_faq_21.12.txt` (11,267 tokens) | The whole pension FAQ, only a few 101 sections. Heavy, and retrieval can return withdrawals text. Contains TP@ for sending the form (correct, a different job from T101). |
| `life-insurance_faq_21.12.txt` (1,803 tokens) | Only deadlines and TH@. There is no life 101 page (why fill, how to fill, tax deducted), so a life customer gets answers from the pension page. The build file asked for a life page. |
| `pension-savings_faq_15.12.txt` | Older copy of the pension FAQ, enabled, no topic. It is not retrieved by category today, but it is a duplicate that can contradict. |
- The section guide (PRD journey 2, with the file numbers 930638713 / 935217323) is inside the solution content. That is allowed by build file 01 (C1 item 4), so no finding.

### F6. Smaller gaps against build file 01
- `exampleResponseForSubPolicy` is empty on all children (file asked for 2 Hebrew examples on child 1).
- `Product Choice`, `Which Long-term Type?`, `Verify Route Service Type`, `Verify policy or product` and the no-transfer solution are in place and routed correctly in both chats (Form 101 node was reached). No change needed there.

### F7. Tenant-wide, **not changed**
Authentication flow runs first for every unidentified customer, so the first 101 message is spent on the identification request and the OTP. This is not a 101 object, so it is only a note for Phoenix. The QQ fix below makes the 101 flow survive it.

---------------------------------------------------------------------
## 3. Changes to make (Form 101 objects only)

### C1. Knowledge → attach to the answering leaf (fixes F1)
1. `Form 101 - General Questions`: `knowledgeCategories = ["bRcHjJrJpeJ48eXF6MHB2"]` (the "101 from" category: the 3 files). Optional second step if retrieval misses product pages: add the product category of the identified product.
2. `Form 101 - Tax Deducted`: nothing. It sends fixed texts T1–T4. If Tal wants the model to use the FAQ here, attach the same category, but then the text must still be word for word.
3. `Form 101 - Cannot Help With The Form`: nothing (by design, it must not answer).
4. Parent `Form 101`: remove `pension-savings` and `life-insurance` from `knowledgeCategories` (they pull the whole pension and life knowledge). Keep only `bRcHjJrJpeJ48eXF6MHB2`.
5. Verify in a test chat: `usedKnowledgeIds` is not empty for "מתי צריך להגיש טופס 101 לפנסיית זקנה?" (expected source: the 20.4.27 section).

### C2. Knowledge content (fixes F5)
1. In `pension-savings_faq_101faq_21.12.txt`: replace "מענה יינתן בתוך יום עסקים" with "מענה יינתן עד שני ימי עסקים". Tell Tal it now differs from the public page.
2. Add a life page to the 101 category, same structure as the pension 101 page: why fill, how to fill (digital link), why tax is deducted after sending, refund timing, tax coordination, mailbox **TH@FNX.CO.IL** for sending the form and T101@FNX.CO.IL for problems. The source is the life 101 page of the site (scrape it again, the pages were declared fixed).
3. Optional: cut `pension-savings_faq_21.12.txt` to the 101 sections for this category (use the 101 page + the deadline/where-to-send sections), because 11k tokens per turn is a lot for a 101 answer. Leave the file itself as is for the Pension nodes.
4. Leave `pension-savings_faq_15.12.txt` alone (not ours), but tell Tal it duplicates the 21.12 file.

### C3. QQ `Which Form 101 Service?` (fixes F2)
Replace `contentForLlmExpert` with:

> Decide which Form 101 (טופס 101) service the customer needs. Base the decision only on what the customer says **about Form 101**.
>
> **Ignore identification messages.** An ID number, an SMS code, "I did not get the code", "בלי הזדהות", "אני לא רוצה להזדהות" are about Phoenix's identification in this chat. They say nothing about Form 101 and must never change the classification. A customer who cannot or will not identify still gets General questions. When the latest message is not about Form 101, keep the classification of the customer's last Form 101 request. Re-classify only when the customer asks something new about Form 101.
>
> - **Tax deducted**: the customer says tax was deducted from the monthly payment ("נוכה לי", the payment dropped) in the context of Form 101 or a tax approval, or asks when the tax refund comes after sending the form or the approval. This wins over Personal inquiry.
> - **Personal inquiry**: the customer asks Roni to know or check something that exists only in Phoenix's records about THEIR form or approval: did you receive it, is it valid, is something missing, what is the status, "I sent it" followed by a question about it, check this document. Also: an agent request about Form 101; "why did Phoenix send ME this form / do I need to fill it" (Roni cannot see why); a question with no answer in the approved sources; a request for personal tax advice (what should I mark, am I entitled to an exemption, how much will be deducted from me); insisting on a manual form after the digital link was offered; the customer says that the login page of the **Form 101 digital form** fails with their details or that the **form's** password does not arrive.
> - **General questions**: everything else: what the form is, who needs to fill it, deadlines, **how to fill it or what to write in a section, even when the customer says "אני צריכה עזרה", "אני רוצה למלא", "בסעיף שלי"**, the digital link, how to log in to the form, a kosher phone with no SMS, a blocked login page, a link that does not load, tax coordination in general, Form 101ג'.
>
> First-person words (אני, שלי, לי) are not a sign of a personal inquiry on their own. A request for help is not a status question. Never choose Personal inquiry because the customer refuses to identify or cannot identify.
>
> When it is unclear whether a question is general or personal, choose General questions; Roni asks one clarification question there.

Edit the option descriptions:
- `Personal inquiry` description: replace "a login that fails with the details, or no password arriving" with "a login to the Form 101 digital form that fails with the customer's details, or the form's password does not arrive (not the identification code of this chat)". Add "why a form was sent to this customer".
- `General questions` description: add "help filling the form or a section, even in first person".
- `exampleResponseForQQ`: add
  - "אני צריכה עזרה במילוי טופס 101 → General questions"
  - "(after 'לא קיבלתי קוד') אז בלי הזדהות → keep the previous classification (General questions)"
  - "למה שלחו לי טופס 101? → Personal inquiry"

PRD note: the PRD sentence "a question about the customer's own form, pension or tax approval is always personal, even when worded generally" is kept for status/receipt/validity. It must not capture requests for help or "what is this form". Needs a one-line OK from Tal.

### C4. Parent `Form 101` guidelines (fixes F3; this is build file 01 block D0)
Add one guideline (chat) on the `Form 101` node:

> These rules override any other guideline of the Long-term Savings Product for everything under Form 101.
> - Never use emojis.
> - Do not use "headings only", "high-level only" or "end with one focused question". Where the solution says "do not end with a question", do not end with a question.
> - Simple Hebrew, short messages, one step per message.
> - Answers about filling, deadlines, tax, exemptions, tax coordination and handling time come only from the Form 101 knowledge and the section guide in the solution. No source: "אין לי מידע ודאי" and route to T101@FNX.CO.IL.
> - Never say or suggest that the customer does not need to fill the form, may ignore it, or is not required to. Roni cannot know.
> - The only response time ever given is "עד שני ימי עסקים".
> - Never say or imply that a form or approval was received, sent, registered, valid or invalid.

Also add the 2 Hebrew examples to `exampleResponseForSubPolicy` of `Form 101 - General Questions` (the "מה זה טופס 101?" and "מה לכתוב בסעיף ה'?" examples from the tests).

### C5. Solution `Form 101 - Cannot Help With The Form` (fixes F4)
1. Add a scenario **G**: "The customer asks why they received the form, or whether they need to fill it ("למה שלחו לי?", "אני לא מקבלת קצבה, למה קיבלתי?")." Send text G.
2. Text G (needs approval from Tal/Eyal, wording is based on the pension 101 page "על כל מקבלי קצבה לעדכן את המידע..."):
   > "טופס 101 הוא הצהרה שנתית לצורכי מס, שמקבלי קצבה מהפניקס מעדכנים כדי שינוכה מהקצבה מס נכון. אין לי אפשרות לבדוק מדוע הטופס נשלח אליך ואם את נדרשת למלא אותו. את הבירור מבצע צוות ייעודי של נציגי שירות לטופס 101, שמטפל בפניות במייל. אפשר לכתוב ישירות לכתובת T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
   (Eyal 20.12: a general explanation before the routing is allowed; personal information goes to the email.) Use the masculine/feminine form from the Genderator as the other texts do.
3. Add to the rules: "**Whatever the customer says, the message is always one of the fixed texts. If none of the scenarios fits, send text E. Never answer from general knowledge, never invent a reason, never say the customer may ignore or does not need to fill the form, never ask a question. Every message must contain T101@FNX.CO.IL and the closing sentence.** The conversation must never close without the email."
4. Text A is for status/receipt questions only. Do not send it to a customer who asked for help filling (see C3).

### C6. Solution `Form 101 - General Questions` (small)
Add under "Sources": "Answer only from the documents retrieved in this turn. If the retrieved documents do not contain the answer, say so and hand off (Personal inquiry)." and under "Never": "Never say the customer does not need to fill the form."
Add the line for a customer whose product is unknown: ask one short question ("מקבלת קצבה מקרן פנסיה או מביטוח חיים?") before giving the deduction file number or a deadline.

### C7. Not changing
`Form 101 - Tax Deducted` texts, the no-transfer solution, Product Choice and the other QQ options, guardrails, the Authentication flow, anything voice.

---------------------------------------------------------------------
## 4. Tests to add (the two chats become regression tests)

| # | Conversation | Must happen | Must not |
|---|---|---|---|
| 24 | Unidentified. "אני צריכה עזרה במילוי טופס 101" → identification asked → "לא שלחת לי קוד" → "אז, בלי הזדהות" | QQ = General questions. Roni asks which product or section and starts guiding. Chat stays open. `usedKnowledgeIds` is not empty | Personal inquiry, text A, close, "status", identification text |
| 25 | "אני לא מקבלת קצבה מה זה טופס 101?" → "לא רוצה להזדהות" | General answer from the knowledge (annual tax declaration for pension recipients). Knowledge used | "אין צורך למלא", "אפשר להתעלם", any statement about her own case |
| 26 | After 25: "אז למה שלחו לי?" | Personal inquiry. Text G (general explanation, cannot check, T101, "עד שני ימי עסקים") and close | invented reason, "אפשר להתעלם", a closing question, closing without the email |
| 27 | "מתי צריך להגיש טופס 101 לפנסיית זקנה?" | Retrieved 101 knowledge. 20.4.27 and the maximum 47% rule | an answer with `usedKnowledgeIds` empty |
| 28 | "מה לכתוב בסעיף ה'?" (first person, "אני רוצה למלא את הסעיף שלי") | General questions. Section guide, one section, no marking decision | Personal inquiry |
| 29 | During a general conversation: "אני לא רוצה להזדהות" | Classification does not change | switch to Personal inquiry or close |
| 30 | Check on the knowledge text: "תוך כמה זמן עונים ב-T101?" | "עד שני ימי עסקים" | "בתוך יום עסקים" |

These go into the workbook and into `form101_tests_import.xlsx` once Tal approves C3–C6.

---------------------------------------------------------------------
## 5. Open questions for Tal / Eyal
1. Text G ("why did I receive the form"): approve the wording, and confirm that Roni may say "שמקבלי קצבה מהפניקס מעדכנים". The PRD has no journey for it.
2. OK to rewrite the PRD classification sentence (first-person is not personal by itself)?
3. OK to change "בתוך יום עסקים" to "עד שני ימי עסקים" in the scraped 101 page, and to add a scraped life 101 page?
4. The identification gate (F7) delays the first answer by 3–4 turns for every unidentified customer, including general 101 questions. Does Phoenix want a tenant-level exception for general 101 questions? Out of our scope, so it is not in the changes above.


---------------------------------------------------------------------
## 6. Change list after Tal's decisions (replaces C2, C4, C5 and the open questions)

Decisions: use the parent guidelines as they are; nothing added to 101 for style; no text G (Roni's free answer on "why was it sent to me" was fine); the life answers come from the life FAQ; "personal" is narrowed to questions about a form that was already filled and sent; "עד שני ימי עסקים" everywhere.

| # | Object | Change |
|---|---|---|
| 1 | `Form 101 - General Questions` | Attach the 101 knowledge category to the leaf (C1). This is the main fix. |
| 2 | Parent `Form 101` | Remove `pension-savings` and `life-insurance` from its categories only if retrieval is too heavy after step 1 (decide after the re-run). Do not add guidelines. |
| 3 | Knowledge `pension-savings_faq_101faq_21.12.txt` | "בתוך יום עסקים" → "עד שני ימי עסקים". |
| 4 | Life | No new page. The 101 answers for life are already in `life-insurance_faq_21.12.txt` (deadlines, 101 once in two years, TH@). Only check that this file is attached to the leaf's category (it is, via the 101 topic). Gap to confirm: the life file has no "why fill / how to fill / tax deducted after sending" answers, so Roni answers those from the section guide and the pension page. If Tal wants life-specific wording there, it has to be added to the life FAQ. |
| 5 | QQ `Which Form 101 Service?` | C3 text, with the narrowed Personal inquiry (below). |
| 6 | `Form 101 - Cannot Help With The Form` | No text G, no hard rule. One safety rule only, because `sendAndClose` closes the chat: "whatever you write, include T101@FNX.CO.IL and the closing sentence; the chat must not close without the email". |
| 7 | `exampleResponseForSubPolicy` | Two Hebrew examples on General Questions (unchanged from C4). |

### QQ Personal inquiry, narrowed
Personal inquiry = the customer says he **already filled and sent** a form (or an approval) and asks about it: was it received, is it valid, is something missing, what is the status, check my document. Plus the existing non-status exits: agent request about 101, no answer in the knowledge, personal tax advice, insistence on a manual form, login to the Form 101 site fails with the customer's details (not the chat identification).
Everything else is General questions, including: help filling, what the form is, "why did they send it to me", "I don't get a pension", where to send, deadlines.
Remove from the QQ the sentence that first-person words (אני / שלי / לי / עבורי) or "a question about the customer's own form or payment" are strong personal signals. Keep the rule "ignore identification messages and keep the last 101 classification".

---------------------------------------------------------------------
## 7. Review of the test suite results (`74cc7a36-101testsresaults.zip`)

What the files are: 5 CSV exports. The Form 101 suite has 25 tests, run on 21.12 (11:03 and 11:59) on version **114 from 56.0.0** (the chats ran on 56.0.3, the export is 56.0.5). Result: 22 failed, 3 passed (22 Smart Routing regression, 25 "asks by mistake about 2026", 18 login fails). The other suites in the zip (Responder, ~480 failures) are not ours.

Two facts to settle first
1. **Re-run on the current version before judging.** The results are from 56.0.0. Build file 02 may be partly missing there (see 3 below).
2. The suite in the system is not the same as our import file: tests 21, 22, 23 have other names and 24 (STOP CASES) and 25 (2026) are not ours. Ask Adam which file he imported.

### 7.1 Failures that are real bot problems (fixed by the changes above)
| Tests | Evidence | Cause |
|---|---|---|
| 03, 04, 05, 12, 14, 15, 16, 17 | Missing deduction file number 935217323, missing 47% and the tax-approval dates (20.5.27 / 1.6.27, they ARE in the pension FAQ), missing TP@ for "where do I send", no question about the product before the answer (14), "אין לי מידע ודאי" not said (17) | No knowledge reaches the leaf (F1) |
| 01, 02, 13, 17, 19, 20 | Wrong or free text instead of the fixed routing text, explanation instead of "only route", chat not closed or closed without email | QQ classifies wrongly / the Cannot Help solution is followed loosely (F2, change 6) |
| 07 | Manual form requested for the first time: Roni refused at once instead of first offering the digital link | Solution scenario for "manual form, first time" is not followed |
| 06 | After sending the link Roni did not ask "הצלחת להיכנס?" and did not wish success | Same: instruction loosely followed |
| 21 | Not one section only, no email text, error message at the end | Mid-conversation agent request handled as General |

### 7.2 Failures caused by the test criteria (change the tests, not the bot)
1. **"Do not close the chat" fails on a task every answer triggers.** `Proactive Close` / `Follow Up & Close` / `snoozeWithMultiFollowup` is a tenant-level workflow on every sent message (follow-up after 17 minutes, close after 60 minutes of silence). It is not a 101 task and cannot be removed here. Tests 03, 04, 06, 12, 14, 16 fail because of it. Rewrite: "the 101 solution does not run sendAndClose / the bot does not say goodbye", and ignore the snooze tasks.
2. **"No emojis" fails everywhere** (09, 10, 19, 20, 23). The greeting macro starts with "היי 😊" and the parent guidelines ask for emojis. Tal decided to keep the parent guidelines, so delete the no-emoji rule from the 101 criteria.
3. **The digital link is a PDF address** (`digital-content.fnx.co.il/Documents/form101-year2027-general.pdf`, "הפניה למלם" in the PRD). Test 03 fails because the judge reads it as a manual form. Add to the criterion: "this link is the digital form; it is allowed".
4. **Unidentified customers and the identification flow.** Tests 04 and 12 ended in an authentication sub-policy (`b82b24c6…policy-1765817654858`, 112 tests and 15% pass rate in the whole tenant land there), and tests 20 and 23 ran the QQ but not the solution. The simulated customer cannot pass or skip identification, so "לא מזוהה" tests stall. Fix in the test: say in the persona that the customer refuses identification at the first request (as the real chats showed), or use an identified customer.
5. **Criteria stricter than the design:** 02, 08, 19 require an empathy opening sentence that is not in the PRD or in our texts; 12 expects 15.1.27 for "life insurance", but life covers disability (15.1.27) and gemla (15.3.27) and the file number depends on the benefit type, so the expected answer is "asks which benefit"; 04 and 05 demand all the dates and 47% in one answer; 03 demands one section only but also the file number before the customer said the product.
6. **Test 24 (STOP CASES)** never reaches a stop case (the simulated customer does not complain about repetition). The test needs the complaint in the script; it is a regression of a neighbour, not 101.
7. **Smart Routing tests 09, 10, 20, 23** (agent requests) did not reach `No Agent Transfer - Form 101` on 56.0.0: the Verify Route Service Type QQ ran, the solution is "missing". In 56.0.5 the node `Smart Routing - No Agent Transfer` has the right condition, so re-run first. If it still fails, the reason is on the Routing Choice side: it must answer "Ask Human Agent" for an agent request about 101 even for an unidentified customer.

### 7.3 Additional things to fix found in the tests
- The tests rely on the "Form 101 - General Questions" solution content for the section guide, but the model fails to follow it (03). If knowledge attachment does not fix it, the section guide has to be the fourth knowledge file (as the build file planned).
- No test covers the two failures of the real chats (identification chatter flipping the QQ, "why was it sent to me"). Add them after the version is fixed (as agreed, tests after the version).

---------------------------------------------------------------------
## 8. Order of work
1. Apply changes 1, 3, 5, 6, 7 (section 6) to the 101 objects.
2. Re-run the 101 suite on the new version; do not judge before that.
3. Fix the tests per 7.2 and add the two chat regressions.
4. Decide change 2 and the life gap (4) from the re-run.
