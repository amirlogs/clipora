(() => {
  const root = document.documentElement;
  const THEME_KEY = 'clipora-theme';
  const lightQuery = matchMedia('(prefers-color-scheme: light)');
  let pref = 'slate';
  try { pref = localStorage.getItem(THEME_KEY) || 'slate'; } catch (e) {}

  /* ---------- Theme switcher (Dark, Light, + 5 built-in presets) ---------- */
  const resolve = (p) => (p === 'system' ? (lightQuery.matches ? 'light' : 'slate') : p);

  function applyTheme(p, save = true) {
    pref = p;
    const resolved = resolve(p);
    root.setAttribute('data-theme', resolved);
    document.querySelectorAll('[data-theme-btn]').forEach((b) =>
      b.setAttribute('aria-pressed', String(b.dataset.themeBtn === p))
    );
    const modeBtn = document.getElementById('mode-toggle-btn');
    if (modeBtn) {
      modeBtn.textContent = resolved === 'light' ? 'Dark mode' : 'Light mode';
    }
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.content = getComputedStyle(root).getPropertyValue('--bg').trim();
    if (save) { try { localStorage.setItem(THEME_KEY, p); } catch (e) {} }
  }

  document.querySelectorAll('[data-theme-btn]').forEach((b) =>
    b.addEventListener('click', () => applyTheme(b.dataset.themeBtn))
  );

  const modeBtn = document.getElementById('mode-toggle-btn');
  if (modeBtn) {
    modeBtn.addEventListener('click', () => {
      const current = root.getAttribute('data-theme');
      applyTheme(current === 'light' ? 'slate' : 'light');
    });
  }

  lightQuery.addEventListener('change', () => { if (pref === 'system') applyTheme('system', false); });
  applyTheme(pref, false);

  /* ---------- Copy buttons ---------- */
  async function copyText(text) {
    try {
      await navigator.clipboard.writeText(text);
    } catch (e) {
      const ta = document.createElement('textarea');
      ta.value = text; ta.style.position = 'fixed'; ta.style.opacity = '0';
      document.body.appendChild(ta); ta.select();
      try { document.execCommand('copy'); } catch (err) {}
      ta.remove();
    }
  }

  document.querySelectorAll('.copy').forEach((btn) => {
    btn.addEventListener('click', async () => {
      const target = btn.dataset.copyTarget && document.querySelector(btn.dataset.copyTarget);
      const text = target ? target.textContent : btn.dataset.copy;
      await copyText(text);
      const old = btn.textContent;
      btn.textContent = 'Copied';
      btn.classList.add('done');
      setTimeout(() => { btn.textContent = old; btn.classList.remove('done'); }, 1500);
    });
  });

  /* ---------- Install tabs (arrow keys supported) ---------- */
  document.querySelectorAll('[role="tablist"]').forEach((list) => {
    const tabs = [...list.querySelectorAll('[role="tab"]')];
    const select = (tab) => {
      tabs.forEach((t) => {
        const on = t === tab;
        t.setAttribute('aria-selected', String(on));
        t.tabIndex = on ? 0 : -1;
        const panel = document.getElementById(t.getAttribute('aria-controls'));
        if (panel) panel.hidden = !on;
      });
      tab.focus();
    };
    tabs.forEach((tab, i) => {
      tab.addEventListener('click', () => select(tab));
      tab.addEventListener('keydown', (e) => {
        if (e.key === 'ArrowRight') select(tabs[(i + 1) % tabs.length]);
        if (e.key === 'ArrowLeft') select(tabs[(i - 1 + tabs.length) % tabs.length]);
      });
    });
  });

  /* ---------- Interactive Search + Enter-to-Copy demo ---------- */
  const searchInput = document.getElementById('demo-search-input');
  const searchList = document.getElementById('demo-search-list');
  const searchCount = document.getElementById('demo-search-count');
  const demoClips = [
    { text: 'git clone https://github.com/amirlogs/clipora.git', meta: 'shell · 2s' },
    { text: 'sudo dnf install -y quickshell wl-clipboard jq', meta: 'dnf · 1m' },
    { text: 'clipora settings --layout', meta: 'cli · 4m' }
  ];

  function renderSearch(q) {
    if (!searchList || !searchCount) return;
    const query = (q || '').trim().toLowerCase();
    const matches = demoClips.filter((c) => !query || c.text.toLowerCase().includes(query));
    searchList.innerHTML = '';

    if (matches.length > 0) {
      searchCount.textContent = matches.length + (matches.length === 1 ? ' match' : ' matches');
      matches.forEach((m, idx) => {
        const li = document.createElement('li');
        if (idx === 0) li.className = 'active';
        const code = document.createElement('code');
        code.textContent = m.text;
        const meta = document.createElement('span');
        meta.textContent = idx === 0 ? 'Enter ↵' : m.meta;
        li.appendChild(code);
        li.appendChild(meta);
        searchList.appendChild(li);
      });
    } else {
      searchCount.textContent = '0 matches';
      const li = document.createElement('li');
      li.className = 'mock-empty-action';
      li.textContent = 'Press Enter to copy “' + q + '”';
      li.addEventListener('click', () => copyText(q));
      searchList.appendChild(li);
    }
  }

  if (searchInput) {
    renderSearch('');
    searchInput.addEventListener('input', () => renderSearch(searchInput.value));
  }

  /* ---------- Vim pane toggle demo ---------- */
  const paneBtn = document.querySelector('[data-toggle-pane]');
  const vimMock = document.getElementById('vim-mock');
  if (paneBtn && vimMock) {
    paneBtn.addEventListener('click', () => {
      const single = vimMock.classList.toggle('is-single');
      paneBtn.textContent = single ? 'Show editor pane' : 'Hide editor pane';
    });
  }

  /* ---------- Screenshot lightbox ---------- */
  const dlg = document.getElementById('lightbox');
  if (dlg) {
    const big = dlg.querySelector('img');
    document.querySelectorAll('[data-zoom]').forEach((btn) =>
      btn.addEventListener('click', () => {
        const img = btn.querySelector('img');
        big.src = btn.dataset.zoom;
        big.alt = img ? img.alt : '';
        dlg.showModal();
      })
    );
    dlg.addEventListener('click', (e) => {
      if (e.target === dlg || e.target.closest('[data-close]')) dlg.close();
    });
  }

  /* ---------- Reveal on scroll ---------- */
  const items = document.querySelectorAll('.reveal');
  if ('IntersectionObserver' in window) {
    const io = new IntersectionObserver(
      (entries) => entries.forEach((en) => {
        if (en.isIntersecting) { en.target.classList.add('in'); io.unobserve(en.target); }
      }),
      { threshold: 0.1 }
    );
    items.forEach((el) => io.observe(el));
  } else {
    items.forEach((el) => el.classList.add('in'));
  }

  /* ---------- Scroll-spy nav highlight ---------- */
  const navLinks = [...document.querySelectorAll('.links a[href^="#"]')];
  const sections = navLinks.map((a) => document.querySelector(a.getAttribute('href'))).filter(Boolean);
  if ('IntersectionObserver' in window && sections.length > 0) {
    const spy = new IntersectionObserver(
      (entries) => {
        entries.forEach((en) => {
          if (en.isIntersecting) {
            const id = '#' + en.target.id;
            navLinks.forEach((a) => a.classList.toggle('active', a.getAttribute('href') === id));
          }
        });
      },
      { rootMargin: '-40% 0px -50% 0px' }
    );
    sections.forEach((sec) => spy.observe(sec));
  }

  /* ---------- Hero shortcut chips subtle cycle ---------- */
  const chips = [...document.querySelectorAll('.keys .key-chip')];
  const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (chips.length > 1 && !reduceMotion) {
    let chipIdx = 0;
    let paused = false;
    const keysList = document.querySelector('.keys');
    if (keysList) {
      keysList.addEventListener('mouseenter', () => { paused = true; });
      keysList.addEventListener('mouseleave', () => { paused = false; });
    }
    setInterval(() => {
      if (paused) return;
      chips[chipIdx].classList.remove('is-active');
      chipIdx = (chipIdx + 1) % chips.length;
      chips[chipIdx].classList.add('is-active');
    }, 2400);
  }
})();
