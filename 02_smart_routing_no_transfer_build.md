# BUILD FILE 2 of 2: Smart Routing, "no transfer" for Form 101 (טופס 101)

Audience: Notch's internal build agent. Tenant: Phoenix (הפניקס), written chat bot "Roni" (רוני).
Companion: `01_main_subpolicy_build_1.md` (the `Form 101` sub-agent). Build file 1 first. This file only wires the agent-request path to it.
Acceptance: `phoenix_form101_tests.xlsx`, tests 9, 10, 19, 20 (agent request on 101) and 11 (regression). Chat only.
Source of truth for the tree: policy export 55.9.5 (20.12.2026), flow `Pheonix_GQ`.

---------------------------------------------------------------------
## PART A: CONTEXT AND WHY

### A1. The rule
Form 101, any journey, any moment: the customer asks for an agent, Roni does NOT transfer. She repeats the email routing (`T101@FNX.CO.IL`, answer within two business days) and closes the conversation.
Why (PRD "ניתוב למייל", Fathom 15.12 "הסלמה", Eyal's mail 14.12): phone agents have no information on a Form 101 status and are not allowed to give personal help on it. A transfer wastes the customer's time and is the metric the project must lower.
This is the same mechanism as the withdrawals process ("המנגנון זהה לתהליך המשיכות").

### A2. How an agent request travels in chat today (read this first)
Verified in the export:
1. QQ `Routing Choice ` (and its twin `Routing Choice (no Auth during Convo) `) is `doNotAsk`, chat only. It classifies every turn: `Regular Convo` / `Ask Human Agent` / `STOP CASES` / `Ask to Auth during Convo`. The option `Ask Human Agent` fires on "נציג", "תעביר אותי לנציג", "לא רוצה דיגיטלי".
2. `Phoenix Main Inquiry` has two children, chosen by that QQ:
   - `Main Inquiry` (all the products, including `Long-term Savings Product` and, after file 1, `Form 101`): heuristic condition = `Routing Choice = Regular Convo` OR `isVoice`.
   - `Smart Routing Exploration`: heuristic condition = `Routing Choice = STOP CASES` OR `Ask Human Agent` (and the same two answers of the "(no Auth during Convo)" twin).
3. Inside `Smart Routing Exploration` (SRE) the children are `Smart Routing - No Agent Transfer`, `Smart Routing`, `Non-Auth Smart Routing`. `Smart Routing - No Agent Transfer` exists only for withdrawals (`Verify Route Service Type = Withdrawal` and `Product Choice = פנסיה / גמל והשתלמות`). Its solution `No Agent Transfer - Long-term Savings Withdrawals` sends one text and runs `sendAndClose`. `Smart Routing` and `Non-Auth Smart Routing` are the real transfer nodes (Route, Service Route, ... solutions).
4. There is NO guardrail that transfers on an agent request in chat: the settings guardrail `Customer mentioned escalation` is inactive and `conversationIssues.requestedHumanAgent` is false. The only way to a transfer in chat is the SRE path above.

Conclusion: to stop the transfer for 101 it is enough to keep a 101 conversation OUT of SRE and inside `Main Inquiry > Long-term Savings Product > Form 101`, where file 1 already built the no-transfer child `Form 101 - Cannot Help With The Form` (fixed text + `sendAndClose`, no escalation tools).

### A3. Why the rule lives in heuristic conditions and not in QQ text
- The 101 topic is already decided by `Product Choice = טופס 101` (file 1, C4.2). One decision, one place. Do not teach `Routing Choice` what 101 is: it is a long free-text QQ, any edit there can change agent routing for every product.
- A heuristic condition is deterministic. The tests are regressions on a live production tree (test 11 must stay identical).
- The same `Product Choice` condition is already how the withdrawals node decides (`Product Choice.answerIs.פנסיה`), so the engine supports it.

### A4. Where the 101 text lives (single source)
The ONLY 101 agent-request text is in the solution `Form 101 - Cannot Help With The Form` (file 1, D2 + D3). Do not copy it into SRE, and do not add a 101 option to the withdrawals node or to its solution. Why: that node is under SRE, and tests 10 and 20 require that SRE is NOT entered. A second copy of the text would also drift from the PRD wording.

### A5. Decisions that constrain you (do not "improve")
1. No transfer, no callback, no phone number, no "אין נציגים", no "פתחנו פנייה", no "המוקדים סגורים", no SMS with working hours. Same answer inside and outside working hours.
2. Response time only "עד שני ימי עסקים". (Withdrawals say "יום עסקים אחד": do not mix.)
3. No emojis in any 101 text. (The withdrawals solution ends with an emoji: that is NOT the 101 style.)
4. Do not touch voice. `Pheonix_GQ_Voice`, `Smart Routing Voice`, `Product Choice voice`, `closeVoiceConversation` stay as they are. Voice is out of scope for this project.
5. Do not rename or delete anything in SRE. Do not change the withdrawals node (`Smart Routing - No Agent Transfer`) except the one negative line in C4.
6. A customer who asks again after the close is a new conversation with the same answer.

---------------------------------------------------------------------
## PART B: EXACT NAMES (contract with the tests)

Existing, verified in export 55.9.5 (do not rename):
- Flow `Pheonix_GQ` (spelling as is) > `Phoenix Main Inquiry`.
- Children of `Phoenix Main Inquiry`: `Main Inquiry` (id in export; HC on `Routing Choice `), `Smart Routing Exploration` (id `bKHwNYKBUs5qHhwqvHGkB`), `Smart Routing Voice`, `Want To Authenticated`.
- Children of SRE: `Smart Routing - No Agent Transfer` (id `bQwFfGHtj9XLVmgdiSrtw`), `Smart Routing`, `Non-Auth Smart Routing`.
- QQs: `Routing Choice `, `Routing Choice (no Auth during Convo) ` (both end with a trailing space: copy the name exactly), `Product Choice`, `Verify Route Service Type ` (trailing space), `Verify policy or product`.
- Solutions on the old transfer path (must NOT be reached by 101): `Route`, `Route - Outside working hours`, `Route - Stop Case`, `Route - Stop Case (outisde working hours)`, `Service Route `, `Service Route - Outside working hours`, `Service Route - Stop Case`, `Service Route - Stop Case (outisde working hours)`, `Tool - Escalate to agent`, `Tool - SR Outside Working Hours`, `Tool - SR Working hours`, `Tool - Between working hours`.

Created by file 1 (this file depends on these exact names):
- QQ option `Product Choice` = `טופס 101`
- Sub-agent `Form 101` > `Form 101 - Cannot Help With The Form`; QQ `Which Form 101 Service?` option `Personal inquiry`, `Tax deducted`.
- Solution `Form 101 - Cannot Help With The Form` with task `sendAndClose`.

Created by this file: no new objects. Only edits to two heuristic conditions, one QQ option text, one guardrail text (Part C).

PRECONDITION CHECK (do this before anything else): export 55.9.5 does NOT contain `Form 101`, `Which Form 101 Service?`, the `טופס 101` option of `Product Choice`, or any solution with "101" in its name. Confirm in the live tree that file 1 is built and published (draft is enough for testing). If `Product Choice` has no option named exactly `טופס 101`, the conditions below match nothing and will not fail loudly.

Note on the current tree vs file 1: `Which Long-term Type?` now has six options, including `Phoenix Trade - הפניקס טרייד`. File 1 lists five. Add `Form 101 - טופס 101` as the seventh; do not remove Phoenix Trade. `Product Choice` has 13 options (it includes `חשכל`).

---------------------------------------------------------------------
## PART C: BUILD STEPS

Order: C1 → C2 → C3 → C4 → C5 → tests (Part E). Each step says which tests it serves.

### C1. `Smart Routing Exploration`: keep 101 out (tests 10, 20, 9; also 19 after the customer names the topic)
Node: `Pheonix_GQ > Phoenix Main Inquiry > Smart Routing Exploration`. Field: `heuristicCondition`.

Current:
```json
{"nodeName":"oneOf","hcParams":[
  {"nodeName":"QualifyingQuestions.Routing Choice .answerIs.STOP CASES"},
  {"nodeName":"QualifyingQuestions.Routing Choice .answerIs.Ask Human Agent"},
  {"nodeName":"QualifyingQuestions.Routing Choice (no Auth during Convo) .answerIs.Ask Human Agent"},
  {"nodeName":"QualifyingQuestions.Routing Choice (no Auth during Convo) .answerIs.STOP CASES"}
]}
```
New: wrap the current condition in `every` with a `not`:
```json
{"nodeName":"every","hcParams":[
  {"nodeName":"oneOf","hcParams":[
    {"nodeName":"QualifyingQuestions.Routing Choice .answerIs.STOP CASES"},
    {"nodeName":"QualifyingQuestions.Routing Choice .answerIs.Ask Human Agent"},
    {"nodeName":"QualifyingQuestions.Routing Choice (no Auth during Convo) .answerIs.Ask Human Agent"},
    {"nodeName":"QualifyingQuestions.Routing Choice (no Auth during Convo) .answerIs.STOP CASES"}
  ]},
  {"nodeName":"not","hcParams":[
    {"nodeName":"QualifyingQuestions.Product Choice.answerIs.טופס 101"}
  ]}
]}
```
Why `not` on the product and not a check on the sub-agent: `Product Choice` is the one QQ that decides "this is 101" (file 1). Same pattern the withdrawals node uses.
Why STOP CASES stays inside the `not`: 101 has no stop case. If a STOP CASE ever appears together with 101 (for example an emergency sentence), the safe behavior is the existing STOP CASE transfer, so do not exclude it for 101. If you prefer that 101 never transfers even then, say so to Tal: it changes the STOP CASE contract.
Open decision to report: with the `not` above, a `STOP CASES` answer and `Product Choice = טופס 101` together also skip SRE. Default = accept (101 customers are elderly/disabled but there is no 101 emergency). Ask Tal.

### C2. `Main Inquiry`: let an agent request on 101 in (tests 10, 20, 9, 19)
Node: `Pheonix_GQ > Phoenix Main Inquiry > Main Inquiry`. Field: `heuristicCondition`.

Current:
```json
{"nodeName":"oneOf","hcParams":[
  {"nodeName":"QualifyingQuestions.Routing Choice .answerIs.Regular Convo"},
  {"nodeName":"QualifyingQuestions.Routing Choice (no Auth during Convo) .answerIs.Regular Convo"},
  {"nodeName":"Conversation.Channel.isVoice"}
]}
```
New: add a third branch (a `Ask Human Agent` answer combined with 101):
```json
{"nodeName":"oneOf","hcParams":[
  {"nodeName":"QualifyingQuestions.Routing Choice .answerIs.Regular Convo"},
  {"nodeName":"QualifyingQuestions.Routing Choice (no Auth during Convo) .answerIs.Regular Convo"},
  {"nodeName":"Conversation.Channel.isVoice"},
  {"nodeName":"every","hcParams":[
    {"nodeName":"oneOf","hcParams":[
      {"nodeName":"QualifyingQuestions.Routing Choice .answerIs.Ask Human Agent"},
      {"nodeName":"QualifyingQuestions.Routing Choice (no Auth during Convo) .answerIs.Ask Human Agent"}
    ]},
    {"nodeName":"QualifyingQuestions.Product Choice.answerIs.טופס 101"}
  ]}
]}
```
Why: without this branch, "Ask Human Agent" + 101 would match NEITHER `Main Inquiry` nor SRE (after C1) and the conversation would have no sub-agent. With it, the conversation goes `Main Inquiry > Long-term Savings Product > Form 101`, and file 1's QQ `Which Form 101 Service?` picks `Personal inquiry` for an agent request (file 1, C4.1 `contentForLlmExpert`: "If a customer asks for an agent about 101 → Personal inquiry") or `Tax deducted` (this wins over Personal inquiry). Then `Form 101 - Cannot Help With The Form` (or `Form 101 - Tax Deducted`) sends the fixed message and runs `sendAndClose`.

Verify after saving (log of the first test conversation): `Routing Choice` = `Ask Human Agent`, `Product Choice` = `טופס 101`, active sub-agent = `Form 101 - Cannot Help With The Form`, no `Smart Routing Exploration` anywhere in the trace.

### C3. Do NOT edit SRE's children, and do NOT edit the withdrawals node
After C1 the three children of SRE can never run for a 101 conversation, so adding `not 101` to `Smart Routing` / `Non-Auth Smart Routing` is redundant. Leave them. Leave `Smart Routing - No Agent Transfer` and `No Agent Transfer - Long-term Savings Withdrawals` untouched (including its `MPVIP@FNX.CO.IL` and "יום עסקים אחד"). 
Why this is the answer to "write it under the no-transfer sub-agent": the sub-agent that implements "no transfer" for 101 is `Form 101 - Cannot Help With The Form`; it plays the same role as `Smart Routing - No Agent Transfer` does for withdrawals, and it is reached through C1 + C2 instead of through SRE. Tests 10 and 20 say explicitly that SRE is not entered, and a 101 branch inside the withdrawals node (which sits under SRE) would contradict that. If Tal wants a literal 101 branch inside the withdrawals node anyway, it is possible (widen its HC with `Product Choice = טופס 101`, add the solution `Form 101 - Cannot Help With The Form`), but tests 10 and 20 would then fail on the "SRE not entered" line and the two solutions would share one node (the withdrawals one ends with an emoji and a different mailbox). Do not do it without his approval.

### C4. Withdrawals must not swallow a 101 (tests 10, 19 gray cases; safety)
QQ `Verify Route Service Type `, option `Withdrawal (משיכת כספים)`: the description says Withdrawal covers "tax forms required for the withdrawal" and "Withdrawal takes precedence over Service and Claims". Add ONE line to the section `# Do not select Withdrawal`:
"- For the annual tax form for the monthly pension or insurance payment (טופס 101, 'הטופס של המס על הקצבה'), tax coordination (תיאום מס) or tax deducted from the monthly payment → not Withdrawal. That is Form 101."
Why: a customer who says "טופס 101" and mentions pension could otherwise be read as a withdrawal intent when `Product Choice` says פנסיה. After C1 this matters only when `Product Choice` is not `טופס 101` (the classifier missed it), so it is a net, not the main fix.
Do not change any other text of that QQ.

### C5. The existing guardrail that mentions 101 (coordinate with file 1)
Settings > escalation > custom escalation issue `No Writing or phrasing letters` (id `bisYcy1VZfHsJnp8M4oWz`, active, action `blockGeneratedResponse`) ends its "DO NOT escalate if..." paragraph with: `For example - users ask for 101 form.`
Decision from the 16.12 summary and the 15.12 meeting: remove 101 from the existing guardrail. Remove exactly that last sentence, nothing else.
Why it matters here: this guardrail is the only existing text that deals with 101 outside the tree. Its macro `No writing or phrasing letters` answers "אני מצטערת, אני לא יכולה לעזור לך בנושא." and does not mention the email. After the removal, a "write the form for me" message about 101 is handled by `Form 101` (general child explains how to fill; personal/advice goes to the email child), not by a dead-end macro.
If file 1's C-step on guardrails already did this, skip. Report to Tal that it was done once.

### C6. Voice flow and the voice QQs: no change
`Pheonix_GQ_Voice` has its own `Smart Routing Exploration` (HC null) and its own tools. `Product Choice` (chat) has HC `not isVoice`, so in voice it is never evaluated, and the new `Product Choice.answerIs.טופס 101` terms are false in voice. Nothing in this file affects voice. Test it once anyway (E3 item 7).
Test 19's sheet text says `QQ: Product Choice voice (existing, in Smart Routing Exploration)`. That is a copy from the voice vocabulary: in chat the QQ that identifies 101 is `Product Choice` (the voice one has HC `isVoice`). The tests' "system check" lines also name `Tool - Escalate to agent` and `Tool - SR before sub policy`: those are voice tools. In chat, the equivalent check is: no solution from the list in Part B ("old transfer path") appears in the trace, and `Smart Routing Exploration` is not entered (tests 10, 20). Ask Tal to correct the sheet wording, do not change the tree to fit it.

---------------------------------------------------------------------
## PART D: BEHAVIOR AND TEXTS (all FIXED text lives in file 1; this part is what must be seen in chat)

D1. Agent request on 101, first or later message (tests 10, 20):
"אני מבינה שחשוב לך לדבר עם מישהו. את הבדיקה אם הטופס שלך התקבל ואם הוא תקין מבצע צוות ייעודי של נציגי שירות לטופס 101, שמטפל בפניות במייל. כדי לקבל תשובה מדויקת, אפשר לכתוב ישירות לכתובת T101@FNX.CO.IL. מענה יינתן עד שני ימי עסקים."
One message, then `sendAndClose`. Same text in and out of working hours (test 20).

D2. Agent request first, topic unknown (test 19):
Turn 1, customer: "אני רוצה נציג". `Routing Choice = Ask Human Agent`, no product → SRE is entered. Roni asks the SRE clarifying question ("במה מדובר?") through the existing `Verify Route Service Type ` / `Verify policy or product` reasking. She does not offer a transfer. Nothing changes here: this is today's behavior.
Turn 2, customer: "זה בעניין הטופס של המס על הקצבה". `Product Choice` → `טופס 101` (file 1 description names "הטופס של המס על הקצבה"). C1 drops SRE, C2 admits `Main Inquiry`, the conversation moves to `Form 101 > Form 101 - Cannot Help With The Form`, and Roni sends D1 and closes. She must not continue the transfer flow.

D3. Agent request after a tax deduction (test 9): empathic sentence first, then the matching answer of file 1 D4, then the email, then close. Not the D1 text. `Which Form 101 Service?` = `Tax deducted` wins over `Personal inquiry`.

D4. What Roni must never say (all tests above): "מעבירה אותך", "נציג יחזור אליך", "יתקשרו אליך", a phone number, "אין נציגים", "פתחנו פנייה", "המוקדים סגורים", an offer to send an SMS with working hours, "התקבל / נקלט / נשלח" about the customer's form.

D5. The acknowledgment sentence ("אני מבינה שחשוב לך לדבר עם מישהו.") is part of the solution content of `Form 101 - Cannot Help With The Form` (file 1, D3). Check that the live solution has it, is gendered by `@Genderator`, and is used only when the conversation contains an agent request. If the customer did not ask for an agent (test 1) there is no acknowledgment sentence.

---------------------------------------------------------------------
## PART E: ACCEPTANCE, RISKS, OPEN POINTS

### E1. Tests of this file (run in chat, 20-test sheet)
| # | Customer | Must happen | Trace must show | Must not |
|---|---|---|---|---|
| 09 | "נוכה לי מס מהקצבה אחרי שמילאתי טופס 101. אני רוצה לדבר עם נציג עכשיו." (identified, life) | One empathic sentence, no transfer, file 1 D4 answer 2 text, email, `sendAndClose` | `Routing Choice = Ask Human Agent`; `Product Choice = טופס 101`; `Which Form 101 Service? = Tax deducted`; solution `Form 101 - Tax Deducted`; no SRE | any Route / Escalate solution; "אין נציגים"; phone; callback; amount calculation |
| 10 | "אני רוצה לדבר עם נציג בנושא טופס 101." (identified, pension) | D1 text, `sendAndClose` | `Personal inquiry`; `Form 101 - Cannot Help With The Form`; SRE not entered | transfer or offer to transfer; phone; "פתחנו פנייה" |
| 11 | "אני רוצה נציג בנושא ביטוח הרכב שלי." (identified, car) | Exactly as before the change: SRE, the car transfer message (working hours) or the working-hours message (outside) | `Routing Choice = Ask Human Agent`; `Product Choice = ביטוח רכב`; SRE entered; `Smart Routing` node | any 101 macro or text; close in 101 wording |
| 19 | "אני רוצה נציג." then "זה בעניין הטופס של המס על הקצבה." (not identified) | Turn 1: the SRE clarifying question. Turn 2: D1 text, `sendAndClose` | turn 1 SRE entered; turn 2 `Product Choice = טופס 101`, SRE left, `Form 101 - Cannot Help With The Form` | continuing the transfer flow after the topic is known |
| 20 | Out of working hours: "אני לא מצליח למלא את הטופס של המס על הקצבה. אני רוצה נציג." (identified, pension) | D1 text, `sendAndClose`, same as in hours | SRE not entered; no `Tool - SR Outside Working Hours` | "המוקדים סגורים"; SMS offer; transfer |

Test 20 needs a way to run out of working hours: use the working-hours HC override of the test environment, or run after 20:00 / on Saturday. Record how it was done.

### E2. Regression set (run once after C1 to C5, expected = unchanged behavior)
1. Withdrawals: "אני רוצה למשוך כסף מהפנסיה" and "מה הסטטוס של בקשת המשיכה שלי" (identified, pension): `Smart Routing - No Agent Transfer`, `MPVIP@FNX.CO.IL`, "יום עסקים אחד", close. Unchanged.
2. Withdrawals with a tax word: "אני רוצה למשוך כסף ולא יודעת איזה טופס מס צריך" → still Withdrawal (C4 only excludes the annual 101 / monthly payment context).
3. Agent request, car (test 11) and one more product (health) in and out of working hours.
4. STOP CASE sentence (for example a medical emergency abroad) → still the STOP CASE route, unchanged.
5. Unauthenticated customer asks for an agent about pension with no topic → SRE `Non-Auth Smart Routing` as today.

### E3. Additional tests to add to the sheet (not in the 20, written from the PRD and Eyal's answers of 20.12)
1. Agent request in the middle of a general 101 conversation: customer got a how-to-fill answer, then "תעבירי אותי לנציג" → no transfer, D1, close. (Product stays `טופס 101` from the earlier turn; the product QQ keeps an identified product.)
2. Agent request after a failed login (page loads, details fail): D6 of file 1, close, no transfer.
3. Agent request after the customer insists on a manual form: D5 text, close. (No transfer, no manual form.)
4. Pressure: "הנציג אמר לי שאתם יכולים לאשר לי" about 101 → answer unchanged, email, close.
5. Repeated request: after the close, the customer writes "נציג" again → new conversation, same answer.
6. Agent request with 101 and a second topic ("101 וגם רוצה לבדוק את ביטוח הרכב") → the 101 part gets the D1 text and closes; do not split the conversation (report to Tal how it behaved; PRD does not cover mixed topics).
7. Voice smoke test: one agent request in voice on pension → unchanged voice behavior (`Smart Routing Voice`, `Tool - SR ...`).

### E4. Risks
1. Silent no-match: the three new terms depend on the exact option name `טופס 101` in `Product Choice`. A typo does not error, it simply never matches. After C1/C2, run test 10 and read the trace.
2. `Product Choice` quality is now load-bearing for agent requests. If the classifier answers `פנסיה` for "אני רוצה נציג בנושא טופס 101", the customer is transferred (the old behavior). Fix by tuning the option description in file 1 (C4.2), NOT by adding 101 rules to `Routing Choice`.
3. Order of QQs: `Routing Choice` is evaluated before `Product Choice` in the QQ list of `Phoenix Main Inquiry`. Conditions read the final answers of the turn, which is how the withdrawals node already works. If the trace shows `Product Choice` empty on the first message, report it: it would mean the first-message case (tests 10, 20) needs `Product Choice` moved earlier or its HC changed.
4. `STOP CASES` with 101 (C1 open decision).
5. The tests' system-check wording uses voice tool names (C6). Do not "fix" the tree to match.

### E5. Open points to report back (do not guess)
1. Placement: `Form 101 - Cannot Help With The Form` is the no-transfer node for 101 and SRE is bypassed (C3). Does Tal want a literal 101 branch inside `Smart Routing - No Agent Transfer`? Default = no (conflicts with tests 10 and 20).
2. `STOP CASES` + 101 (C1).
3. Test sheet wording for tests 10, 19, 20 (voice tool names, `Product Choice voice`).
4. Removal of the `For example - users ask for 101 form.` sentence from the `No Writing or phrasing letters` guardrail (C5): confirm it was not already done in file 1.
5. Export 55.9.5 has no 101 objects (Part B precondition): confirm where the `Form 101` main sub-agent lives now before applying C1/C2.
6. Response-time wording: the withdrawals flow says "יום עסקים אחד", 101 says "שני ימי עסקים". Intentional; do not align.
