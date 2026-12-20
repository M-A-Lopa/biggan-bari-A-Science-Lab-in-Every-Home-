# Biggan Bari (বিজ্ঞান বাড়ি)

**A Science Lab in Every Home**

Biggan Bari is a Bangla-first science learning app for SSC (Class 9–10) students in Bangladesh. Lessons happen inside familiar places: counting the spans of the Padma bridge, measuring in a village lab, talking physics at a tea stall. Progress comes from mastery, not from play time. After the first login the lessons work offline; signing in and syncing with a teacher need internet.

Team entry for Aethermind 2026 (BUCC, BRAC University), theme: AI and Software for Social Good.

## What works now

**Student app (Godot, Android-first)**

- পারলে ঠেকাও: story and illustrated missions for Physics Chapters 1 and 2, with hints chosen from the student's own mistake
- ফলাফল যাচাই: a chapter test; 60% passes and opens the next chapter
- ভুলের ঝুলি: a mistake notebook that points out misconceptions that keep coming back
- Virtual Lab: Experiment 1, slide calipers
- বিজ্ঞানীর অভিযাত্রা: a 3D game about young Jagadish Chandra Bose, Chapter 1
- Bondhu Bot: a Bangla and Banglish tutor that remembers earlier mistakes
- ডাকবাক্স, আমার অগ্রগতি and settings

**Teachers (in the app and on the web)**

- Add students, mark guardian consent, assign labs, review and score them
- See class progress, common mistakes and the misconceptions the AI found in students' own words

**Not finished:** missions for Chapters 3 and 4, the other lab experiments and later Scientist Journey chapters are shown as "শীঘ্রই আসছে" or as still being made. Chemistry is not started.

## What is in this repository

| Folder | Contents |
| --- | --- |
| `app/` | Student and teacher app (Godot 4.8, GDScript), with its tests |
| `backend/` | Supabase database migrations and security tests |
| `bondhu_bot/` | Bondhu AI service: finds the topic and likely misconception in what a student writes |
| `dashboard/` | Teacher dashboard for the web (plain HTML, CSS and JavaScript) |
| `dataset/` | Physics content for Chapters 1–4, its sources and the scripts that check it |
| `tools/` | Script that made the 3D head of Jagadish |
| `frontend-mockup/` | The static Round 1 mockup |
| `docs/`, `design/` | Roadmap, specifications, research and visual references |

## Backend and database

- **On the phone:** SQLite keeps all progress, so the app works without internet. Work waits in a queue until there is a connection.
- **In the cloud:** Supabase provides sign-in and a PostgreSQL database. Row-level security lets a teacher read only their own students.
- **Consent:** a student's learning data is uploaded only after the teacher marks guardian consent.

Run the files in `backend/migrations/` in order, 0001 to 0006, in a Supabase project.

## The AI in the app

Bondhu AI runs as a small service on our own computer, using a fine-tuned `multilingual-e5-small` model together with TF-IDF spelling match. It picks entries from our dataset and never writes its own sentences. It is sent only the student's sentence and content ids, never a name or email. If the service cannot be reached, Bondhu Bot uses keyword rules stored in the app.

Limits: the training sentences were written by AI in a student's voice, not collected from students, and the content has not been checked by a physics teacher yet. Results are in `bondhu_bot/eval/results.md`, and details of the content are in `dataset/README.md`.

## Run it

1. **App:** open `app/project.godot` in Godot 4.8 and press Play.
2. **Bondhu AI (optional):** set it up as described in `bondhu_bot/README.md`, then run `bondhu_bot\start_service.ps1`.
3. **Web dashboard:** from the repository root run `python -m http.server 8080` and open <http://localhost:8080/dashboard/>.

## Round 1 mockup screens

These show the first idea. The app has changed since then.

1. `index.html` · Build Bangladesh map (home)
2. `factory.html` · Ghorasal urea mission: valves change NH₃ and CO₂, leftover gas is shown as waste
3. `predict.html` · Predict before you press
4. `result.html` · Prediction vs result, explain gate, SSC creative-question exit ticket, mastery bar
5. `lab.html` · Why? Lab in a village courtyard: pendulum fair test that unlocks T = 2π√(L/g)
6. `notebook.html` · Mistake Notebook (ভুলের খাতা) with subject filters and PDF download
7. `journey.html` · Scientist Journey: Fazlur Rahman Khan (planned after the 10-day build, shown here as a sketch)
8. `teacher.html` · The one-page teacher report: mastery by topic, the class's five most common mistakes with one action each, and a QR hand-off for schools with no internet

The mockup itself is front-end only. All its numbers are computed in the browser and nothing is sent anywhere.

## AI tools

- **Claude (Anthropic):** used for writing and debugging code, and for helping draft and check the datasets.
- **Microsoft Bing AI:** used for image generation.

## Outside services

- **Supabase:** sign-in, database and API
- **Google Fonts and jsDelivr:** fonts and the Supabase library for the web pages

## Open-source tools

| Tool | Used for | Licence |
| --- | --- | --- |
| Godot Engine 4.8 | the app | MIT |
| godot-sqlite | database on the phone | MIT |
| supabase-js | web dashboard | MIT |
| PyTorch | AI model | BSD-3-Clause |
| sentence-transformers | AI model | Apache-2.0 |
| intfloat/multilingual-e5-small | base AI model | MIT |
| scikit-learn, NumPy | AI model | BSD-3-Clause |
| FastAPI | AI service | MIT |
| Uvicorn | AI service | BSD-3-Clause |
| scikit-image, trimesh | 3D head model | BSD-3-Clause, MIT |
| Baloo Da 2, Hind Siliguri | Bangla fonts | SIL Open Font License 1.1 |

## Licence

Our own code is under the MIT Licence; see [LICENSE](LICENSE). The tools and fonts above keep their own licences. Questions and text taken from the NCTB textbooks belong to their owners and are not covered by it.
