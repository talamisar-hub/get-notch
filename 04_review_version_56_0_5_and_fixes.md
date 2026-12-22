# Form 101 – review of version 56.0.5 against the build, and the two failed chats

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
