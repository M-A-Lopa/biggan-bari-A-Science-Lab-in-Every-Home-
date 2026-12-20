/* Biggan Bari Stage 1 browser core: ContentLoader, LocalDB (localStorage), BanglaUtils.
   Matches app/scripts/utilities/bangla_utils.gd, content_loader.gd, and local_db.gd. */
(function (global) {
  'use strict';

  var EN_TO_BN = { '0':'০','1':'১','2':'২','3':'৩','4':'৪','5':'৫','6':'৬','7':'৭','8':'৮','9':'৯' };
  var BN_TO_EN = { '০':'0','১':'1','২':'2','৩':'3','৪':'4','৫':'5','৬':'6','৭':'7','৮':'8','৯':'9' };

  var BanglaUtils = {
    toBanglaDigits: function (val) {
      return String(val).replace(/[0-9]/g, function (d) { return EN_TO_BN[d] || d; });
    },
    toLatinDigits: function (text) {
      return String(text || '').replace(/[০-৯]/g, function (d) { return BN_TO_EN[d] || d; }).replace(/−/g, '-');
    },
    formatQuantityBn: function (num, unit, useCommas) {
      var s = String(num);
      if (useCommas) {
        var parts = s.split('.');
        parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ',');
        s = parts.join('.');
      }
      var bn = this.toBanglaDigits(s);
      return unit ? (bn + ' ' + unit) : bn;
    },
    parseStudentNumberAndUnit: function (raw) {
      var latin = this.toLatinDigits(raw).trim().replace(/,/g, '');
      var m = latin.match(/^([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)\s*(.*)$/);
      if (!m) return { ok: false, value: 0, unit: latin, rawLatin: latin };
      var n = Number(m[1]);
      if (!Number.isFinite(n)) return { ok: false, value: 0, unit: m[2].trim(), rawLatin: latin };
      return { ok: true, value: n, unit: m[2].trim(), rawLatin: latin };
    }
  };

  var ContentLoader = {
    cache: null,
    loadAll: async function (basePath) {
      if (this.cache) return this.cache;
      var base = (basePath || '../dataset/physics').replace(/\/$/, '');
      var files = [
        'manifest.json', 'chapters_meta.json', 'mission_scenes.json',
        'mission_challenges.json', 'folafol_jachai.json', 'answer_verification.json',
        'formula_registry.json', 'concept_registry.json', 'misconception_registry.json',
        'virtual_lab_experiments.json', 'virtual_lab_parameters.json',
        'bondhu_bot.json', 'reference_tables.json', 'textbook_errata.json'
      ];
      var out = {};
      await Promise.all(files.map(async function (f) {
        var res = await fetch(base + '/' + f);
        if (!res.ok) throw new Error('Failed to load ' + f);
        out[f.replace('.json', '')] = await res.json();
      }));
      this.cache = out;
      return out;
    }
  };

  var DB_KEY = 'biggan_bari_local_db_v1';
  function defaultStore() {
    var now = new Date().toISOString();
    return {
      schema_version: 1,
      profile: null,
      chapter_progress: {
        PHY_CH01: { chapter_id: 'PHY_CH01', chapter_number: 1, unlocked: 1, mission_started: 0, mission_completed: 0, current_scene_order: 1, folafol_passed: 0, best_score_pct: 0, mastery_pct: 0, updated_at: now },
        PHY_CH02: { chapter_id: 'PHY_CH02', chapter_number: 2, unlocked: 0, mission_started: 0, mission_completed: 0, current_scene_order: 1, folafol_passed: 0, best_score_pct: 0, mastery_pct: 0, updated_at: now },
        PHY_CH03: { chapter_id: 'PHY_CH03', chapter_number: 3, unlocked: 0, mission_started: 0, mission_completed: 0, current_scene_order: 1, folafol_passed: 0, best_score_pct: 0, mastery_pct: 0, updated_at: now },
        PHY_CH04: { chapter_id: 'PHY_CH04', chapter_number: 4, unlocked: 0, mission_started: 0, mission_completed: 0, current_scene_order: 1, folafol_passed: 0, best_score_pct: 0, mastery_pct: 0, updated_at: now }
      },
      mission_progress: {},
      attempts: [],
      errors: [],
      sync_queue: []
    };
  }
  function uuidv4() {
    if (global.crypto && global.crypto.randomUUID) return global.crypto.randomUUID();
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function (c) {
      var r = (Math.random() * 16) | 0;
      return (c === 'x' ? r : (r & 0x3) | 0x8).toString(16);
    });
  }

  var LocalDB = {
    load: function () {
      try {
        var raw = global.localStorage.getItem(DB_KEY);
        return raw ? JSON.parse(raw) : defaultStore();
      } catch (e) {
        return defaultStore();
      }
    },
    save: function (store) {
      global.localStorage.setItem(DB_KEY, JSON.stringify(store));
    },
    getProfile: function () { return this.load().profile; },
    upsertProfile: function (data) {
      var s = this.load();
      var now = new Date().toISOString();
      s.profile = Object.assign({ role: 'student', consent_marked: 0, created_at: now }, s.profile || {}, data, { updated_at: now });
      this.save(s);
      return s.profile;
    },
    getAllChapterProgress: function () {
      var cp = this.load().chapter_progress;
      return Object.keys(cp).sort().map(function (k) { return cp[k]; });
    },
    recordAttempt: function (entry) {
      var s = this.load();
      var now = new Date().toISOString();
      var attemptUuid = entry.attempt_uuid || uuidv4();
      var studentId = (s.profile && s.profile.user_id) || '';
      var rec = Object.assign({ attempt_uuid: attemptUuid, student_id: studentId, created_at: now, synced: 0 }, entry);
      s.attempts.push(rec);
      s.sync_queue.push({ event_uuid: uuidv4(), student_id: studentId, activity_id: rec.activity_id || '', event_type: 'attempt_recorded', payload_json: JSON.stringify(rec), sync_status: 'pending', retry_count: 0, created_at: now, updated_at: now });
      if (!rec.is_correct) {
        var err = { error_uuid: uuidv4(), attempt_uuid: attemptUuid, student_id: studentId, activity_id: rec.activity_id || '', chapter_id: rec.chapter_id || '', concept_id: rec.concept_id || '', student_answer: rec.submitted_answer || '', accepted_answer: rec.accepted_answer || '', error_category: rec.error_category || '', misconception_id: rec.misconception_id || '', explanation_bn: rec.explanation_bn || '', reviewed: 0, created_at: now, synced: 0 };
        s.errors.push(err);
        s.sync_queue.push({ event_uuid: uuidv4(), student_id: studentId, activity_id: rec.activity_id || '', event_type: 'error_logged', payload_json: JSON.stringify(err), sync_status: 'pending', retry_count: 0, created_at: now, updated_at: now });
      }
      this.save(s);
      return attemptUuid;
    }
  };

  var SUPABASE_URL = 'https://phsipwlhuvueybryqxnv.supabase.co';
  var SUPABASE_KEY = 'sb_publishable_QNXpO49aqwCgQOm0Rv6D1Q_Ym0hmqxl';

  var SupabaseClient = {
    isOnline: false,
    headers: function (token) {
      var h = { 'apikey': SUPABASE_KEY, 'Content-Type': 'application/json', 'Accept': 'application/json' };
      if (token) h['Authorization'] = 'Bearer ' + token;
      return h;
    },
    hasSavedSession: function () {
      var p = LocalDB.getProfile();
      return !!(p && p.user_id && (p.access_token || p.refresh_token));
    },
    _req: async function (method, path, body, token) {
      try {
        var res = await fetch(SUPABASE_URL + path, {
          method: method,
          headers: this.headers(token),
          body: body ? JSON.stringify(body) : undefined
        });
        var txt = await res.text();
        var data = txt ? JSON.parse(txt) : {};
        this.isOnline = true;
        return { ok: res.ok, code: res.status, data: data };
      } catch (e) {
        this.isOnline = false;
        return { ok: false, code: 0, data: { message: String(e) } };
      }
    },
    signUpStudent: async function (payload) {
      var res = await this._req('POST', '/auth/v1/signup', {
        email: payload.email.trim(),
        password: payload.password,
        data: {
          full_name: payload.full_name.trim(),
          school_name: payload.school_name.trim(),
          class_grade: Number(payload.class_grade || 9),
          guardian_contact: payload.guardian_contact.trim(),
          privacy_accepted: !!payload.privacy_accepted
        }
      });
      if (!res.ok) return { ok: false, message_bn: 'নিবন্ধন ব্যর্থ হয়েছে (' + res.code + ')।' };
      var d = res.data || {};
      var u = d.user || d;
      if (u && u.id) {
        LocalDB.upsertProfile({
          user_id: u.id,
          full_name: payload.full_name.trim(),
          login_email: payload.email.trim(),
          guardian_contact: payload.guardian_contact.trim(),
          school_name: payload.school_name.trim(),
          class_grade: Number(payload.class_grade || 9),
          role: 'student',
          consent_marked: 0,
          access_token: d.access_token || '',
          refresh_token: d.refresh_token || '',
          privacy_accepted: payload.privacy_accepted ? 1 : 0
        });
      }
      var needsVerify = !d.access_token;
      return {
        ok: true,
        needs_email_verify: needsVerify,
        message_bn: needsVerify ? 'অ্যাকাউন্ট তৈরি হয়েছে! ইমেইল নিশ্চিত করে লগইন করো।' : 'নিবন্ধন সফল হয়েছে!'
      };
    },
    signInStudent: async function (email, password) {
      var res = await this._req('POST', '/auth/v1/token?grant_type=password', { email: email.trim(), password: password });
      if (!res.ok) return { ok: false, message_bn: 'ইমেইল বা পাসওয়ার্ড সঠিক নয়।' };
      var d = res.data || {};
      var u = d.user || {};
      var m = u.user_metadata || {};
      LocalDB.upsertProfile({
        user_id: u.id || '',
        full_name: m.full_name || '',
        login_email: email.trim(),
        guardian_contact: m.guardian_contact || '',
        school_name: m.school_name || '',
        class_grade: Number(m.class_grade || 9),
        role: 'student',
        access_token: d.access_token || '',
        refresh_token: d.refresh_token || '',
        privacy_accepted: 1
      });
      return { ok: true, message_bn: 'লগইন সফল হয়েছে!' };
    },
    sendPasswordReset: async function (email) {
      var res = await this._req('POST', '/auth/v1/recover', { email: email.trim() });
      return res.ok
        ? { ok: true, message_bn: 'পাসওয়ার্ড রিসেট লিংক পাঠানো হয়েছে।' }
        : { ok: false, message_bn: 'ইমেইল পাঠানো যায়নি (' + res.code + ')।' };
    },
    logout: function () {
      var s = LocalDB.load();
      if (s.profile) {
        s.profile.access_token = '';
        s.profile.refresh_token = '';
        LocalDB.save(s);
      }
    }
  };

  global.BigganBariCore = {
    BanglaUtils: BanglaUtils,
    ContentLoader: ContentLoader,
    LocalDB: LocalDB,
    SupabaseClient: SupabaseClient
  };
})(window);
