// Dessin du popover HydroBar, partagé par template.html (Mac) et template-ios.html (écran 6).
// Dépend de window.__DATA (D) et de popover.css.
const D = window.__DATA;
const h = (html) => { const t = document.createElement('template'); t.innerHTML = html.trim(); return t.content.firstElementChild; };
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

// Icônes : formes simples, à la manière des SF Symbols.
const POPICON = {
  chart: '<svg viewBox="0 0 16 16" fill="currentColor"><rect x="1" y="8" width="3.5" height="7" rx="1"/><rect x="6.25" y="4" width="3.5" height="11" rx="1"/><rect x="11.5" y="1" width="3.5" height="14" rx="1"/></svg>',
  gear: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M19.4 13a7.6 7.6 0 0 0 0-2l2.1-1.6-2-3.5-2.5 1a7.4 7.4 0 0 0-1.7-1L15 3h-4l-.4 2.9a7.4 7.4 0 0 0-1.7 1l-2.5-1-2 3.5L6.5 11a7.6 7.6 0 0 0 0 2l-2.1 1.6 2 3.5 2.5-1c.5.4 1.1.7 1.7 1L11 21h4l.4-2.9c.6-.3 1.2-.6 1.7-1l2.5 1 2-3.5zM13 15.5a3.5 3.5 0 1 1 0-7 3.5 3.5 0 0 1 0 7z"/></svg>',
  briefcase: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M20 7h-4V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v2H4a2 2 0 0 0-2 2v10a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2zM10 5h4v2h-4z"/></svg>',
  chevron: '<svg viewBox="0 0 10 10" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M3.5 1.5 7 5l-3.5 3.5"/></svg>',
  chevronDown: '<svg viewBox="0 0 10 10" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M1.5 3.5 5 7l3.5-3.5"/></svg>',
  chevronUp: '<svg viewBox="0 0 10 10" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M1.5 6.5 5 3l3.5 3.5"/></svg>',
  reset: '<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M3 8a5 5 0 1 0 1.5-3.6"/><path d="M3 2v3h3"/></svg>',
};

function ring(progress, pace) {
  const size = 180, lw = 12, r = (size - lw) / 2, c = 2 * Math.PI * r;
  const angle = pace * 360 - 90, rad = angle * Math.PI / 180;
  const px = size / 2 + r * Math.cos(rad), py = size / 2 + r * Math.sin(rad);
  return `<div class="ring">
    <svg width="${size}" height="${size}">
      <defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#0a84ff"/><stop offset="1" stop-color="#64d2ff"/></linearGradient></defs>
      <circle cx="90" cy="90" r="${r}" fill="none" stroke="rgba(142,142,147,.3)" stroke-width="${lw}"/>
      <circle cx="90" cy="90" r="${r}" fill="none" stroke="url(#g)" stroke-width="${lw}" stroke-linecap="round"
        stroke-dasharray="${c * progress} ${c}" transform="rotate(-90 90 90)"/>
      <rect x="${px - 1.5}" y="${py - 10}" width="3" height="20" rx="1.5" fill="rgba(245,245,247,.55)" transform="rotate(${angle + 90} ${px} ${py})"/>
    </svg>
    <div class="center">
      <div class="value">${esc(D.popover.percent)}</div>
      <div class="amounts">${esc(D.popover.amounts)}</div>
      <div class="pace">${esc(D.popover.paceCaption)}</div>
    </div></div>`;
}

// Le popover seul, sans placement : l'appelant le pose où il veut.
function popoverEl({ body, title = D.popover.title, statsOn = false, top = 38 }) {
  return h(`<div class="popover" style="top:${top}px">
    <div class="pop-head">
      <span style="color:${statsOn ? 'var(--water)' : 'var(--ink-2)'}">${POPICON.chart}</span>
      <span class="title">${esc(title)}</span>
      <span>${POPICON.gear}</span>
    </div>
    <div class="pop-body">${body}</div></div>`);
}

// Comme MainContentView : l'anneau, la carte du défi (ChallengeCardMac), la pastille du
// type de journée, puis les touches. `expanded` : la carte dépliée, comme après un clic.
// `challenge: false`, `chip: false` : sans la carte du défi ni la pastille du type de journée
// (écran 6 de l'iPhone, dont l'Aujourd'hui n'a ni l'une ni l'autre).
function mainBody({ bottle = false, expanded = false, challenge = true, chip = true } = {}) {
  const P = D.popover;
  return `${ring(P.progress, P.pace)}
    ${challenge ? challengeCard(expanded) : ''}
    ${chip ? `<div class="chip">${POPICON.briefcase}<span>${esc(P.chip)}</span></div>` : ''}
    ${bottle ? `<div class="pad">${bottleRow()}</div>` : ''}
    <div class="pad"><div class="presets">${P.presets.map((p) => `<div class="preset">${esc(p)}</div>`).join('')}</div></div>
    <div class="pad"><div class="hold">${esc(P.hold)}</div></div>
    <div class="pad"><div class="log">${POPICON.chevron}<span>${esc(P.log)}</span></div></div>
    <div class="reset">${POPICON.reset}<span>${esc(P.reset)}</span></div>`;
}

// ChallengeCardMac : nom et sept pastilles, le statut à droite, un chevron ; dépliée, la règle,
// la marge restante et « Abandonner ».
function challengeCard(expanded) {
  const C = D.popover.challenge;
  const detail = expanded
    ? `<div class="cc-detail"><p>${esc(C.rule)}</p><p>${esc(C.margin)}</p><span class="cc-btn">${esc(C.giveUp)}</span></div>`
    : '';
  return `<div class="pad"><div class="cc">
    <div class="cc-head">
      <div class="cc-main"><div class="cc-name">${esc(C.name)}</div>
        <div class="cc-dots">${C.days.map((d) => `<i class="${d}"></i>`).join('')}</div></div>
      <span class="cc-status">${esc(C.status)}</span>
      <span class="cc-chev">${expanded ? POPICON.chevronUp : POPICON.chevronDown}</span>
    </div>${detail}</div></div>`;
}

function bottleRow() {
  const B = D.bottle;
  const water = 64 * .82 * (1 - B.fraction);
  return `<div class="bottle-row">
    <svg width="34" height="64" viewBox="0 0 34 64">
      <defs>
        <clipPath id="bc"><rect x="9.9" y="0" width="14.3" height="11.5" rx="3"/><rect x="0" y="9.5" width="34" height="54.5" rx="10"/></clipPath>
        <linearGradient id="bw" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#64d2ff"/><stop offset="1" stop-color="#0a84ff"/></linearGradient>
      </defs>
      <g clip-path="url(#bc)"><rect width="34" height="64" fill="rgba(255,255,255,.06)"/><rect y="${64 - water}" width="34" height="${water}" fill="url(#bw)"/></g>
      <rect x="9.9" y=".75" width="14.3" height="11.5" rx="3" fill="none" stroke="rgba(255,255,255,.35)" stroke-width="1.5"/>
      <rect x=".75" y="9.5" width="32.5" height="53.75" rx="10" fill="none" stroke="rgba(255,255,255,.35)" stroke-width="1.5"/>
    </svg>
    <div><div class="status">${esc(B.status)}</div>
      <div class="marks">${B.marks.map((m, i) => `<span class="mark ${i < B.reached ? 'reached' : ''}">${esc(m)}</span>`).join('')}</div></div></div>`;
}
