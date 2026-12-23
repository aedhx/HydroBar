// Dessin du popover HydroBar, partagé par template.html (Mac) et template-ios.html (image 2).
// Dépend de window.__DATA (D, dont les symboles SF rendus par symbols.swift) et de popover.css.
const D = window.__DATA;
const h = (html) => { const t = document.createElement('template'); t.innerHTML = html.trim(); return t.content.firstElementChild; };
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

/** Un symbole SF au corps `size` (points), de la couleur du texte. */
function sf(name, size, color) {
  const symbol = D.symbols[name];
  if (!symbol) throw new Error(`Symbole absent de SYMBOLS (data.cjs) : ${name}`);
  return `<i class="sf" style="width:${symbol.width * size}px;height:${symbol.height * size}px;-webkit-mask-image:url(${symbol.src})${color ? `;color:${color}` : ''}"></i>`;
}

// ProgressRingView (RingArcs) : 180 pt, trait de 12 centré sur le bord, dégradé en diagonale
// qui tourne avec l'arc : le clair en haut à droite, le profond en bas à gauche.
function ring(progress, pace) {
  const size = 180, lw = 12, r = size / 2, c = size / 2, turn = 2 * Math.PI * r;
  return `<div class="ring">
    <svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" fill="none" stroke-width="${lw}">
      <defs><linearGradient id="ring-water" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#0091ff"/><stop offset="1" stop-color="#3cd3fe"/></linearGradient></defs>
      <circle cx="${c}" cy="${c}" r="${r}" stroke="rgba(152,152,157,.3)"/>
      <circle cx="${c}" cy="${c}" r="${r}" stroke="url(#ring-water)" stroke-linecap="round" stroke-dasharray="${turn * progress} ${turn}" transform="rotate(-90 ${c} ${c})"/>
      <rect x="${c - 1.5}" y="${-(lw + 8) / 2}" width="3" height="${lw + 8}" rx="1.5" fill="rgba(255,255,255,.5)" transform="rotate(${pace * 360} ${c} ${c})"/>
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
      <span style="color:${statsOn ? 'var(--water)' : 'var(--ink-2)'}">${sf('chart.bar.fill', 14)}</span>
      <span class="title">${esc(title)}</span>
      <span>${sf('gearshape.fill', 14)}</span>
    </div>
    <div class="pop-body">${body}</div></div>`);
}

// MainContentView, de haut en bas : l'anneau, la carte du défi (`challenge` : false, 'closed'
// ou 'open'), la pastille du type de journée quand les jours off sont réglés (`chip`), la série,
// la gourde, les touches, l'ajout maintenu, le journal, « Réinitialiser ma journée ».
function mainBody({ bottle = false, challenge = false, chip = false } = {}) {
  const P = D.popover;
  return `${ring(P.progress, P.pace)}
    ${challenge ? challengeCard(challenge === 'open') : ''}
    ${chip ? `<div class="chip">${sf('briefcase', 11)}<span>${esc(P.chip)}</span></div>` : ''}
    <div class="streakline">${sf('drop.fill@medium', 11, 'var(--water)')}<span>${esc(P.streak)}</span></div>
    ${bottle ? `<div class="pad">${bottleRow()}</div>` : ''}
    <div class="pad"><div class="presets">${P.presets.map((p) => `<div class="preset">${esc(p)}</div>`).join('')}</div></div>
    <div class="pad"><div class="hold">${esc(P.hold)}</div></div>
    <div class="pad"><div class="log">${sf('chevron.right@semibold', 10)}<span>${esc(P.log)}</span></div></div>
    <div class="reset">${sf('arrow.counterclockwise', 11)}<span>${esc(P.reset)}</span></div>`;
}

// ChallengeCardMac : nom et sept pastilles, le statut à droite, un chevron ; dépliée, la règle,
// la marge restante et « Abandonner ».
function challengeCard(expanded) {
  const C = D.popover.challenge;
  const detail = expanded
    ? `<div class="cc-detail"><p>${esc(C.rule)}</p><p>${esc(C.margin)}</p><span class="cc-btn">${esc(C.giveUp)}</span></div>`
    : '';
  return `<div class="pad"><div class="cc glass">
    <div class="cc-head">
      <div class="cc-main"><div class="cc-name">${esc(C.name)}</div>
        <div class="cc-dots">${C.days.map((d) => `<i class="${d}"></i>`).join('')}</div></div>
      <span class="cc-status">${esc(C.status)}</span>
      <span class="cc-chev">${sf(expanded ? 'chevron.up' : 'chevron.down', 11)}</span>
    </div>${detail}</div></div>`;
}

function bottleRow() {
  const B = D.bottle;
  const water = 64 * .82 * (1 - B.fraction);
  return `<div class="bottle-row">
    <svg width="34" height="64" viewBox="0 0 34 64">
      <defs>
        <clipPath id="bc"><rect x="9.9" y="0" width="14.3" height="11.5" rx="3"/><rect x="0" y="9.5" width="34" height="54.5" rx="10"/></clipPath>
        <linearGradient id="bw" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3cd3fe"/><stop offset="1" stop-color="#0091ff"/></linearGradient>
      </defs>
      <g clip-path="url(#bc)"><rect width="34" height="64" fill="rgba(255,255,255,.06)"/><rect y="${64 - water}" width="34" height="${water}" fill="url(#bw)"/></g>
      <rect x="9.9" y=".75" width="14.3" height="11.5" rx="3" fill="none" stroke="rgba(255,255,255,.35)" stroke-width="1.5"/>
      <rect x=".75" y="9.5" width="32.5" height="53.75" rx="10" fill="none" stroke="rgba(255,255,255,.35)" stroke-width="1.5"/>
    </svg>
    <div><div class="status">${esc(B.status)}</div>
      <div class="marks">${B.marks.map((m, i) => `<span class="mark ${i < B.reached ? 'reached' : ''}">${esc(m)}</span>`).join('')}</div></div></div>`;
}
