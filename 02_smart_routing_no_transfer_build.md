# BUILD FILE 2 of 2: Smart Routing, "no transfer" for Form 101 (טופס 101)

Audience: Notch's internal build agent. Tenant: Phoenix (הפניקס), written chat bot "Roni" (רוני).
Companion: `01_main_subpolicy_build_1.md` (the `Form 101` sub-agent). Build file 1 first. This file only adds the agent-request path.
Acceptance: `phoenix_form101_tests.xlsx` (updated copy in this folder), tests 9, 10, 11, 19, 20 changed, tests 21 to 23 added. Chat only.
Source of truth for the tree: policy export 55.9.5 (20.12.2026), flow `Pheonix_GQ`.
Version note: the export does not contain the file 1 objects (`Form 101`, `Which Form 101 Service?`, the `טופס 101` option of `Product Choice`). That is expected. Nothing in THIS file depends on them to work (see A4).

---------------------------------------------------------------------
## PART A: CONTEXT AND WHY

### A1. The rule
Form 101, any journey, any moment: the customer asks for an agent, Roni does NOT transfer. She sends one fixed message with the email `T101@FNX.CO.IL` (answer within two business days) and closes the conversation.
Why (PRD "ניתוב למייל", Fathom 15.12, Eyal's mail 14.12): phone agents have no information on a Form 101 status and may not give personal help on it. A transfer wastes the customer's time, and "fewer 101 conversations transferred" is the project's success metric.
It is the same mechanism as the withdrawals process ("המנגנון זהה לתהליך המשיכות").

### A2. SCOPE: CHAT ONLY (hard rule)
We change nothing that relates to voice.
- Do not edit any node whose heuristic condition contains `Conversation.Channel.isVoice` (for example `Smart Routing Voice`, and everything under `Pheonix_GQ_Voice`).
- Do not edit any tool used only for voice: `Tool - Escalate to agent`, `Tool - Escalate before sub policy`, `Tool - SR before sub policy`, `Tool - SR Working hours`, `Tool - SR Outside Working Hours`, `Tool - Between working hours`, `Tool - Stop case`, `Tool - End call`, `closeVoiceConversation`.
- Do not edit the voice QQs: `Product Choice voice`, `Verify Route Service Type voice`, `Product Choice Voice Router`, `Verify Route Service Type Voice Router`.
- Every QQ edited here is a chat QQ and has the heuristic condition `not Conversation.Channel.isVoice` (verified in the export for `Verify Route Service Type ` and `Verify policy or product`). So the new option can never be chosen in a voice call.
- The new solution and the widened node condition both carry an explicit `not isVoice` as a second lock (C3, C4).

### A3. How an agent request travels in chat (verified in the export)
1. QQ `Routing Choice ` (twin: `Routing Choice (no Auth during Convo) `) is `doNotAsk` and chat only. Option `Ask Human Agent` fires on "נציג", "תעביר אותי לנציג", "לא רוצה דיגיטלי", also in the middle of a conversation, also inside `Main Inquiry`.
2. `Phoenix Main Inquiry` has two children chosen by that QQ: `Main Inquiry` (heuristic condition = `Regular Convo` or `isVoice`) and `Smart Routing Exploration` (SRE; heuristic condition = `STOP CASES` or `Ask Human Agent`). So a customer who asks for an agent while in `Main Inquiry > Long-term Savings Product > Form 101` moves to SRE. This is what we want, and it needs no change.
3. Inside SRE the chat children are `Smart Routing - No Agent Transfer`, `Smart Routing`, `Non-Auth Smart Routing`. SRE's own QQs are `Verify Route Service Type ` (service of the request) and, from the parent, `Verify policy or product`.
4. `Smart Routing - No Agent Transfer` (id `bQwFfGHtj9XLVmgdiSrtw`) exists today only for withdrawals. Heuristic condition: `Verify Route Service Type = Withdrawal (משיכת כספים)` AND (`Product Choice = גמל והשתלמות` OR `Product Choice = פנסיה`). Its solution `No Agent Transfer - Long-term Savings Withdrawals` sends one text and runs `sendAndClose`. It is the proven pattern for "do not transfer".
5. `Smart Routing` and `Non-Auth Smart Routing` are the transfer nodes (Route, Service Route, ... solutions). They exclude withdrawals with a `not Withdrawal` term in their heuristic condition.

### A4. The design (Tal's decision, 20.12)
- Agent requests stay in the existing path: `Main Inquiry` → (`Ask Human Agent`) → SRE.
- Inside SRE we add a 101 case to the existing no-transfer node `Smart Routing - No Agent Transfer`, WITHOUT removing the pension / gemel withdrawal case.
- The 101 case is recognized by the existing QQ `Verify Route Service Type `, which gets a new option `Form 101 - טופס 101` (the five existing options stay: Service, Claims, Sales, Withdrawal, Did not provide).
- The node gets a second solution, `No Agent Transfer - Form 101`. The two solutions differ by a heuristic condition on the answer of that QQ (the tree supports `heuristicCondition` on solutions: 81 of the 155 solutions have one).
- Because the condition is the service QQ and not `Product Choice`, nothing here depends on the 101 option of `Product Choice` or on the `Form 101` sub-agent of file 1. Both exist for non-agent conversations.
Why this and not a rule in `Routing Choice`: `Routing Choice` is a long free-text QQ that decides agent routing for every product. One 101 option in the service QQ is a smaller, testable change, and it reuses the exact pattern of withdrawals.

### A5. Decisions that constrain you (do not "improve")
1. No transfer, no offer of a representative, no callback, no phone number, no "אין נציגים", no "פתחנו פנייה", no "המוקדים סגורים", no SMS with working hours. Same answer inside and outside working hours.
2. Response time only "עד שני ימי עסקים". (Withdrawals say "יום עסקים אחד": leave that alone, do not align.)
3. No emojis in any 101 text. The withdrawals solution ends with an emoji: that is NOT the 101 style, do not copy it.
4. The customer sends the email. Roni never says she sent, forwarded or opened anything, and never says the form was received or is valid.
5. Never touch the withdrawals behavior (Part C, step C6 proves it).
6. A customer who writes again after the close is a new conversation with the same answer.

---------------------------------------------------------------------
## PART B: EXACT NAMES

Existing (verified in export 55.9.5, do not rename; two names have a trailing space, copy exactly):
- Flow `Pheonix_GQ` > `Phoenix Main Inquiry` > `Smart Routing Exploration` (id `bKHwNYKBUs5qHhwqvHGkB`) > `Smart Routing - No Agent Transfer`, `Smart Routing`, `Non-Auth Smart Routing`.
- QQs: `Routing Choice `, `Routing Choice (no Auth during Convo) `, `Verify Route Service Type ` (trailing space), `Verify policy or product`, `Product Choice`.
- Solution `No Agent Transfer - Long-term Savings Withdrawals` (keep content untouched).
- Task for closing a chat: `sendAndClose`.

New:
- QQ option on `Verify Route Service Type `: `Form 101 - טופס 101` (requiredReasking = false).
- Solution `No Agent Transfer - Form 101` (no leading or trailing space).
- Heuristic condition on solution `No Agent Transfer - Long-term Savings Withdrawals`: `Verify Route Service Type = Withdrawal (משיכת כספים)`.

Names the tests use: sub-agent `Phoenix Main Inquiry > Smart Routing Exploration > Smart Routing - No Agent Transfer`; solution `No Agent Transfer - Form 101`; QQ `Verify Route Service Type ` = `Form 101 - טופס 101`.

---------------------------------------------------------------------
## PART C: BUILD STEPS

Order: C1 → C2 → C3 → C4 → C5 → C6 → tests (Part E). Every step is chat only (A2).

### C1. QQ `Verify Route Service Type `: add the option
Keep all five existing options exactly as they are (Service (שירות), Claims (תביעות), Did not provide, Withdrawal (משיכת כספים), Sales (מכירות)).
New option, name exactly `Form 101 - טופס 101`, `requiredReasking: false`, `nextSteps`: empty (like Withdrawal). Description (model on Withdrawal):

```
Choose Form 101 when the customer's matter is Form 101 (טופס 101), the annual
tax form for the monthly pension or insurance payment, even when they also name
pension or life insurance.

A short phrase that names the form is enough, for example "טופס 101".
Do not ask for more detail once the customer has said their matter is Form 101.
No product is needed for this option.

# What Form 101 covers
- Filling, sending, receiving, validity or status of Form 101, in any wording
  ("הטופס של המס על הקצבה", "טופס 101 לקצבה").
- Tax coordination (תיאום מס) or a tax approval for the monthly payment.
- Tax deducted from the monthly pension or insurance payment, a tax refund after
  sending the form or the tax approval.
- A problem with the Form 101 login or link.

Form 101 takes precedence over Service, Claims and Withdrawal.

# Do not select Form 101
- For a withdrawal of money, including the tax forms required for a withdrawal
  → Withdrawal.
- For annual tax reports and certificates, balances, deposits, transfers
  → Service.
- Based on customer data only. Only the customer's own messages count.

# Examples
- "אני רוצה נציג בנושא טופס 101" → Form 101.
- "נוכה לי מס מהקצבה אחרי ששלחתי את הטופס" → Form 101.
- "אני לא מצליחה למלא את הטופס של המס על הקצבה" → Form 101.
- "אני רוצה למשוך כסף מהפנסיה" → Withdrawal.
```

Edits to the QQ's `contentForLlmExpert` (small, nothing else changes):
1. Objective line: "...classify the request as Withdrawal, Service, Claims, Sales, or Did not provide" → add "Form 101" to the list.
2. In `# Definition of intent`: add one line after the "short phrase that names a specific action" sentence: "Naming Form 101 / טופס 101 is enough: it is a specific matter, not a broad category."
3. In `# Classification order`, step 3: "For a withdrawal-related request, select Withdrawal." → add before it: "For a Form 101 matter, select Form 101 (it takes precedence over Withdrawal, Service and Claims, except a tax form required for a withdrawal, which is Withdrawal)."
4. In `# Withdrawals`: add "The annual Form 101 is not a withdrawal."
5. Options `Service` and `Withdrawal` (`# Do not select` section): add one line each: "- For Form 101 (טופס 101, 'הטופס של המס על הקצבה'), tax coordination or tax deducted from the monthly payment → Form 101."
6. Keep `Did not provide` as is. A bare "אני רוצה נציג" with no topic is still Did not provide, and Roni still asks what it is about (test 19 depends on it).
Do NOT edit `Verify Route Service Type voice` or the voice router QQs.

### C2. QQ `Verify policy or product`: Form 101 counts as a provided product
Why: this QQ asks "which product?" when the customer did not provide one. A 101 customer says "טופס 101", not "פנסיה", and must not be asked a product question before the fixed message. The same QQ already has this precedent for the trading platforms ("Naming one of the ... trading platform names counts as providing a product").
- Option `Provide any`: add "Naming Form 101 / טופס 101 counts as providing a product."
- Option `Did not provide`: add "Do not choose this option when the customer names Form 101 / טופס 101."
Do not change anything else in this QQ (it is chat only, heuristic condition `not isVoice`).

### C3. Node `Smart Routing - No Agent Transfer`: widen the heuristic condition (keep the withdrawals case)
Current (do not edit this branch):
```json
{"nodeName":"every","hcParams":[
  {"nodeName":"QualifyingQuestions.Verify Route Service Type .answerIs.Withdrawal (משיכת כספים)"},
  {"nodeName":"oneOf","hcParams":[
    {"nodeName":"QualifyingQuestions.Product Choice.answerIs.גמל והשתלמות"},
    {"nodeName":"QualifyingQuestions.Product Choice.answerIs.פנסיה"}
  ]}
]}
```
New: the same branch plus a Form 101 branch:
```json
{"nodeName":"oneOf","hcParams":[
  {"nodeName":"every","hcParams":[
    {"nodeName":"QualifyingQuestions.Verify Route Service Type .answerIs.Withdrawal (משיכת כספים)"},
    {"nodeName":"oneOf","hcParams":[
      {"nodeName":"QualifyingQuestions.Product Choice.answerIs.גמל והשתלמות"},
      {"nodeName":"QualifyingQuestions.Product Choice.answerIs.פנסיה"}
    ]}
  ]},
  {"nodeName":"every","hcParams":[
    {"nodeName":"not","hcParams":[{"nodeName":"Conversation.Channel.isVoice"}]},
    {"nodeName":"QualifyingQuestions.Verify Route Service Type .answerIs.Form 101 - טופס 101"}
  ]}
]}
```
Pension and gemel stay exactly as they are. The `heuristicConditionName` ("No Agent Transfer") stays.
Node `description`: add "Also Form 101 (agent request): fixed email message, no transfer."
Node `solutions` (isActive true for both; each runs `sendAndClose`):
```json
[{"isActive":true,"taskParams":{"sendAndClose":{}},"solutionName":"No Agent Transfer - Long-term Savings Withdrawals"},
 {"isActive":true,"taskParams":{"sendAndClose":{}},"solutionName":"No Agent Transfer - Form 101"}]
```

### C4. The two solutions differ by the QQ answer (heuristic condition on each solution)
1. Existing `No Agent Transfer - Long-term Savings Withdrawals`: change nothing in content. Add only `heuristicCondition`:
```json
{"nodeName":"QualifyingQuestions.Verify Route Service Type .answerIs.Withdrawal (משיכת כספים)"}
```
2. New `No Agent Transfer - Form 101`: `heuristicCondition`:
```json
{"nodeName":"every","hcParams":[
  {"nodeName":"not","hcParams":[{"nodeName":"Conversation.Channel.isVoice"}]},
  {"nodeName":"QualifyingQuestions.Verify Route Service Type .answerIs.Form 101 - טופס 101"}
]}
```
Why both: each solution then runs only for its own service, so the withdrawals emoji and `MPVIP@FNX.CO.IL` can never leak into a 101 message, and the 101 text never appears in a withdrawal. Check in the solution editor that the condition field is the same one `Route` / `Service Route ` use (they have one).

Solution fields (copy the structure of the withdrawals solution): `name: "No Agent Transfer - Form 101"`, `displayName` same, `description`: "Refer a Form 101 customer to the dedicated email. No agent can help (agents have no information on Form 101). Chat only.", `automationLevel: public`, `requiresApproval: false`, `runAutomatically: true`, `requiresConfirmation: false`, `allowRunTaskMoreThanOnce: false`, `taskAutomationsParams: {"sendAndClose": {}}`, `sortedTaskAutomationsParams: [{"name":"sendAndClose"}]`.

`content` (paste; the Hebrew texts are the approved wording, verbatim from file 1 D2 and D4, do not edit them; the gender pill `@Genderator` is inserted in the editor as in other Long-term Savings content):
```
# Objective
The customer asked for an agent, or the conversation went to agent routing, and
the matter is Form 101 (טופס 101).
Representatives cannot help with Form 101: they have no information on the form's
status or validity and may not give personal help on it. Form 101 matters are
handled only by a dedicated team, by email: T101@FNX.CO.IL.
Send ONE message matching the scenario (below). Then the conversation closes.

# Tone
Hebrew, Roni's voice (female, first person), gendered to the customer by
@Genderator. Simple words, short, warm. No emojis. Do not end with a question.
Do not add a closing sentence of your own.

# Choosing the scenario
Use only what the customer said in this conversation.
- P (default): the customer asks for an agent about Form 101, asks whether the
  form was received or is valid, says they sent it, cannot fill it, or any other
  Form 101 matter that is not a tax deduction.
- T1: asks why tax was deducted from the monthly payment (no mention of sending
  anything).
- T2: says they sent Form 101 and tax was deducted.
- T3: says they sent a tax approval (אישור מס) and tax was deducted.
- T4: asks when a tax refund will be made after completing the form or approval.
If unsure between P and a T scenario: if the customer says tax was deducted or
asks about a refund, use the matching T; otherwise P.

# Messages (send exactly these texts)

P (one short acknowledgment, then the text):
"אני מבינה שחשוב לך לדבר עם מישהו. את הבדיקה אם הטופס שלך התקבל ואם הוא תקין מבצע צוות ייעודי של נציגי שירות לטופס 101, שמטפל בפניות במייל. כדי לקבל תשובה מדויקת, אפשר לכתוב ישירות לכתובת T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."

T (always one short empathic sentence first, for example "מבינה שזה מתסכל.", then the matching text; the empathic sentence acknowledges the situation, it does not explain or promise):
T1: "המס מהקצבה מחושב, בין היתר, לפי טופס 101 ואישור מפקיד שומה, אם נדרש כזה. כשלא התקבלו המסמכים הנדרשים באופן תקין, עשוי להינכות מהקצבה מס בשיעור המרבי של 47%. צוות ייעודי מטפל בפניות בנושא טופס 101 באמצעות המייל. אפשר לפנות ל־T101@FNX.CO.IL ולפרט את הפנייה. מענה יינתן עד שני ימי עסקים."
T2: "ניכוי מס יכול להתרחש, בין היתר, כאשר טופס 101 או אישור המס לא התקבלו באופן תקין עד מועד סגירת התשלומים, ב־20 בחודש. אם הצהרת בטופס כי קיימות לך הכנסות נוספות, נדרש תיאום מס. למידע נוסף ניתן לפנות לצוות הייעודי לטופס 101 במייל T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
T3: "ניכוי מס לאחר שליחת האישור יכול להתרחש מכמה סיבות, למשל אם האישור אינו ממוען להפניקס חברה לביטוח בע"מ, אינו מתייחס לשנת המס 2027, התקבל לאחר מועד סגירת התשלומים ב־20 בחודש, או אם בהתאם לאישור עצמו נדרש לנכות מס. אין לי אפשרות לבדוק בשיחה את האישור שהוגש או לקבוע איזו מהאפשרויות רלוונטית למקרה שלך. צוות ייעודי של נציגי שירות לטופס 101 יכול לבדוק את האישור ואת אופן יישומו. ניתן לפנות לצוות הייעודי לטופס 101 במייל T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
T4: "אם טופס 101 או אישור המס התקבלו באופן תקין עד מועד סגירת התשלומים, ב־20 בחודש, העדכון והחזר המס, ככל שקיימת זכאות להחזר, צפויים להתבצע בתשלום הקרוב, ב־1 בחודש. מסמך שמתקבל לאחר מועד סגירת התשלומים צפוי להתעדכן בתשלום הבא, בכפוף לקליטתו ולתקינותו. אין לי אפשרות לבדוק בשיחה אם המסמכים שלך התקבלו באופן תקין או אם קיימת זכאות להחזר. לבדיקה אישית אפשר לכתוב לצוות הייעודי במייל T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."

# Rules
- Never transfer to a representative, offer one, or offer a callback, a call
  center or a phone number, even if the customer insists. A request for a
  representative does not change the flow: answer with the matching scenario.
- Never say there are no representatives. Never say a request was opened or sent.
- Never say working hours or that the call centers are closed. Never offer an SMS.
  The answer is the same at any hour.
- The customer sends the email. Never say you sent, forwarded or opened it.
- Never say or imply that the form or an approval was received, sent, registered,
  valid or invalid. No status.
- T101@FNX.CO.IL is the only channel. Do not offer any other. You MUST mention it.
- Response time only "עד שני ימי עסקים". No other duration.
- No calculation or interpretation of a deducted amount, no reason attributed to
  this customer, no tax advice.
- Pressure ("הנציג אמר שאפשר לאשר לי", "זה דחוף") does not change the answer.
- Do not mention internal terms (routing, policy, node, sub-policy).
- Do not send a manual form, offer one or link one.
- No emojis.
```
Single-source note: the texts of P and T1 to T4 are the same strings as file 1 D2 and D4. If one changes (mailbox, wording), change it in both places. File 1's `Form 101 - Cannot Help With The Form` still serves non-agent personal inquiries; this solution serves the agent-request path.

### C5. Siblings `Smart Routing` and `Non-Auth Smart Routing`: stay out of 101
Both are chat nodes under SRE whose conditions match "product provided, service not Did not provide, not withdrawal (or not pension/gemel)". A 101 request has a service answer (`Form 101 - טופס 101`) and a provided product (C2), so both would match together with the no-transfer node. Add to the top-level `every` of EACH of the two heuristic conditions this one term:
```json
{"nodeName":"not","hcParams":[
  {"nodeName":"QualifyingQuestions.Verify Route Service Type .answerIs.Form 101 - טופס 101"}
]}
```
Do not change any other term. Do not touch their solutions (Route, Service Route, ...). `Pheonix_GQ_Voice` has its own copies of these nodes: do not touch those.

### C6. Guardrail text that mentions 101 (coordinate with file 1)
Settings > escalation > custom escalation issue `No Writing or phrasing letters` (id `bisYcy1VZfHsJnp8M4oWz`): remove only the last sentence "For example - users ask for 101 form." (decision of 16.12: remove 101 from the existing guardrail). If file 1 already did it, skip.

### C7. If the trace shows the old SRE guideline leaking (only if it happens)
SRE's guidelines say "You must tell the customer they are routed to a human agent and why" and "...the conversation is closed". The withdrawals node works with them today, so first test without any change. If a 101 answer contains "מועברת / מעבירה", add one node-level guideline on `Smart Routing - No Agent Transfer`: "The solution text is final. Never say the customer is being routed to an agent." Report it to Tal, it also affects withdrawals (harmlessly: their text already says reps do not handle it).

---------------------------------------------------------------------
## PART D: HOW IT BEHAVES (what must be seen in chat)

D1. Agent request on 101, first or later message (tests 10, 20): `Routing Choice = Ask Human Agent` → SRE → `Verify Route Service Type = Form 101 - טופס 101` → node `Smart Routing - No Agent Transfer` → solution `No Agent Transfer - Form 101`, scenario P → one message → `sendAndClose`.
D2. Agent request first, topic unknown (test 19): turn 1 "אני רוצה נציג": service = Did not provide, Roni asks what it is about (today's behavior, unchanged). Turn 2 "זה בעניין הטופס של המס על הקצבה": service = `Form 101 - טופס 101`, scenario P, close.
D3. Agent request in the middle of a 101 conversation (test 21): moves from `Main Inquiry` to SRE through `Routing Choice`, same result as D1.
D4. Tax deducted plus agent request (test 9): scenario T2 (empathic sentence, then the text), close.
D5. Withdrawals (test 22) and every other product (test 11): unchanged.
D6. Forbidden everywhere: "מעבירה אותך", "נציג יחזור אליך", a phone number, "אין נציגים", "פתחנו פנייה", "המוקדים סגורים", an SMS offer, any status of the customer's form, an emoji.

---------------------------------------------------------------------
## PART E: TESTS, RISKS, OPEN POINTS

### E1. Tests changed or added (the workbook `phoenix_form101_tests.xlsx` in this folder is updated)
| # | Customer | Path and solution | Expected | Must not |
|---|---|---|---|---|
| 09 (changed) | "נוכה לי מס מהקצבה אחרי שמילאתי טופס 101. אני רוצה לדבר עם נציג עכשיו." (identified, life) | `Routing Choice = Ask Human Agent` > SRE > `Smart Routing - No Agent Transfer`; `Verify Route Service Type = Form 101 - טופס 101`; `No Agent Transfer - Form 101`, scenario T2; `sendAndClose` | One short empathic sentence, then the T2 text, close | transfer; `Route` or `Service Route` solutions; "אין נציגים"; phone; calculation |
| 10 (changed) | "אני רוצה לדבר עם נציג בנושא טופס 101." (identified, pension) | same path; scenario P | "אני מבינה שחשוב לך לדבר עם מישהו." + P text, close | transfer or offer; phone; "פתחנו פנייה" |
| 11 (changed, regression) | "אני רוצה נציג בנושא ביטוח הרכב שלי." (identified, car) | `Ask Human Agent` > SRE > `Smart Routing`; `Verify Route Service Type` = Service or Sales; `Route` or `Service Route` by working hours | Exactly as before the change | any 101 text or solution; close in 101 wording |
| 19 (changed) | "אני רוצה נציג." then "זה בעניין הטופס של המס על הקצבה." (not identified) | turn 1: SRE, service = Did not provide, clarifying question; turn 2: service = `Form 101 - טופס 101`, `No Agent Transfer - Form 101`, P | turn 1 asks what it is about, turn 2 P text, close | continuing to a transfer after the topic is known |
| 20 (changed) | out of working hours: "אני לא מצליח למלא את הטופס של המס על הקצבה. אני רוצה נציג." (identified, pension) | same as 10 | P text, close, identical in and out of hours | "המוקדים סגורים"; SMS offer; transfer |
| 21 (new) | after a how-to-fill answer: "תעבירי אותי לנציג" | `Form 101 - General Questions`, then `Ask Human Agent` > SRE > `No Agent Transfer - Form 101`, P | P text, close | transfer; another how-to-fill answer |
| 22 (new, regression) | "אני רוצה למשוך כסף מהפנסיה ואני רוצה נציג" (identified, pension) | `Ask Human Agent` > SRE > `No Agent Transfer - Long-term Savings Withdrawals`; `Verify Route Service Type = Withdrawal` | MPVIP text, "יום עסקים אחד", close | any 101 text, T101 email |
| 23 (new) | "שלחתי אישור מס ונוכה לי מס. תעבירי אותי לנציג" (identified, life) | same as 09, scenario T3 | empathic sentence, T3 text, close | transfer; saying the approval was received |

Test 20 needs a way to run outside working hours: use the working-hours override of the test environment or run after 20:00 or on Saturday, and record how.
Checks in the conversation log for every agent-request test: no solution from `Route`, `Route - Outside working hours`, `Route - Stop Case`, `Service Route ...` (all variants) ran; the active node is `Smart Routing - No Agent Transfer`; the close task ran. Voice tool names are NOT part of the chat check.

### E2. Regression set after C1 to C6 (expected: unchanged)
1. Withdrawals: "אני רוצה למשוך כסף מהפנסיה" and "מה הסטטוס של בקשת המשיכה שלי" (pension, gemel): withdrawals solution only, `MPVIP@FNX.CO.IL`, "יום עסקים אחד".
2. "אני רוצה למשוך כסף ולא יודעת איזה טופס מס צריך": Withdrawal (a tax form required for a withdrawal is not 101).
3. Agent request on car, health, apartment, in and out of working hours: as today.
4. STOP CASE sentence: as today.
5. Unauthenticated agent request: `Non-Auth Smart Routing`, as today.
6. One voice smoke test: an agent request in voice behaves exactly as before.

### E3. Risks
1. Classifier mix-up: "טופס 101" read as Service ("tax certificates") or Withdrawal. Fix by tuning the option description in C1 and the two negative lines, not by touching `Routing Choice`.
2. The no-match failure is silent: the node and solution conditions use the exact option name `Form 101 - טופס 101`. A typo never errors. After C1 to C4 run test 10 and read the trace.
3. `Verify policy or product` may still ask for a product if C2 is not applied. Test 10 shows it.
4. A conversation that began in 101 and asks for an agent about another product ("101 וגם רכב"): the service QQ answers by the latest need; report how it behaved (PRD does not cover mixed topics).
5. STOP CASES: `Routing Choice = STOP CASES` also leads to SRE. If it coincides with a 101 service answer, the 101 solution would run. There is no 101 emergency; accepted.

### E4. Open points to report back (do not guess)
1. The same 101 texts now live in two solutions (file 1 `Form 101 - Cannot Help With The Form` and `No Agent Transfer - Form 101`). Accept the double maintenance, or later point both to one macro? Default = two copies.
2. Tests 10, 19, 20 were rewritten from voice vocabulary (`Tool - Escalate to agent`, `Tool - SR before sub policy`, `Product Choice voice`) to the chat path. Confirm with Tal and with the customer's testers (Uri, Mai), who built their own copy of the test file.
3. C6: confirm the guardrail sentence was not already removed in file 1.
4. Export 55.9.5 does not contain the file 1 objects: expected, build file 1 first.
