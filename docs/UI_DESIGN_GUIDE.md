# Biggan Bari: Page-by-Page UI Design Guide (frontend only)

Use this guide to design each screen in order. No backend: every value shown is placeholder data, and every button just links to the next screen. Build one page at a time, check it against the **Done when** list, then move on.

Canvas: **390 × 844 px** (Android portrait), the same as the current `frontend-mockup/`. Language: **Bangla first**, English only for formulas and units.

---

## 0. How to use this guide

1. Read sections 1 to 4 once. They are the rules that apply to every page.
2. Design pages in the order of section 6. Each one reuses parts from the pages before it.
3. For each page, copy its **image prompt** (section 7) into your image tool for the background art, then lay the UI on top using section 3's components.
4. Mission scenes marked **[NEEDS APPROVAL]** are ideas only. Approve or replace them before drawing.

---

## 1. Art direction

### 1.1 The look in one line
A **soft 3D chibi world on a tiny round planet**, in the style of the cosy game *Petit Planet*: smooth clay-like 3D shapes, big-headed chibi characters with large glossy eyes, soft light, glowing particles, and a grassy globe whose horizon curves away. Bangladesh's tea stalls, rickshaws, bridges and factories sit on that globe.

**Take the style only.** Do not copy that game's characters, logo, UI, title font or scenes. Our cast and places are Bangladeshi and our own. The old files in `frontend-mockup/` are a reference for **layout and flow only**; their flat brown-outlined look is replaced.

### 1.2 Style rules (keep these the same on every screen)
| Rule | Value |
|---|---|
| Rendering | Soft 3D (or 2D painted to look 3D). Smooth, rounded, clay/vinyl-toy surfaces. **No thick outlines** |
| Shading | Soft gradient shading with a bright rim light; gentle ambient-occlusion shadow where objects touch the ground |
| Camera | Fixed 3/4 view about 25–30° down, slight close-up on characters; no rotation in Round 1 |
| Planet curve | Ground bends away at the top, so the horizon is a visible arc |
| Light | Warm key light from top left; cool fill from the sky. Times of day: bright morning, golden dusk, starry night |
| Characters | Chibi proportions: head ≈ ½ of total height. Large eyes with 2 white highlights, small nose, rosy cheeks, chunky hair clumps |
| Glow | Floating glowing flowers, fireflies and sparkles; also used to reward right answers |
| Depth | Soft depth-of-field: background slightly blurred, foreground sharp |
| Motion | Gentle bobbing idles (1.5–3 s), squash-and-stretch on taps. Respect "reduce motion" |

### 1.3 Colour palette
| Role | Hex | Use |
|---|---|---|
| Night sky | `#14203A` → `#2C4E63` | Dusk/night backgrounds |
| Day sky | `#9FD8EE` → `#E6F6F1` | Day backgrounds |
| Grass | `#6FBF5A` / `#3E8F4A` (shade) | Planet ground |
| Glow yellow | `#FFE98A` | Glowing flowers, sparkles, lanterns |
| Cream panel | `#FBF5E6` | Cards and panels (white 3 px inner border, soft shadow) |
| Text navy | `#24304A` | All text (no brown outlines) |
| Action green | `#5CC26B` | Main button |
| Coin gold | `#FFC94A` | Coins, selected state |
| Soft red | `#F06A5A` | Wrong answer, mistake tags |
| Bot teal | `#36B5AE` | Bondhu Bot |
| Physics blue | `#5B9BE0` | Physics book |
| Chemistry orange | `#F0954A` | Chemistry book |

### 1.4 Type
- Font: **Baloo Da 2** (Bangla + Latin), weights 600 / 700 / 800.
- Sizes: screen title 18–22, body 14–16, small labels 11.5–12. Never below 11.
- Big white text on buttons uses the dark outline effect (`.ol` class in the mockup).
- Numbers in Bangla digits (`toLocaleString('bn-BD')`), formulas in Latin (`T = 2π√(L/g)`).

---

## 2. The cast: Bangladeshi characters (funny, never mean)

The humour is **gentle sarcasm**: characters say cheeky, relatable things, like an uncle teasing you at the tea stall. Rule: **we laugh with them, never at them.** No jokes about poverty, religion, skin colour, region or body. The poor or working character is always the smart one in the end.

| Character | Look | Personality and role | Example line (Bangla) |
|---|---|---|---|
| **Bondhu Bot** (guide) | Small boxy robot, teal body, green-screen face, yellow ears, red antenna bulb (keep the mockup's design) | Your friend. Never gives the answer, only hints. A bit dramatic | "উত্তর বলে দিলে তো তুমি বিজ্ঞানী হবে না, আমি হব!" |
| **Lungi Kaka** | Checked lungi, vest (genji), gamchha on shoulder, big moustache, always holding a cup of cha | Lazy-wise uncle at the tea stall. Gives entry-scene revision questions. Pretends he knows everything | "আমি ৪০ বছর ধরে চা খাই, আমাকে ভর আর ওজনের তফাত শেখাবে?" |
| **Rickshaw Mama** | Colourful painted rickshaw, towel headband, skinny strong legs, bell | Motion and speed expert (physics ch. 2). Races buses in traffic | "বাস ৬০ কিমি/ঘণ্টায় চলে, কিন্তু জ্যামে আমার গড় বেগ বেশি!" |
| **Tong Dokani** | Tiny tea shop (tong), kettle, biscuit jars, radio | Measurement and units joke (ch. 1). Measures sugar "চোখের আন্দাজে" | "এক চামচ চিনি মানে কত গ্রাম? সেটা মাপার দিন আজ।" |
| **Engineer Apa** | Hard hat, safety vest, clipboard, sharp eyes | Mission boss at factories, bridges, power plants. Strict but kind | "হিসাব ভুল হলে ব্রিজ নয়, মিম হবে।" |
| **Pagla Scientist Bhai** | Messy hair, lab coat over panjabi, cracked glasses | Virtual Lab host. Experiments go "boom" (cartoon smoke only) | "ভয় নেই, শেষবার শুধু ভুরু উড়ে গিয়েছিল।" |
| **Nanu** | White sari, glasses on nose, paan box | Folafol Jachai (assessment) examiner. Cannot be fooled by a lucky guess | "উত্তর ঠিক, কারণ ভুল? নানুকে ফাঁকি দেওয়া যায় না।" |
| **Mitu** (player avatar default) | Class 9 girl, school uniform, two plaits, backpack | The student. Also offer a boy avatar and 3 skin tones | (no lines, she is you) |
| **Waste Golem** | Purple blob made of leftover gas cylinders (from the factory mockup) | Grows when you waste reactants or energy. Shrinks when you get the ratio right | "হা হা! আরো অপচয় করো, আমি বড় হব!" |

Background extras (no lines, just life): cows on the road, hens, a crow on a wire, a ferry with "ঢাকা–বরিশাল" painted on it, a bus with a "ধীরে চলুন" sticker, a CNG auto, a banana seller, kids playing cricket with a brick wicket.

---

## 3. Shared UI components (design these once, reuse everywhere)

Use the soft style in `frontend-mockup/assets/css/soft.css`: cream rounded panels with a white inner border and a soft drop shadow, pill-shaped buttons with a glossy top highlight, navy text, no wood or brown outlines. (Where the table below says "wood" or "plank", read "soft cream panel".)

| Component | Description |
|---|---|
| **Top bar** | Round wood back button (46 px) + plank title (title + small red subtitle) + coin chip on the right |
| **Hotbar** (bottom nav) | Wood strip, 5 slots: মানচিত্র · ল্যাব · ভুলের খাতা · বিজ্ঞানী · শিক্ষক. Active slot is gold |
| **Plank card** | `#F7E7C4` panel, 3 px outline, inset bottom shadow. Holds text and questions |
| **Big button** | 54 px tall, green, white outlined text, icon on the left. One per screen |
| **Round +/− buttons** | 40 px, for changing numbers (length, mass, feed) |
| **LCD value box** | Dark green screen `#24361F`, light green digits. Shows live values |
| **Bot bubble** | Plank bubble with teal "বন্ধু বট" label + 1–2 lines. Has a small hint-level dots row (●○○○) |
| **Character speech card** | Like the bot bubble but with the character's face on the left and their name colour |
| **Answer option** | Full-width plank button. States: normal / selected (gold) / right (green) / wrong (red) |
| **Number input** | Plank input + unit chip (m, s, kg, N, J) on the right |
| **Formula chip** | Small gold chip showing a formula once it is "unlocked" |
| **Progress bar** | Dark brown track, gold fill, green "gain" segment |
| **Lock badge** | Grey plank with 🔒 for locked chapters |
| **Toast** | Small plank that slides from top: "ভুলের খাতায় যোগ হলো" |

Every component needs these states drawn: normal, pressed, disabled, and for answers: right and wrong.

---

## 4. App flow (the learning loop)

```
Splash → Profile pick → Home Planet → Pick a book (Physics / Chemistry)
      → Chapter Road → [Entry Scene, from chapter 2 on] → Mission Scene
      → Predict → Run & Result → Explain why → Folafol Jachai (exit ticket)
      → Mastery Result → next chapter unlocks
Side doors: Virtual Lab · Mistake Notebook · Bondhu Bot chat · Teacher report · Settings
```

Unlock rule shown in the UI: a chapter opens only when the previous chapter's Folafol Jachai is passed. The Entry Scene must be passed to start the mission.

---

## 5. Physics and chemistry chapter map (pilot, chapters 1–4)

NCTB Class 9–10 chapter titles (check against your copy of the book before final art).

| # | Physics | Chemistry |
|---|---|---|
| 1 | ভৌত রাশি ও পরিমাপ (Physical quantities and measurement) | রসায়নের ধারণা (Concept of chemistry) |
| 2 | গতি (Motion) | পদার্থের অবস্থা (States of matter) |
| 3 | বল (Force) | পদার্থের গঠন (Structure of matter) |
| 4 | কাজ, ক্ষমতা ও শক্তি (Work, power and energy) | পর্যায় সারণি (Periodic table) |

### Mission scene ideas [NEEDS APPROVAL]
Real Bangladeshi places as inspiration. Story numbers will be set later from the dataset; the art only needs the place and the props.

| Chapter | Physics scene | Chemistry scene |
|---|---|---|
| 1 | **Tong Dokani's measuring mess**: tea stall + Karwan Bazar scale; units, significant figures, density of sugar/water | **Lungi Kaka's kitchen lab**: rusting tin, boiling rice, which changes are chemical |
| 2 | **Rickshaw vs bus on Mirpur Road / Dhaka Metro Rail**: speed, velocity, acceleration, distance-time graph | **Shitalakshya river and Ghorasal**: ice, water, steam; diffusion of smells at the fish market |
| 3 | **Padma Bridge construction**: crane forces, friction, Newton's laws, momentum of a launch at the ghat | **Chittagong ship-breaking yard**: atoms, isotopes, electron arrangement of iron |
| 4 | **Kaptai hydroelectric dam**: work, power, potential and kinetic energy, efficiency | **Element bazaar**: a market where each shop is a periodic-table group |

**Entry scenes** (short, 3–5 questions, revision only): set at **Lungi Kaka's tea stall** every time, so it feels familiar. Kaka asks questions from the earlier chapters while the radio plays and a cat steals his biscuit.

---

## 6. Pages, in build order

Each page lists: **Purpose · Layout (top → bottom) · Bangladeshi touches · Interactions · States · Done when.**

### P01. Splash / loading
- **Purpose:** First impression while offline data loads.
- **Layout:** Full-screen tiny planet slowly turning (2.5D), river curling round it. Logo "বিজ্ঞান বাড়ি" in big outlined letters on a wooden sign. Loading bar = a rickshaw moving along a road.
- **Bangladeshi touches:** Shapla flower, boats on the river, a red-green kite in the sky.
- **Interactions:** None. Auto-advances.
- **States:** Loading, "ইন্টারনেট ছাড়াই চলবে ✓".
- **Done when:** Logo readable, rickshaw loader looks fun, nothing to tap.

### P02. Profile pick (shared family phone)
- **Purpose:** Several students share one phone.
- **Layout:** Title "কে পড়বে আজ?". Grid of 2–4 avatar cards on a courtyard (uthon) background, each with name + class. "+ নতুন প্রোফাইল" card. Small "শিক্ষক মোড" link at the bottom.
- **Bangladeshi touches:** Avatars sit on a madur (mat); a hen walks across.
- **Interactions:** Tap a card → Home Planet. "+" → avatar maker (choose girl/boy, skin tone, uniform colour, name).
- **Done when:** Big tap targets (min 72 px), works with 1 or 4 profiles.

### P03. Home Planet (dashboard)
- **Purpose:** Main hub; pick a book.
- **Layout:** Top bar (avatar, name, coins, streak flame). Centre: the tiny planet with **two islands**: blue **Physics island** (bridge, dam, power lines) and orange **Chemistry island** (factory, chimneys, test tubes). Lungi Kaka's tea stall sits between them. Below: "আজকের মিশন" card (continue where you left off). Hotbar at the bottom.
- **Bangladeshi touches:** Padma river between the islands, a launch ferry, Rickshaw Mama riding round the planet edge.
- **Interactions:** Tap an island → Chapter Road for that book. Tap the tea stall → quick revision.
- **States:** First visit (Bondhu Bot pops up: "কোন বই দিয়ে শুরু করবে?"), returning user.
- **Done when:** It is obvious in 2 seconds that there are two books to choose.

### P04. Chapter Road (one per book)
- **Purpose:** Show chapters 1–4 as a path.
- **Layout:** Winding road on the island (like the journey map in `journey.html`). Four stops, each a small building for its scene. Each stop shows: chapter number, title, mastery ring (0–100%), lock or tick. Between stops: a small tea-stall icon = Entry Scene.
- **Bangladeshi touches:** Road signs in Bangla, a bus stuck in jam, a cow sitting in the middle of the road that you have to "go round".
- **Interactions:** Tap an open stop → chapter intro sheet (what you will learn, formulas list, "শুরু করো").
- **States:** Locked (grey + 🔒), open, in progress (gold ring), mastered (green ring + star), provisional (dotted ring).
- **Done when:** Locked vs open vs done is clear without reading.

### P05. Chapter intro sheet
- **Purpose:** Short preview before a mission.
- **Layout:** Bottom sheet over the road. Scene thumbnail, chapter title, 3 learning goals, formula chips (greyed, they unlock while playing), time estimate "~২৫ মিনিট", big button "মিশনে চলো".
- **Done when:** Fits without scrolling.

### P06. Entry Scene: Lungi Kaka's tea stall (chapter 2 onward)
- **Purpose:** Revise earlier chapters before the new one.
- **Layout:** 2.5D tea stall background. Lungi Kaka on a bench with cha. Speech card at top with his question. Below: answer options or a number input. Progress dots (১/৫). Bot bubble for hints.
- **Bangladeshi touches:** Kettle steam, biscuit jars, a radio playing, a "বাকি চাহিয়া লজ্জা দিবেন না" sign on the stall.
- **Interactions:** Answer → Kaka reacts (right: sips tea proudly "হুম, ঠিক আছে"; wrong: chokes on tea, then a hint).
- **States:** Question, right, wrong + hint, passed ("যাও, মিশনে যাও!"), failed (go back to the earlier chapter's notebook).
- **Done when:** It feels like a short, funny quiz, not a test.

### P07. Mission Scene (main interactive screen)
- **Purpose:** Apply this chapter's formulas in a real place. This is the most important page.
- **Layout (same frame for every mission, like `factory.html`):**
  1. Top bar: back, scene title + "মিশন ২ · গতি · পদার্থবিজ্ঞান", coins.
  2. Big 2.5D scene (top ~60%) that **reacts live** to the numbers (bridge bends, rickshaw speeds up, dam turbines spin, waste golem grows).
  3. Control stations placed **on** the scene objects (round +/− buttons with LCD values, or sliders).
  4. Character speech card (Engineer Apa gives the task).
  5. Bot bubble (hint level dots).
  6. Bottom wood panel: formula strip, live output bar, big button "আগে অনুমান, তারপর চালাও".
- **Bangladeshi touches:** Different for each scene (see section 5). Always add one funny extra, e.g. a man selling jhalmuri on the bridge site.
- **States:** Exploring, values out of range (red LCD), target hit (confetti + golem shrinks).
- **Done when:** A student can tell what to change and what it affects without reading the bottom panel.

### P08. Predict (before running)
- **Purpose:** Commit to a guess first.
- **Layout:** Blurred scene behind (like `predict.html`). Plank sheet: question 1 (multiple choice with icons), question 2 (number with +/− and unit), formula reminder tip, "ঠিক অনুমান + ঠিক কারণ = দক্ষতা" tip, big button "জমা দাও ও চালাও".
- **Done when:** Cannot continue without choosing; the guess is visible on the next screen.

### P09. Run animation
- **Purpose:** Show the result happening.
- **Layout:** Full scene, no panels. 3–5 s animation (truck loads urea, rickshaw crosses finish line, turbine lights a village). Skip button in a corner.
- **Bangladeshi touches:** Village lights turn on one by one; a kid cheers "কারেন্ট আসছে!".
- **Done when:** Ends on a clear freeze frame with the final number.

### P10. Result + Explain why
- **Purpose:** Compare guess vs real, then give a reason.
- **Layout (like `result.html`):** "তুমি বলেছিলে / আসলে হলো" side-by-side cards. "কেন?" card with 4 reason options. One-line written box ("শিক্ষক পড়বেন, অ্যাপ নম্বর দেবে না"). Bot bubble.
- **States:** Right answer + right reason (green), right answer + wrong reason ("লাকি" tag, yellow), wrong (red + notebook toast).
- **Done when:** The "লাকি" state is visually different from "right".

### P11. Bondhu Bot panel (overlay, any screen)
- **Purpose:** Curiosity questions and hints.
- **Layout:** Slides up from the bottom to 60% height. Bot at the top left, chat bubbles, a hint ladder bar with 4 steps: **ইশারা → ইঙ্গিত → উদাহরণ → সমাধান**. Each step is a button that unlocks the next. Below: 3 "কেন?" curiosity chips (e.g. "পানিতে H:O কেন ২:১, ১:২ নয়?"). Text input (offline: only the chips work; typing shows "ইন্টারনেট লাগবে" note).
- **States:** Curiosity mode (teal), mistake mode (red border, "তোমার ভুলটা কোথায় দেখো"), full solution opened (warning: "এই টপিক এখনো সম্পূর্ণ হবে না").
- **Done when:** It is clear that opening the full solution has a cost.

### P12. Folafol Jachai (exit ticket)
- **Purpose:** Prove understanding with no game help.
- **Layout:** Plain, calm screen (no game scene, a soft paper background). Nanu at the top with glasses. Header "ফলাফল যাচাই · খেলার সাহায্য ছাড়া". Question card with type tag (অনুমান / যদি এমন হয় / কারণ বলো / ভুল খুঁজে বের করো / পরীক্ষার ফল ব্যাখ্যা). The four NCTB parts ক খ গ ঘ shown as badges. Answer area changes by type: options, number + unit, short text, or "find the error" where the student taps the wrong line in a worked solution.
- **Bangladeshi touches:** Nanu's paan box on the desk; she peeks over her glasses when you pause too long.
- **States:** Answering, checking, done.
- **Done when:** No hint button anywhere on this screen.

### P13. Mastery result
- **Purpose:** Show the chapter score.
- **Layout:** Big circular mastery meter (provisional, dotted). Breakdown: exit ticket E, transfer T, review R ("এক সপ্তাহ পরে"). Label: সম্পূর্ণ / শিখছে / সাহায্য দরকার. Mistakes added to notebook (count). Buttons: "পরের অধ্যায়" (if unlocked), "ভুলের খাতা".
- **Bangladeshi touches:** If passed, Lungi Kaka throws a fake firework from the tea stall ("পটকা!"). If not, Rickshaw Mama: "জ্যামে পড়েছ, সমস্যা নেই, আবার চলো।"
- **Done when:** It is clear the score is provisional until the review.

### P14. Virtual Lab hub
- **Purpose:** Pick an experiment.
- **Layout:** Pagla Scientist Bhai's courtyard lab (like `lab.html`'s uthon). A shelf of experiment cards grouped by book and chapter, each with icon, name, "অপরিহার্য" or "পরে আসবে" tag, star if done.
- **Done when:** Pilot experiments stand out from postponed ones.

### P15. Lab bench (one experiment)
- **Purpose:** Fair-test experiments.
- **Layout (like `lab.html`):** 2.5D bench with apparatus as tappable objects. Blackboard with the prediction question. Variable controls (+/−, weights to pick). Stopwatch / meter readout. Data table in a notebook on the mat. Graph button (plots a simple chart). Formula chip that unlocks when the rule is discovered.
- **States:** Unfair test warning ("একবারে একটা জিনিস বদলাও"), discovery badge.
- **Done when:** The student can see each trial in the table.

### P16. Mistake Notebook (ভুলের খাতা)
- **Purpose:** Every mistake with its reason and fix.
- **Layout:** Lined exercise-book page (like `notebook.html`). Tabs: সব / পদার্থ / রসায়ন + chapter filter. Each entry: tag, date, what I did, wrong idea, right idea (green), retry button. "এই সপ্তাহে ভুল ঠিক করো" quiz banner. PDF button.
- **Bangladeshi touches:** Doodles in the margin (a boat, a cricket bat), a coffee-ring stain from Kaka's tea.
- **Done when:** Prints cleanly as a PDF (no game UI).

### P17. Teacher report (one page)
- **Purpose:** Class view for the teacher.
- **Layout:** Keep `teacher.html`: class header, topic mastery bars (3 colours), top 5 mistakes with one action each, QR share box, PDF button. Add a book switch (পদার্থ / রসায়ন) and chapter filter.
- **Done when:** Readable when printed on A4, black and white.

### P18. Settings and offline packs
- **Purpose:** Manage storage and profiles.
- **Layout:** List of chapter packs with size ("~১৮ MB"), downloaded tick, delete button. Sound on/off, reduce motion, text size, language note. Privacy line: "তোমার তথ্য এই ফোনেই থাকে".
- **Done when:** Storage use is clear.

### Later (design only after the pilot)
Scientist Journey (`journey.html`), parent view one-liner, challenges, Creator Studio.

---

## 7. Image prompts for background art

Base style text to paste at the start of every prompt:

> *Cosy soft 3D render, tiny round grassy planet with a curved horizon, smooth clay-like rounded shapes, no outlines, soft warm key light and cool sky fill, gentle ambient occlusion, glowing floating flowers and fireflies, shallow depth of field, chibi game art in the style of cosy life-sim games, Bangladeshi setting, original design, no text, no logos, mobile game background, portrait 390x844.*

Then add the scene:

| Page | Add to the prompt |
|---|---|
| P01 Splash | tiny round green planet, river circling it, wooden boats, shapla flowers, kite in sky |
| P03 Home | two islands on a small planet, blue island with a bridge and dam, orange island with a fertiliser factory, tea stall between them, river with a ferry |
| P04 Road (Physics) | winding village road with four small landmarks: tea stall, busy Dhaka road with rickshaws, big bridge under construction, hydroelectric dam on a lake |
| P06 Entry | small tin-roof tea stall, wooden bench, kettle steam, glass biscuit jars, old radio, a cat |
| P07 examples | (a) Dhaka road with rickshaw, bus and metro rail above; (b) large river bridge under construction with cranes; (c) dam with turbines and power lines to a village |
| P12 Folafol | calm paper desk, old wooden table, glasses, paan box, soft light, very simple |
| P14 Lab | village courtyard lab, bamboo pendulum stand, wooden table, brass weights, chalkboard |

Characters: generate each on a plain background first, then remove the background, so they can be reused in any scene. Prompt: *"[character description from section 2], soft 3D chibi character, head half of body height, big glossy eyes with highlights, rosy cheeks, smooth clay-like shading, no outlines, friendly expression, full body, plain white background."*

---

## 8. Checklist for every page

- [ ] 390 × 844, nothing important in the top 24 px or bottom 16 px (system bars)
- [ ] One main action button only
- [ ] All tap targets 44 px or larger
- [ ] Bangla text fits; no text under 11 px
- [ ] Colour is never the only signal (add an icon or word for right/wrong)
- [ ] At least one Bangladeshi detail and, where it fits, one gentle joke
- [ ] Bondhu Bot never shows the answer in the first hint
- [ ] Works with no internet (no online-only element without a note)

---

## 9. What to do next (when you have tokens)

1. Approve or change the mission scene ideas in section 5.
2. Generate the character sheet (section 2) and the P03 Home background.
3. Build P03, P04 and P07 first: they define the look of everything else.
4. Then P08 → P10 → P12 → P13 to finish one full chapter loop (Physics chapter 1).
5. Connect the datasets (missions, Folafol Jachai, Bondhu Bot) in a later session.
