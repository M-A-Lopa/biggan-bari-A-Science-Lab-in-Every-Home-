import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';

const SUPABASE_URL = 'https://phsipwlhuvueybryqxnv.supabase.co';
const SUPABASE_KEY = 'sb_publishable_QNXpO49aqwCgQOm0Rv6D1Q_Ym0hmqxl';

const CONTENT_PATHS = ['../app/data', '../dataset/physics', './data'];
const CHAPTER_ORDER = ['PHY_CH01', 'PHY_CH02', 'PHY_CH03', 'PHY_CH04'];
const BN_DIGIT = ['০','১','২','৩','৪','৫','৬','৭','৮','৯'];

const supa = createClient(SUPABASE_URL, SUPABASE_KEY, {
  auth: { persistSession: true, autoRefreshToken: true, storage: window.localStorage, storageKey: 'bb-teacher-auth' },
});

const state = {
  session: null,
  profile: null,
  students: [],
  concepts: {},
  misconceptions: {},
  chapters: [],
  labs: [],
};

function bnDigits(x) {
  return String(x).replace(/\d/g, d => BN_DIGIT[Number(d)]);
}

function bnPct(n) {
  return bnDigits(Math.round(Number(n) || 0)) + '%';
}

function bnDateTime(iso) {
  if (!iso) return '';
  const d = new Date(iso);
  if (isNaN(d.getTime())) return iso;
  const date = bnDigits(`${d.getDate()}/${d.getMonth()+1}`);
  const time = bnDigits(`${d.getHours().toString().padStart(2,'0')}:${d.getMinutes().toString().padStart(2,'0')}`);
  return `${date} · ${time}`;
}

function toast(msg, ms = 2600) {
  const t = document.getElementById('toast');
  t.textContent = msg;
  t.hidden = false;
  clearTimeout(toast._h);
  toast._h = setTimeout(() => { t.hidden = true; }, ms);
}

function mount(templateId, prep) {
  const tpl = document.getElementById(templateId);
  const node = tpl.content.cloneNode(true);
  const view = document.getElementById('view');
  view.replaceChildren(node);
  if (prep) prep(view);
}

function el(tag, attrs = {}, children = []) {
  const n = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k === 'class') n.className = v;
    else if (k === 'html') n.innerHTML = v;
    else if (k.startsWith('on') && typeof v === 'function') n.addEventListener(k.slice(2).toLowerCase(), v);
    else if (v !== null && v !== undefined) n.setAttribute(k, v);
  }
  for (const c of [].concat(children)) {
    if (c == null) continue;
    n.appendChild(c instanceof Node ? c : document.createTextNode(String(c)));
  }
  return n;
}

async function loadContent() {
  if (state.chapters.length > 0) return;
  for (const base of CONTENT_PATHS) {
    try {
      const [chapters, concepts, misconceptions, labs] = await Promise.all([
        fetch(`${base}/chapters_meta.json`).then(r => r.ok ? r.json() : null),
        fetch(`${base}/concept_registry.json`).then(r => r.ok ? r.json() : null),
        fetch(`${base}/misconception_registry.json`).then(r => r.ok ? r.json() : null),
        fetch(`${base}/virtual_lab_experiments.json`).then(r => r.ok ? r.json() : null),
      ]);
      if (chapters && concepts && misconceptions) {
        state.chapters = chapters;
        state.concepts = Object.fromEntries(concepts.map(c => [c.concept_id, c]));
        state.misconceptions = Object.fromEntries(misconceptions.map(m => [m.misconception_id, m]));
        state.labs = Array.isArray(labs) ? labs : [];
        return;
      }
    } catch (_) {}
  }
  state.chapters = CHAPTER_ORDER.map(id => ({ chapter_id: id, chapter_number_bn: bnDigits(id.slice(-1)), title_bn: id }));
}

function chapterTitle(id) {
  const c = state.chapters.find(x => x.chapter_id === id);
  return c ? `অধ্যায় ${c.chapter_number_bn || ''} · ${c.title_bn || id}` : id;
}

async function restoreSession() {
  const { data } = await supa.auth.getSession();
  if (data.session) await handleSignedIn(data.session);
  else {
    const path = (location.hash || '').replace(/^#/, '') || '/login';
    if (path === '/register') renderRegister();
    else renderLogin();
  }
}

async function handleSignedIn(session) {
  state.session = session;
  const { data: prof, error } = await supa
    .from('profiles')
    .select('id, full_name, role, requested_role, school_name, login_email, class_grade')
    .eq('id', session.user.id)
    .single();
  if (error || !prof) {
    renderDenied(`প্রোফাইল পাওয়া যায়নি: ${error?.message || 'unknown'}`);
    return;
  }
  state.profile = prof;

  if (prof.role !== 'teacher' && prof.role !== 'admin') {
    if (prof.requested_role === 'teacher') {
      renderPending(prof);
    } else {
      renderStudentOnly(prof);
    }
    return;
  }

  document.getElementById('topnav').hidden = false;
  document.getElementById('who').textContent = `${prof.full_name || prof.login_email} · ${prof.role === 'admin' ? 'অ্যাডমিন' : 'শিক্ষক'}`;
  const adminLink = document.getElementById('adminNavLink');
  adminLink.hidden = prof.role !== 'admin';
  const adminTeachersLink = document.getElementById('adminTeachersLink');
  if (adminTeachersLink) adminTeachersLink.hidden = prof.role !== 'admin';

  await loadContent();
  await loadStudents();
  if (prof.role === 'admin') await refreshPendingBadge();
  await refreshSubmissionsBadge();
  routeTo(location.hash || '#/');
}

async function refreshSubmissionsBadge() {
  const badge = document.getElementById('submissionsBadge');
  if (!badge) return;
  const { count, error } = await supa
    .from('experiment_submissions')
    .select('submission_uuid', { count: 'exact', head: true })
    .eq('reviewed', false);
  if (error) { badge.hidden = true; return; }
  if (!count) { badge.hidden = true; badge.textContent = ''; return; }
  badge.hidden = false;
  badge.textContent = bnDigits(count);
}

async function refreshPendingBadge() {
  const badge = document.getElementById('pendingBadge');
  const { count, error } = await supa
    .from('profiles')
    .select('id', { count: 'exact', head: true })
    .neq('requested_role', 'student')
    .eq('role', 'student');
  if (error) { badge.hidden = true; return; }
  if (!count) { badge.hidden = true; badge.textContent = ''; return; }
  badge.hidden = false;
  badge.textContent = bnDigits(count);
}

async function loadStudents() {
  const { data, error } = await supa
    .from('teacher_students')
    .select('student_id, student:profiles!teacher_students_student_id_fkey(id, full_name, school_name, class_grade, consent_marked, login_email)');
  if (error) {
    toast('শিক্ষার্থী তালিকা আনতে সমস্যা: ' + error.message);
    state.students = [];
    return;
  }
  state.students = (data || []).map(r => r.student).filter(Boolean);
  state.students.sort((a, b) => (a.full_name || '').localeCompare(b.full_name || '', 'bn'));
}

async function fetchProgressBatch(studentIds) {
  if (studentIds.length === 0) return [];
  const { data, error } = await supa
    .from('chapter_progress')
    .select('student_id, chapter_id, mastery_pct, folafol_passed, mission_completed')
    .in('student_id', studentIds);
  if (error) { toast('অগ্রগতি আনতে সমস্যা: ' + error.message); return []; }
  return data || [];
}

function renderLogin() {
  document.getElementById('topnav').hidden = true;
  mount('tpl-login', view => {
    const form = view.querySelector('#loginForm');
    const status = view.querySelector('#loginStatus');
    form.addEventListener('submit', async e => {
      e.preventDefault();
      status.textContent = 'লগইন হচ্ছে...';
      status.className = 'status';
      const fd = new FormData(form);
      const { data, error } = await supa.auth.signInWithPassword({
        email: String(fd.get('email') || '').trim(),
        password: String(fd.get('password') || ''),
      });
      if (error) {
        status.textContent = 'লগইন ব্যর্থ: ইমেইল বা পাসওয়ার্ড সঠিক নয়।';
        status.className = 'status err';
        return;
      }
      await handleSignedIn(data.session);
    });
  });
}

function renderDenied(detail) {
  document.getElementById('topnav').hidden = true;
  mount('tpl-denied', view => {
    view.querySelector('#denyDetail').textContent = detail || '';
    view.querySelector('#denyLogout').addEventListener('click', async () => {
      await supa.auth.signOut();
      state.session = null; state.profile = null;
      location.hash = '#/login';
      renderLogin();
    });
  });
}

function renderPending(prof) {
  document.getElementById('topnav').hidden = true;
  mount('tpl-pending', view => {
    view.querySelector('#pendingWho').textContent =
      `${prof.full_name || prof.login_email} · ${prof.school_name || ''}`;
    view.querySelector('#pendingLogout').addEventListener('click', async () => {
      await supa.auth.signOut();
      state.session = null; state.profile = null;
      location.hash = '#/login';
      renderLogin();
    });
  });
}

function renderStudentOnly(prof) {
  document.getElementById('topnav').hidden = true;
  mount('tpl-student-only', view => {
    view.querySelector('#stuOnlyLogout').addEventListener('click', async () => {
      await supa.auth.signOut();
      state.session = null; state.profile = null;
      location.hash = '#/login';
      renderLogin();
    });
  });
}

function renderRegister() {
  document.getElementById('topnav').hidden = true;
  mount('tpl-register', view => {
    const form = view.querySelector('#registerForm');
    const roleSel = view.querySelector('#regRole');
    const classLabelText = view.querySelector('#regClassLabelText');
    const status = view.querySelector('#regStatus');

    function syncClassLabel() {
      classLabelText.textContent = roleSel.value === 'teacher'
        ? 'শ্রেণি (তুমি যে শ্রেণি পড়াও)'
        : 'শ্রেণি (তুমি যে শ্রেণিতে পড়ো)';
    }
    roleSel.addEventListener('change', syncClassLabel);
    syncClassLabel();

    form.addEventListener('submit', async e => {
      e.preventDefault();
      status.textContent = '';
      status.className = 'status';

      const fd = new FormData(form);
      const email = String(fd.get('email') || '').trim();
      const password = String(fd.get('password') || '');
      const confirm = String(fd.get('confirm') || '');
      const role = String(fd.get('requested_role') || 'student');
      const fullName = String(fd.get('full_name') || '').trim();
      const school = String(fd.get('school_name') || '').trim();
      const grade = parseInt(fd.get('class_grade') || '9', 10);

      if (password !== confirm) {
        status.textContent = 'দুটি পাসওয়ার্ড মেলেনি।'; status.className = 'status err'; return;
      }
      if (password.length < 6) {
        status.textContent = 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।'; status.className = 'status err'; return;
      }

      status.textContent = 'অ্যাকাউন্ট তৈরি হচ্ছে...';
      const { data, error } = await supa.auth.signUp({
        email,
        password,
        options: {
          data: {
            full_name: fullName,
            school_name: school,
            class_grade: String(grade),
            requested_role: role,
            privacy_accepted: true,
          },
        },
      });
      if (error) {
        const msg = (error.message || '').toLowerCase();
        if (msg.includes('already') || msg.includes('exists')) {
          status.textContent = 'এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট আছে। লগইন করো।';
        } else if (msg.includes('password')) {
          status.textContent = 'পাসওয়ার্ড দুর্বল: ' + error.message;
        } else {
          status.textContent = 'নিবন্ধন ব্যর্থ: ' + error.message;
        }
        status.className = 'status err';
        return;
      }

      const needsVerify = !data.session;
      if (needsVerify) {
        status.textContent = role === 'teacher'
          ? 'অ্যাকাউন্ট তৈরি হয়েছে! ইমেইলে পাঠানো লিংক দিয়ে যাচাই করো, তারপর লগইন করো — অ্যাডমিন অনুমোদনের পর ড্যাশবোর্ড খুলবে।'
          : 'অ্যাকাউন্ট তৈরি হয়েছে! ইমেইল যাচাই করে মোবাইল অ্যাপে লগইন করো।';
        status.className = 'status ok';
        setTimeout(() => { location.hash = '#/login'; renderLogin(); }, 3500);
        return;
      }
      await handleSignedIn(data.session);
    });
  });
}

async function renderOverview() {
  setActive('/');
  mount('tpl-overview', async view => {
    const kpi = view.querySelector('#kpiRow');
    const heatmap = view.querySelector('#chapterHeatmap');
    const recent = view.querySelector('#recentActivity');

    const ids = state.students.map(s => s.id);
    const progress = await fetchProgressBatch(ids);

    const consentOk = state.students.filter(s => s.consent_marked).length;
    const ch1Pass = progress.filter(p => p.chapter_id === 'PHY_CH01' && p.folafol_passed).length;
    const ch2Pass = progress.filter(p => p.chapter_id === 'PHY_CH02' && p.folafol_passed).length;

    kpi.replaceChildren(
      kpiCard('শিক্ষার্থী', bnDigits(state.students.length), 'তোমার শ্রেণিভুক্ত'),
      kpiCard('সম্মতি', `${bnDigits(consentOk)} / ${bnDigits(state.students.length)}`, 'অভিভাবকের সম্মতি গৃহীত'),
      kpiCard('অধ্যায় ১ পাস', bnDigits(ch1Pass), 'ফলাফল যাচাই উত্তীর্ণ'),
      kpiCard('অধ্যায় ২ পাস', bnDigits(ch2Pass), 'ফলাফল যাচাই উত্তীর্ণ'),
    );

    const byChapter = {};
    for (const p of progress) {
      byChapter[p.chapter_id] = byChapter[p.chapter_id] || [];
      byChapter[p.chapter_id].push(Number(p.mastery_pct) || 0);
    }
    const rows = CHAPTER_ORDER.map(cid => {
      const arr = byChapter[cid] || [];
      const avg = arr.length ? arr.reduce((a,b) => a+b, 0) / arr.length : 0;
      return chapterBar(cid, avg, arr.length);
    });
    heatmap.replaceChildren(...rows);

    const { data: errs } = await supa
      .from('error_logs')
      .select('student_id, chapter_id, error_category, misconception_id, created_at, activity_id')
      .in('student_id', ids.length ? ids : ['00000000-0000-0000-0000-000000000000'])
      .order('created_at', { ascending: false })
      .limit(10);
    if (!errs || errs.length === 0) {
      recent.replaceChildren(el('div', { class: 'empty' }, 'সাম্প্রতিক কোনো ভুল রেকর্ড নেই।'));
    } else {
      const items = errs.map(e => {
        const stu = state.students.find(s => s.id === e.student_id);
        const misc = state.misconceptions[e.misconception_id];
        return el('div', { class: 'list-item' }, [
          el('div', { class: 'main' }, [
            el('div', { class: 'ttl' }, stu?.full_name || e.student_id.slice(0, 8)),
            el('div', { class: 'meta' }, [
              chapterTitle(e.chapter_id),
              ' · ',
              e.error_category || 'অজানা',
              misc ? ` · ${misc.misconception_name_bn || misc.incorrect_belief_bn || ''}` : '',
              ' · ',
              bnDateTime(e.created_at),
            ].join('')),
          ]),
        ]);
      });
      recent.replaceChildren(...items);
    }
  });
}

async function renderStudents() {
  setActive('/students');
  mount('tpl-students', async view => {
    const rows = view.querySelector('#studentRows');
    const filter = view.querySelector('#studentFilter');
    const count = view.querySelector('#studentCount');

    const ids = state.students.map(s => s.id);
    const progress = await fetchProgressBatch(ids);
    const idx = {};
    for (const p of progress) {
      idx[p.student_id] = idx[p.student_id] || {};
      idx[p.student_id][p.chapter_id] = p;
    }

    function draw(q = '') {
      const qn = q.trim().toLowerCase();
      const list = state.students.filter(s =>
        !qn || (s.full_name || '').toLowerCase().includes(qn) || (s.school_name || '').toLowerCase().includes(qn)
      );
      count.textContent = `${bnDigits(list.length)} / ${bnDigits(state.students.length)} জন`;
      rows.replaceChildren(...list.map(s => el('tr', {}, [
        el('td', {}, el('a', { href: `#/student/${s.id}` }, s.full_name || '—')),
        el('td', {}, s.class_grade === 10 ? '১০ম' : '৯ম'),
        el('td', {}, s.school_name || '—'),
        el('td', {}, s.consent_marked ? pill('pass', 'গৃহীত') : pill('wait', 'অপেক্ষমাণ')),
        ...CHAPTER_ORDER.map(cid => el('td', {}, cellForChapter(idx[s.id]?.[cid]))),
        el('td', {}, el('a', { href: `#/student/${s.id}` }, 'দেখো →')),
      ])));
    }
    draw('');
    filter.addEventListener('input', () => draw(filter.value));
  });
}

function cellForChapter(p) {
  if (!p) return el('span', { class: 'muted small' }, '—');
  const mastery = Math.round(Number(p.mastery_pct) || 0);
  const bar = el('span', { class: 'mini-bar' }, el('i', { style: `width:${mastery}%` }));
  const label = el('span', { class: 'small' }, bnDigits(mastery) + '%');
  const wrap = el('span', {}, [bar, label]);
  if (p.folafol_passed) wrap.appendChild(el('span', { class: 'pill pass', style: 'margin-left:4px' }, '✓'));
  return wrap;
}

async function renderStudent(id) {
  const stu = state.students.find(s => s.id === id);
  if (!stu) { toast('শিক্ষার্থী পাওয়া যায়নি'); goto('/students'); return; }
  setActive('');
  mount('tpl-student', async view => {
    view.querySelector('#stuName').textContent = stu.full_name || '—';
    view.querySelector('#stuMeta').textContent = `${stu.class_grade === 10 ? '১০ম শ্রেণি' : '৯ম শ্রেণি'} · ${stu.school_name || ''} · ${stu.consent_marked ? 'সম্মতি গৃহীত' : 'সম্মতি অপেক্ষমাণ'}`;
    renderTeacherActions(view.querySelector('#stuActions'), stu);

    const [{ data: chaps }, { data: errs }, { data: atts }, dets] = await Promise.all([
      supa.from('chapter_progress').select('*').eq('student_id', id),
      supa.from('error_logs').select('*').eq('student_id', id).order('created_at', { ascending: false }).limit(15),
      supa.from('activity_attempts').select('*').eq('student_id', id).order('created_at', { ascending: false }).limit(15),
      fetchDetections([id], 10),
    ]);
    const quotes = dets.rows.filter(d => d.misconception_id);
    view.querySelector('#stuDetections').replaceChildren(...(dets.error || quotes.length === 0
      ? [el('div', { class: 'empty' }, dets.error || 'এই শিক্ষার্থীর নিজের লেখা থেকে AI-এর পাওয়া কোনো ভুল ধারণা এখনো জমা হয়নি।')]
      : quotes.map(d => detectionItem(d, false))));

    const chapEl = view.querySelector('#stuChapters');
    const map = Object.fromEntries((chaps || []).map(c => [c.chapter_id, c]));
    chapEl.replaceChildren(...CHAPTER_ORDER.map(cid => {
      const row = map[cid];
      return chapterBar(cid, row ? Number(row.mastery_pct) || 0 : 0, row && row.folafol_passed ? 1 : 0, row);
    }));

    const errEl = view.querySelector('#stuErrors');
    if (!errs || errs.length === 0) {
      errEl.replaceChildren(el('div', { class: 'empty' }, 'কোনো ভুল রেকর্ড নেই।'));
    } else {
      errEl.replaceChildren(...errs.map(e => {
        const misc = state.misconceptions[e.misconception_id];
        const concept = state.concepts[e.concept_id];
        return el('div', { class: 'list-item' }, [
          el('div', { class: 'main' }, [
            el('div', { class: 'ttl' }, `${e.activity_id} · ${chapterTitle(e.chapter_id)}`),
            el('div', { class: 'meta' }, [
              e.error_category || 'অজানা ত্রুটি',
              concept ? ` · ধারণা: ${concept.concept_name_bn}` : '',
              misc ? ` · ভুল ধারণা: ${misc.misconception_name_bn || misc.incorrect_belief_bn || ''}` : '',
              ' · ',
              bnDateTime(e.created_at),
            ].join('')),
          ]),
        ]);
      }));
    }

    const attEl = view.querySelector('#stuAttempts');
    if (!atts || atts.length === 0) {
      attEl.replaceChildren(el('div', { class: 'empty' }, 'কোনো প্রচেষ্টা রেকর্ড নেই।'));
    } else {
      attEl.replaceChildren(...atts.map(a => el('div', { class: 'list-item' }, [
        el('div', { class: 'main' }, [
          el('div', { class: 'ttl' }, `${a.activity_id} · ${chapterTitle(a.chapter_id)}`),
          el('div', { class: 'meta' }, [
            a.source_type || '',
            a.is_correct ? ' · সঠিক' : ' · ভুল',
            a.hints_used ? ` · ইঙ্গিত ${bnDigits(a.hints_used)}` : '',
            ' · ',
            bnDateTime(a.created_at),
          ].join('')),
        ]),
        el('span', { class: `pill ${a.is_correct ? 'pass' : 'hot'}` }, a.is_correct ? '✓' : '✗'),
      ])));
    }
  });
}

const SOURCE_BN = { bot_question: 'বন্ধু বট', why_box: 'কেন? বাক্স', self_assessed: 'ফলাফল যাচাই', lab_question: 'ভার্চুয়াল ল্যাব' };
const RETEACH_PCT = 30; // same as student_analytics.gd in the app

// What the AI read in students' own words. Needs migration 0006_ai_detections.sql.
async function fetchDetections(ids, limit) {
  const { data, error, status } = await supa.from('ai_detections').select('*').in('student_id', ids)
    .eq('status', 'confident').or('misconception_id.neq."",reasoning_label.eq.flawed')
    .order('created_at', { ascending: false }).limit(limit);
  if (!error) return { rows: data || [], error: '' };
  return { rows: [], error: status === 404
    ? 'AI-এর ফলাফল রাখার জায়গা সার্ভারে এখনো তৈরি হয়নি (মাইগ্রেশন 0006 চালাতে হবে)।'
    : 'AI-এর ফলাফল আনা যায়নি।' };
}

function detectionItem(d, withName) {
  const name = withName ? (state.students.find(s => s.id === d.student_id)?.full_name || 'নামহীন শিক্ষার্থী') + ' · ' : '';
  return el('div', { class: 'list-item' }, el('div', { class: 'main' }, [
    el('div', { class: 'ttl' }, d.input_text ? `“${d.input_text}”` : d.activity_id),
    el('div', { class: 'meta' }, `${name}${SOURCE_BN[d.source] || ''} · ${bnDateTime(d.created_at)}`),
    el('div', { class: 'meta' }, `সম্ভাব্য ভুল ধারণা: ${state.misconceptions[d.misconception_id]?.misconception_name_bn || d.misconception_id}`),
  ]));
}

function renderInsights(box, { rows, error }, classSize) {
  const withMisc = rows.filter(d => d.misconception_id);
  const rightBut = rows.filter(d => d.answer_correct && d.reasoning_label === 'flawed').length;
  if (error || (withMisc.length === 0 && rightBut === 0)) {
    box.replaceChildren(el('div', { class: 'empty' }, error || 'AI শুধু শিক্ষার্থীদের নিজের হাতে লেখা কথা পড়ে: “কেন?” ঘর, বন্ধু বটের প্রশ্ন আর ফলাফল যাচাইয়ের লিখিত উত্তর। সেখান থেকে এখনো কোনো ভুল ধারণা জমা হয়নি। অন্য সব ভুল এই পাতাতেই আলাদা করে দেখানো হয়।'));
    return;
  }
  const byId = {};
  for (const d of withMisc) {
    const g = byId[d.misconception_id] ||= { students: new Set(), times: 0 };
    g.students.add(d.student_id);
    g.times += 1;
  }
  const top = Object.entries(byId).sort((a, b) => b[1].students.size - a[1].students.size || b[1].times - a[1].times).slice(0, 5);
  box.replaceChildren(
    ...(rightBut ? [el('div', { class: 'meta' }, `উত্তর ঠিক কিন্তু কারণ ভুল: ${bnDigits(rightBut)} বার`)] : []),
    ...top.map(([mid, g]) => {
      const m = state.misconceptions[mid];
      const n = g.students.size;
      const reteach = n >= 2 && 100 * n / classSize >= RETEACH_PCT;
      return el('div', { class: 'list-item' }, [
        el('div', { class: 'main' }, [
          el('div', { class: 'ttl' }, m?.misconception_name_bn || mid),
          el('div', { class: 'meta' }, `${m ? chapterTitle(m.chapter_id) + ' · ' : ''}${bnDigits(n)} জন শিক্ষার্থী · ${bnDigits(g.times)} বার`),
          reteach ? el('div', { class: 'meta' }, `ক্লাসে আবার পড়াও: ${m?.correct_understanding_bn || ''}`) : null,
        ]),
        el('span', { class: 'cnt' }, bnPct(100 * n / classSize)),
      ]);
    }),
    ...(withMisc.length ? [el('h3', {}, 'শিক্ষার্থীরা যা লিখেছে')] : []),
    ...withMisc.filter(d => d.input_text).slice(0, 8).map(d => detectionItem(d, true)),
  );
}

async function renderAggregates() {
  setActive('/aggregates');
  mount('tpl-aggregates', async view => {
    const ids = state.students.map(s => s.id);
    if (ids.length === 0) {
      view.querySelector('#topMisconceptions').replaceChildren(el('div', { class: 'empty' }, 'কোনো শিক্ষার্থী নেই।'));
      view.querySelector('#aiInsights').replaceChildren(el('div', { class: 'empty' }, ''));
      view.querySelector('#toughChapters').replaceChildren(el('div', { class: 'empty' }, ''));
      view.querySelector('#errorCategories').replaceChildren(el('div', { class: 'empty' }, ''));
      return;
    }
    const [errsRes, smRes, progRes, dets] = await Promise.all([
      supa.from('error_logs').select('error_category, misconception_id, chapter_id').in('student_id', ids).limit(2000),
      supa.from('student_misconceptions').select('misconception_id, occurrence_count, status').in('student_id', ids).limit(2000),
      supa.from('chapter_progress').select('chapter_id, mastery_pct').in('student_id', ids),
      fetchDetections(ids, 1000),
    ]);
    renderInsights(view.querySelector('#aiInsights'), dets, ids.length);
    const errs = errsRes.data || [];
    const sm = smRes.data || [];
    const prog = progRes.data || [];

    const miscCount = {};
    for (const r of sm) {
      if (!r.misconception_id) continue;
      miscCount[r.misconception_id] = (miscCount[r.misconception_id] || 0) + Number(r.occurrence_count || 1);
    }
    const miscSorted = Object.entries(miscCount).sort((a, b) => b[1] - a[1]).slice(0, 8);
    const miscEl = view.querySelector('#topMisconceptions');
    if (miscSorted.length === 0) {
      miscEl.replaceChildren(el('div', { class: 'empty' }, 'এখন পর্যন্ত কোনো পুনরাবৃত্ত ভুল ধারণা রেকর্ড হয়নি।'));
    } else {
      miscEl.replaceChildren(...miscSorted.map(([mid, cnt]) => {
        const m = state.misconceptions[mid];
        return el('div', { class: 'list-item' }, [
          el('div', { class: 'main' }, [
            el('div', { class: 'ttl' }, m?.misconception_name_bn || m?.incorrect_belief_bn || mid),
            el('div', { class: 'meta' }, [
              m ? chapterTitle(m.chapter_id) : '',
              m?.correct_understanding_bn ? ` · সঠিক বোঝাপড়া: ${m.correct_understanding_bn}` : '',
            ].join('')),
          ]),
          el('span', { class: 'cnt' }, bnDigits(cnt)),
        ]);
      }));
    }

    const byCh = {};
    for (const p of prog) {
      byCh[p.chapter_id] = byCh[p.chapter_id] || [];
      byCh[p.chapter_id].push(Number(p.mastery_pct) || 0);
    }
    const chRows = CHAPTER_ORDER.map(cid => {
      const arr = byCh[cid] || [];
      const avg = arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : 0;
      return { cid, avg, n: arr.length };
    }).sort((a, b) => a.avg - b.avg);
    view.querySelector('#toughChapters').replaceChildren(...chRows.map(r =>
      chapterBar(r.cid, r.avg, r.n)
    ));

    const cat = {};
    for (const e of errs) {
      const k = e.error_category || 'অজানা';
      cat[k] = (cat[k] || 0) + 1;
    }
    const catSorted = Object.entries(cat).sort((a, b) => b[1] - a[1]);
    const total = catSorted.reduce((s, [, n]) => s + n, 0) || 1;
    view.querySelector('#errorCategories').replaceChildren(...catSorted.map(([k, n]) => {
      const pct = Math.round(100 * n / total);
      return el('div', { class: 'chapter-row' }, [
        el('div', { class: 'chapter-label' }, labelErrorCategory(k)),
        el('div', { class: 'bar' }, el('i', { class: 'mid', style: `width:${pct}%` })),
        el('div', { class: 'bar-pct' }, bnDigits(n)),
      ]);
    }));
  });
}

function labelErrorCategory(k) {
  const map = {
    curiosity: 'কৌতূহল',
    incorrect_formula_selection: 'ভুল সূত্র',
    incorrect_unit_conversion: 'একক রূপান্তর ভুল',
    calculation_error: 'গণনা ভুল',
    incorrect_substitution: 'ভুল প্রতিস্থাপন',
    conceptual_misunderstanding: 'ধারণাগত ভুল',
    incorrect_question_interpretation: 'প্রশ্ন ভুল বোঝা',
  };
  return map[k] || k;
}

function kpiCard(label, value, sub) {
  return el('div', { class: 'kpi' }, [
    el('div', { class: 'label' }, label),
    el('div', { class: 'value' }, value),
    el('div', { class: 'sub' }, sub || ''),
  ]);
}

function chapterBar(cid, mastery, n, row) {
  const m = Math.max(0, Math.min(100, Math.round(mastery)));
  const good = m >= 60 ? m : 0;
  const mid = m >= 60 ? 0 : Math.min(m, 40);
  const bad = m >= 60 ? 0 : Math.max(0, m - 40);
  const parts = [];
  if (good) parts.push(el('i', { class: 'good', style: `width:${good}%` }));
  if (mid) parts.push(el('i', { class: 'mid', style: `width:${mid}%` }));
  if (bad) parts.push(el('i', { class: 'bad', style: `width:${bad}%` }));
  const passPill = row && row.folafol_passed
    ? el('span', { class: 'pill pass', style: 'margin-left:6px' }, 'পাস')
    : (row && row.mission_completed
        ? el('span', { class: 'pill live', style: 'margin-left:6px' }, 'মিশন ✓')
        : null);
  return el('div', { class: 'chapter-row' }, [
    el('div', { class: 'chapter-label' }, [
      document.createTextNode(chapterTitle(cid).split(' · ')[0]),
      passPill,
    ].filter(Boolean)),
    el('div', { class: 'bar' }, parts),
    el('div', { class: 'bar-pct' }, bnDigits(m) + '%'),
  ]);
}

function pill(variant, text) {
  return el('span', { class: `pill ${variant}` }, text);
}

function renderTeacherActions(root, stu) {
  const consentBlock = el('div', { class: 'action-block' });
  consentBlock.appendChild(el('h3', {}, 'অভিভাবকের সম্মতি'));
  if (stu.consent_marked) {
    consentBlock.appendChild(el('div', { class: 'consent-done' }, '✓ গৃহীত · ক্লাউড সিঙ্ক চালু'));
    consentBlock.appendChild(el('div', { class: 'consent-note' }, 'শিক্ষার্থীর ফলাফল ক্লাউডে পাঠানো যাবে।'));
  } else {
    consentBlock.appendChild(el('div', { class: 'consent-pending' }, 'অপেক্ষমাণ'));
    consentBlock.appendChild(el('div', { class: 'consent-note' }, 'লিখিত অভিভাবক-সম্মতি হাতে পেলে চিহ্নিত করো। চিহ্নিত না করা পর্যন্ত এই শিক্ষার্থীর কোনো শিখন-ডেটা ক্লাউডে যাবে না।'));
    const btn = el('button', { type: 'button', class: 'btn btn-primary' }, 'সম্মতি চিহ্নিত করো');
    btn.addEventListener('click', async () => {
      btn.disabled = true;
      const { error } = await supa.from('profiles').update({
        consent_marked: true,
        consent_marked_by: state.profile.id,
        consent_marked_at: new Date().toISOString(),
      }).eq('id', stu.id);
      btn.disabled = false;
      if (error) { toast('সম্মতি চিহ্নিত ব্যর্থ: ' + error.message); return; }
      stu.consent_marked = true;
      toast('সম্মতি চিহ্নিত হয়েছে');
      renderStudent(stu.id);
    });
    consentBlock.appendChild(btn);
  }

  const noteBlock = el('div', { class: 'action-block' });
  noteBlock.appendChild(el('h3', {}, 'ব্যক্তিগত বার্তা পাঠাও'));
  const titleInput = el('input', { type: 'text', placeholder: 'শিরোনাম (যেমন: অভিনন্দন!)', maxlength: '120' });
  const bodyInput = el('textarea', { rows: '3', placeholder: 'শিক্ষার্থীর মেইলবক্সে এই বার্তা দেখা যাবে।' });
  const sendBtn = el('button', { type: 'button', class: 'btn btn-primary' }, 'পাঠাও');
  sendBtn.addEventListener('click', async () => {
    const title = titleInput.value.trim();
    const body = bodyInput.value.trim();
    if (!body) { toast('বার্তার মূল অংশ লেখো।'); return; }
    sendBtn.disabled = true;
    const { error } = await supa.from('notifications').insert({
      student_id: stu.id,
      teacher_id: state.profile.id,
      kind: 'teacher_note',
      title_bn: title || 'শিক্ষকের বার্তা',
      body_bn: body,
    });
    sendBtn.disabled = false;
    if (error) { toast('বার্তা পাঠানো যায়নি: ' + error.message); return; }
    titleInput.value = ''; bodyInput.value = '';
    toast('বার্তা পাঠানো হয়েছে');
  });
  noteBlock.appendChild(titleInput);
  noteBlock.appendChild(bodyInput);
  noteBlock.appendChild(sendBtn);

  root.replaceChildren(consentBlock, noteBlock);
}

// Same rules as content_loader.gd in the app: closed labs cannot be assigned,
// and the calipers lab uses a cylinder where the textbook has a matchbox.
const LABS_COMING_LATER = ['PHY_CH02_L01', 'PHY_CH02_L02', 'PHY_CH02_L03', 'PHY_CH04_L01'];
const LAB_ASSIGN_TITLE = { PHY_CH01_L01: 'স্লাইড ক্যালিপার্স দিয়ে সিলিন্ডারের দৈর্ঘ্য ও ব্যাস মেপে আয়তন নির্ণয়' };

async function renderAssign() {
  setActive('/assign');
  mount('tpl-assign', async view => {
    const expSel = view.querySelector('#assignExp');
    const titleInput = view.querySelector('#assignTitle');
    const stuList = view.querySelector('#assignStudents');
    const status = view.querySelector('#assignStatus');
    const form = view.querySelector('#assignForm');
    const listEl = view.querySelector('#assignList');

    expSel.replaceChildren(el('option', { value: '' }, '— বাছাই করো —'));
    const labs = state.labs
      .filter(l => !LABS_COMING_LATER.includes(l.experiment_id))
      .map(l => ({ ...l, experiment_title_bn: LAB_ASSIGN_TITLE[l.experiment_id] || l.experiment_title_bn }));
    for (const lab of labs) {
      const text = `${lab.textbook_activity_id || lab.experiment_id} · ${lab.experiment_title_bn || ''}`;
      expSel.appendChild(el('option', { value: lab.experiment_id }, text));
    }
    expSel.addEventListener('change', () => {
      const lab = labs.find(l => l.experiment_id === expSel.value);
      if (lab && !titleInput.value) titleInput.value = lab.experiment_title_bn || '';
    });

    stuList.replaceChildren(...state.students.map(s =>
      el('label', {}, [
        el('input', { type: 'checkbox', value: s.id, name: 'student' }),
        document.createTextNode(`${s.full_name || '—'} · ${s.class_grade === 10 ? '১০ম' : '৯ম'}`),
      ])
    ));
    view.querySelector('#assignAll').addEventListener('click', e => {
      e.preventDefault();
      stuList.querySelectorAll('input[type=checkbox]').forEach(c => c.checked = true);
    });
    view.querySelector('#assignNone').addEventListener('click', e => {
      e.preventDefault();
      stuList.querySelectorAll('input[type=checkbox]').forEach(c => c.checked = false);
    });

    form.addEventListener('submit', async e => {
      e.preventDefault();
      status.textContent = '';
      status.className = 'status';
      const expId = expSel.value;
      const title = titleInput.value.trim();
      const instr = view.querySelector('#assignInstr').value.trim();
      const due = view.querySelector('#assignDue').value;
      const picks = Array.from(stuList.querySelectorAll('input[type=checkbox]:checked')).map(c => c.value);
      if (!expId || !title || !instr) { status.textContent = 'পরীক্ষণ, শিরোনাম ও নির্দেশনা দাও।'; status.className = 'status err'; return; }
      if (picks.length === 0) { status.textContent = 'অন্তত একজন শিক্ষার্থী বাছাই করো।'; status.className = 'status err'; return; }

      status.textContent = 'তৈরি হচ্ছে...';
      const payload = {
        teacher_id: state.profile.id,
        experiment_id: expId,
        title_bn: title,
        instructions_bn: instr,
      };
      if (due) payload.due_at = new Date(due + 'T23:59:00').toISOString();

      const { data: created, error } = await supa.from('assignments').insert(payload).select('id').single();
      if (error || !created) { status.textContent = 'ব্যর্থ: ' + (error?.message || 'unknown'); status.className = 'status err'; return; }

      const assignmentId = created.id;
      const linkRows = picks.map(sid => ({ assignment_id: assignmentId, student_id: sid, status: 'assigned' }));
      const notifRows = picks.map(sid => ({
        student_id: sid, teacher_id: state.profile.id, kind: 'assignment',
        title_bn: 'নতুন কাজ: ' + title, body_bn: instr, assignment_id: assignmentId,
      }));

      const [linkRes, notifRes] = await Promise.all([
        supa.from('assignment_students').insert(linkRows),
        supa.from('notifications').insert(notifRows),
      ]);
      if (linkRes.error) {
        status.textContent = 'কাজ তৈরি হয়েছে, তবে কিছু শিক্ষার্থীকে যুক্ত করা যায়নি: ' + linkRes.error.message;
        status.className = 'status err';
      } else if (notifRes.error) {
        status.textContent = 'কাজ পাঠানো হয়েছে, তবে নোটিশ পাঠানো যায়নি: ' + notifRes.error.message;
        status.className = 'status err';
      } else {
        status.textContent = `পাঠানো হয়েছে · ${bnDigits(picks.length)} জন শিক্ষার্থী`;
        status.className = 'status ok';
        form.reset();
        titleInput.value = '';
        await drawAssignmentList(listEl);
      }
    });

    await drawAssignmentList(listEl);
  });
}

async function renderSubmissions() {
  setActive('/submissions');
  mount('tpl-submissions', async view => {
    const list = view.querySelector('#subsList');
    const filter = view.querySelector('#subsFilter');
    async function load() {
      list.replaceChildren(el('p', { class: 'muted' }, 'লোড হচ্ছে...'));
      const onlyUnreviewed = filter.value === 'unreviewed';
      let q = supa
        .from('experiment_submissions')
        .select('submission_uuid,experiment_id,observations_json,calculations_json,post_lab_answers_json,teacher_feedback,reviewed,submitted_at,student:profiles!experiment_submissions_student_id_fkey(id,full_name,school_name,class_grade)')
        .order('submitted_at', { ascending: false })
        .limit(100);
      if (onlyUnreviewed) q = q.eq('reviewed', false);
      const { data, error } = await q;
      if (error) {
        list.replaceChildren(el('div', { class: 'empty' }, 'তালিকা আনা যায়নি: ' + error.message));
        return;
      }
      if (!data || data.length === 0) {
        list.replaceChildren(el('div', { class: 'empty' }, onlyUnreviewed ? 'সব জমা পর্যালোচিত হয়েছে।' : 'এখনও কোনো ল্যাব জমা দেওয়া হয়নি।'));
        return;
      }
      list.replaceChildren(...data.map(s => renderSubmissionCard(s, load)));
    }
    filter.addEventListener('change', load);
    await load();
  });
}

function renderSubmissionCard(s, reload) {
  const lab = state.labs.find(l => l.experiment_id === s.experiment_id) || {};
  const stu = s.student || {};
  const card = el('div', { class: 'sub-card' + (s.reviewed ? ' reviewed' : '') });
  card.appendChild(el('div', { class: 'sub-head' }, [
    el('div', { class: 'sub-stu' }, `${stu.full_name || '—'} · শ্রেণি ${stu.class_grade ? bnDigits(stu.class_grade) : '—'}`),
    el('div', { class: 'sub-meta' }, `${stu.school_name || ''} · ${bnDateTime(s.submitted_at)}`),
  ]));
  card.appendChild(el('div', { class: 'sub-exp' }, `${lab.experiment_title_bn || s.experiment_id} (অনুসন্ধান ${lab.textbook_activity_id || s.experiment_id})`));

  const grid = el('div', { class: 'sub-data' });
  grid.appendChild(renderJsonBox('পর্যবেক্ষণ', s.observations_json));
  grid.appendChild(renderJsonBox('গণনা', s.calculations_json));
  card.appendChild(grid);

  const pla = s.post_lab_answers_json;
  if (pla && (Array.isArray(pla) ? pla.length : Object.keys(pla).length)) {
    const plaBox = el('div', { class: 'box' });
    plaBox.appendChild(el('h4', {}, 'পরবর্তী প্রশ্নের উত্তর'));
    plaBox.appendChild(el('pre', {}, JSON.stringify(pla, null, 2)));
    card.appendChild(plaBox);
  }

  const fb = el('div', { class: 'sub-feedback' });
  const ta = el('textarea', { placeholder: 'শিক্ষকের মন্তব্য (ঐচ্ছিক)' });
  ta.value = s.teacher_feedback || '';
  fb.appendChild(ta);
  card.appendChild(fb);

  const actions = el('div', { class: 'sub-actions' });
  const saveBtn = el('button', { type: 'button', class: 'btn btn-ghost' }, 'শুধু মন্তব্য সংরক্ষণ করো');
  const reviewBtn = el('button', { type: 'button', class: 'btn btn-primary' }, s.reviewed ? 'আবার অপর্যালোচিত করো' : 'পর্যালোচিত চিহ্নিত করো');
  saveBtn.addEventListener('click', async () => {
    saveBtn.disabled = true;
    const { error } = await supa.from('experiment_submissions').update({ teacher_feedback: ta.value }).eq('submission_uuid', s.submission_uuid);
    saveBtn.disabled = false;
    if (error) { toast('মন্তব্য সংরক্ষণ ব্যর্থ: ' + error.message); return; }
    toast('মন্তব্য সংরক্ষিত হয়েছে');
  });
  reviewBtn.addEventListener('click', async () => {
    reviewBtn.disabled = true;
    const { error } = await supa.from('experiment_submissions').update({
      teacher_feedback: ta.value,
      reviewed: !s.reviewed,
    }).eq('submission_uuid', s.submission_uuid);
    reviewBtn.disabled = false;
    if (error) { toast('ব্যর্থ: ' + error.message); return; }
    toast(s.reviewed ? 'অপর্যালোচিত হিসেবে চিহ্নিত' : 'পর্যালোচিত হিসেবে চিহ্নিত');
    await refreshSubmissionsBadge();
    reload();
  });
  actions.appendChild(saveBtn);
  actions.appendChild(reviewBtn);
  card.appendChild(actions);
  return card;
}

function renderJsonBox(title, data) {
  const box = el('div', { class: 'box' });
  box.appendChild(el('h4', {}, title));
  if (!data || (Array.isArray(data) && data.length === 0) || (typeof data === 'object' && !Array.isArray(data) && Object.keys(data).length === 0)) {
    box.appendChild(el('pre', {}, 'কিছু নেই'));
  } else {
    box.appendChild(el('pre', {}, JSON.stringify(data, null, 2)));
  }
  return box;
}

async function renderAdminTeachers() {
  setActive('/admin/teachers');
  if (state.profile?.role !== 'admin') {
    document.getElementById('view').replaceChildren(
      el('section', {}, [
        el('h1', {}, 'প্রবেশাধিকার নেই'),
        el('p', { class: 'muted' }, 'শুধু অ্যাডমিন এই পাতা দেখতে পারেন।'),
      ])
    );
    return;
  }
  mount('tpl-admin-teachers', async view => {
    const list = view.querySelector('#teachersList');
    list.replaceChildren(el('p', { class: 'muted' }, 'লোড হচ্ছে...'));
    const { data: teachers, error: tErr } = await supa
      .from('profiles')
      .select('id,full_name,login_email,school_name,class_grade,role')
      .in('role', ['teacher', 'admin'])
      .order('full_name');
    if (tErr) {
      list.replaceChildren(el('div', { class: 'empty' }, 'শিক্ষক তালিকা আনা যায়নি: ' + tErr.message));
      return;
    }
    const { data: mappings, error: mErr } = await supa
      .from('teacher_students')
      .select('id,teacher_id,student:profiles!teacher_students_student_id_fkey(id,full_name,school_name,class_grade)');
    if (mErr) {
      list.replaceChildren(el('div', { class: 'empty' }, 'মানচিত্র আনা যায়নি: ' + mErr.message));
      return;
    }
    const { data: students, error: sErr } = await supa
      .from('profiles')
      .select('id,full_name,school_name,class_grade')
      .eq('role', 'student')
      .order('school_name')
      .order('full_name');
    if (sErr) {
      list.replaceChildren(el('div', { class: 'empty' }, 'শিক্ষার্থী তালিকা আনা যায়নি: ' + sErr.message));
      return;
    }
    if (!teachers || teachers.length === 0) {
      list.replaceChildren(el('div', { class: 'empty' }, 'কোনো অনুমোদিত শিক্ষক নেই।'));
      return;
    }
    const byTeacher = new Map();
    for (const t of teachers) byTeacher.set(t.id, []);
    for (const m of (mappings || [])) {
      const arr = byTeacher.get(m.teacher_id);
      if (arr) arr.push({ mapping_id: m.id, student: m.student });
    }
    list.replaceChildren(...teachers.map(t => renderTeacherBlock(t, byTeacher.get(t.id) || [], students, renderAdminTeachers)));
  });
}

function renderTeacherBlock(t, roster, allStudents, reload) {
  const block = el('div', { class: 'teacher-block' });
  block.appendChild(el('div', { class: 't-head' }, [
    el('div', {}, [
      el('div', { class: 't-name' }, `${t.full_name || '—'}${t.role === 'admin' ? ' · অ্যাডমিন' : ''}`),
      el('div', { class: 't-meta' }, `${t.school_name || 'স্কুল নেই'} · ${t.login_email || ''}`),
    ]),
    el('div', { class: 't-count' }, `${bnDigits(roster.length)} জন শিক্ষার্থী`),
  ]));

  const rosterRow = el('div', { class: 'roster' });
  if (roster.length === 0) {
    rosterRow.appendChild(el('div', { class: 'muted' }, 'এখনো কাউকে যুক্ত করা হয়নি।'));
  } else {
    for (const r of roster) {
      const chip = el('div', { class: 'chip' });
      chip.appendChild(el('span', {}, `${r.student?.full_name || r.student?.id || '—'} · ${r.student?.school_name || ''}`));
      const x = el('button', { type: 'button', title: 'সরাও' }, '✕');
      x.addEventListener('click', async () => {
        x.disabled = true;
        const { error } = await supa.from('teacher_students').delete().eq('id', r.mapping_id);
        if (error) { toast('সরানো যায়নি: ' + error.message); x.disabled = false; return; }
        toast('শিক্ষার্থী সরানো হয়েছে');
        reload();
      });
      chip.appendChild(x);
      rosterRow.appendChild(chip);
    }
  }
  block.appendChild(rosterRow);

  const assignedIds = new Set(roster.map(r => r.student?.id).filter(Boolean));
  const school = (t.school_name || '').trim();
  const sameSchool = allStudents.filter(s => s.school_name === school && !assignedIds.has(s.id));
  const other = allStudents.filter(s => s.school_name !== school && !assignedIds.has(s.id));

  const details = el('details');
  details.appendChild(el('summary', {}, '+ শিক্ষার্থী যোগ করো'));

  const picker = el('div', { class: 'picker' });
  const select = el('select', { multiple: true, size: 6 });
  if (sameSchool.length === 0 && other.length === 0) {
    select.appendChild(el('option', { disabled: true }, 'যোগ করার মতো কোনো শিক্ষার্থী নেই'));
  } else {
    if (sameSchool.length > 0) {
      const g = el('optgroup', { label: 'একই স্কুল' });
      for (const s of sameSchool) {
        g.appendChild(el('option', { value: s.id }, `${s.full_name} · শ্রেণি ${bnDigits(s.class_grade || 9)}`));
      }
      select.appendChild(g);
    }
    if (other.length > 0) {
      const g = el('optgroup', { label: 'অন্য স্কুল' });
      for (const s of other.slice(0, 50)) {
        g.appendChild(el('option', { value: s.id }, `${s.full_name} · ${s.school_name || '—'}`));
      }
      select.appendChild(g);
    }
  }
  const addBtn = el('button', { type: 'button', class: 'btn btn-primary' }, 'যোগ করো');
  addBtn.addEventListener('click', async () => {
    const chosen = Array.from(select.selectedOptions).map(o => o.value).filter(Boolean);
    if (chosen.length === 0) { toast('কাউকে নির্বাচন করোনি'); return; }
    addBtn.disabled = true;
    const rows = chosen.map(sid => ({ teacher_id: t.id, student_id: sid }));
    const { error } = await supa.from('teacher_students').insert(rows);
    addBtn.disabled = false;
    if (error) { toast('যোগ করা যায়নি: ' + error.message); return; }
    toast(`${bnDigits(chosen.length)} জন যোগ হয়েছে`);
    reload();
  });
  picker.appendChild(select);
  picker.appendChild(addBtn);
  details.appendChild(picker);
  block.appendChild(details);
  return block;
}

async function renderApprovals() {
  setActive('/admin/approvals');
  if (state.profile?.role !== 'admin') {
    document.getElementById('view').replaceChildren(
      el('section', {}, [
        el('h1', {}, 'প্রবেশাধিকার নেই'),
        el('p', { class: 'muted' }, 'শুধু অ্যাডমিন এই পাতা দেখতে পারেন।'),
      ])
    );
    return;
  }
  mount('tpl-approvals', async view => {
    const list = view.querySelector('#approvalsList');
    const { data, error } = await supa
      .from('profiles')
      .select('id, full_name, login_email, school_name, class_grade, role, requested_role, created_at')
      .neq('requested_role', 'student')
      .eq('role', 'student')
      .order('created_at', { ascending: true });
    if (error) {
      list.replaceChildren(el('div', { class: 'empty' }, 'তালিকা আনা যায়নি: ' + error.message));
      return;
    }
    if (!data || data.length === 0) {
      list.replaceChildren(el('div', { class: 'empty' }, 'অনুমোদনের জন্য কেউ অপেক্ষায় নেই।'));
      return;
    }
    list.replaceChildren(...data.map(p => renderApprovalRow(p, list)));
  });
}

function renderApprovalRow(p, list) {
  const row = el('div', { class: 'approval-row' });
  row.appendChild(el('div', { class: 'info' }, [
    el('div', { class: 'ttl' }, `${p.full_name || '—'} · ${p.login_email || ''}`),
    el('div', { class: 'meta' }, `${p.school_name || 'স্কুল নেই'} · অনুরোধ: ${p.requested_role === 'teacher' ? 'শিক্ষক' : 'শিক্ষার্থী'} · নিবন্ধন ${bnDateTime(p.created_at)}`),
  ]));
  const approve = el('button', { type: 'button', class: 'btn btn-primary' }, 'অনুমোদন করো');
  const reject = el('button', { type: 'button', class: 'btn btn-reject' }, 'প্রত্যাখ্যান');
  approve.addEventListener('click', async () => {
    approve.disabled = true; reject.disabled = true;
    const { error } = await supa.from('profiles').update({ role: p.requested_role }).eq('id', p.id);
    if (error) { toast('অনুমোদন ব্যর্থ: ' + error.message); approve.disabled = false; reject.disabled = false; return; }
    toast(`${p.full_name || 'ব্যবহারকারী'} অনুমোদিত হয়েছে`);
    row.remove();
    if (!list.querySelector('.approval-row')) list.replaceChildren(el('div', { class: 'empty' }, 'অনুমোদনের জন্য কেউ অপেক্ষায় নেই।'));
    refreshPendingBadge();
  });
  reject.addEventListener('click', async () => {
    approve.disabled = true; reject.disabled = true;
    const { error } = await supa.from('profiles').update({ requested_role: 'student' }).eq('id', p.id);
    if (error) { toast('প্রত্যাখ্যান ব্যর্থ: ' + error.message); approve.disabled = false; reject.disabled = false; return; }
    toast(`অনুরোধ প্রত্যাখ্যান করা হয়েছে`);
    row.remove();
    if (!list.querySelector('.approval-row')) list.replaceChildren(el('div', { class: 'empty' }, 'অনুমোদনের জন্য কেউ অপেক্ষায় নেই।'));
    refreshPendingBadge();
  });
  row.appendChild(approve);
  row.appendChild(reject);
  return row;
}

async function drawAssignmentList(container) {
  const { data, error } = await supa
    .from('assignments')
    .select('id, experiment_id, title_bn, due_at, created_at, assignment_students(id, status)')
    .eq('teacher_id', state.profile.id)
    .order('created_at', { ascending: false })
    .limit(20);
  if (error) {
    container.replaceChildren(el('div', { class: 'empty' }, 'আগের কাজ আনা যায়নি: ' + error.message));
    return;
  }
  const rows = data || [];
  if (rows.length === 0) {
    container.replaceChildren(el('div', { class: 'empty' }, 'এখনো কোনো কাজ বরাদ্দ করা হয়নি।'));
    return;
  }
  container.replaceChildren(...rows.map(a => {
    const stuRows = a.assignment_students || [];
    const total = stuRows.length;
    const submitted = stuRows.filter(r => r.status === 'submitted' || r.status === 'reviewed').length;
    const dueLine = a.due_at ? ` · শেষ: ${bnDateTime(a.due_at)}` : '';
    const lab = state.labs.find(l => l.experiment_id === a.experiment_id);
    const expLabel = lab ? (lab.textbook_activity_id || lab.experiment_id) : a.experiment_id;
    return el('div', { class: 'assign-row' }, [
      el('div', { class: 'main' }, [
        el('div', { class: 'ttl' }, a.title_bn || expLabel),
        el('div', { class: 'meta' }, `${expLabel} · তৈরি: ${bnDateTime(a.created_at)}${dueLine}`),
      ]),
      el('span', { class: 'cnt' }, `${bnDigits(submitted)} / ${bnDigits(total)} জমা`),
    ]);
  }));
}

function setActive(route) {
  document.querySelectorAll('.topnav a').forEach(a => {
    a.classList.toggle('active', a.dataset.route === route);
  });
}

function goto(path) {
  location.hash = '#' + (path.startsWith('/') ? path : '/' + path);
}

function routeTo(hash) {
  const path = hash.replace(/^#/, '') || '/';
  if (!state.session) {
    if (path === '/register') renderRegister();
    else renderLogin();
    return;
  }
  if (path === '/' || path === '') return renderOverview();
  if (path === '/students') return renderStudents();
  if (path === '/aggregates') return renderAggregates();
  if (path === '/assign') return renderAssign();
  if (path === '/submissions') return renderSubmissions();
  if (path === '/admin/approvals') return renderApprovals();
  if (path === '/admin/teachers') return renderAdminTeachers();
  if (path === '/register') { renderRegister(); return; }
  if (path.startsWith('/student/')) return renderStudent(path.slice('/student/'.length));
  goto('/');
}

document.getElementById('logoutBtn').addEventListener('click', async () => {
  await supa.auth.signOut();
  state.session = null; state.profile = null;
  goto('/login');
  renderLogin();
});

window.addEventListener('hashchange', () => routeTo(location.hash));
restoreSession();
