// La matière des images de la fiche App Store, commune à l'iPhone et au Mac : ciels,
// mer cousue, étoiles, goutte, taille des titres.
//
// Tout se dessine dans le repère de la fiche entière : l'image de rang n montre la
// bande qui commence à (n - 1) × largeur. Vagues, coutures, brins et trames dépendent
// de cette abscisse, donc une vague sort d'une image là où elle entre dans la
// suivante (render.cjs le vérifie sur les pixels).
//
// La trame vient de felt.html : le relief des cartes de l'app (FeltTile) et les brins
// (part=fibres), rendus par render.cjs avant les images.
const FeltStore = (() => {
  // Un ciel par rang (spec § 3) : la sixième image est la nuit étoilée.
  const SKIES = ['#f79a63', '#ffcf5c', '#8fd3b6', '#f9b9a6', '#a9dcf0', '#27306f', '#ffcf5c', '#f79a63'];
  const NIGHT = 6;
  const SHADOW = '5, 13, 41';
  const RELIEF = '../HydroBar/HydroBarUI/CardAssets.xcassets/FeltTile.imageset/FeltTile.jpg';
  // La feutrine dépasse le bord droit : render.cjs compare cette bande à l'image suivante.
  const BLEED = 8;
  const DROP_RATIO = 644 / 916;
  // La silhouette de drop.png, en part de sa largeur et de sa hauteur.
  const DROP_OUTLINE = [[.5, 0], [.66, .06], [.83, .32], [.98, .56], [1, .68], [.9, .87], [.7, .98], [.5, 1],
    [.3, .98], [.1, .87], [0, .68], [.02, .56], [.17, .32], [.34, .06]];

  // Un hasard qui ne dépend que de ses arguments : la même abscisse donne le même brin.
  const hash = (i, seed) => {
    let t = Math.imul(i ^ 0x9e3779b9, 0x85ebca6b) ^ Math.imul(seed + 1, 0xc2b2ae35);
    t = Math.imul(t ^ (t >>> 15), 0x2c1b3c6d); t = Math.imul(t ^ (t >>> 12), 0x297a2d39);
    return ((t ^ (t >>> 15)) >>> 0) / 4294967296;
  };
  const noise = (x, seed) => {
    const i = Math.floor(x), f = x - i, s = f * f * (3 - 2 * f);
    return (hash(i, seed) * (1 - s) + hash(i + 1, seed) * s) * 2 - 1;
  };
  const rgb = (hex) => [1, 3, 5].map((at) => parseInt(hex.slice(at, at + 2), 16));
  // Vers le blanc (positif) ou vers le bleu nuit des ombres (négatif).
  const shade = (color, by) => {
    const goal = by > 0 ? [255, 255, 255] : [5, 13, 41];
    return `rgb(${color.map((v, i) => Math.round(v + (goal[i] - v) * Math.abs(by))).join(',')})`;
  };

  const load = (src) => { const image = new Image(); image.src = src; return image.decode().then(() => image); };
  const trace = (points, dy = 0) => {
    const path = new Path2D();
    points.forEach(([x, y], i) => (i ? path.lineTo(x, y + dy) : path.moveTo(x, y + dy)));
    return path;
  };

  /** Le peintre d'une image : `origin` est l'abscisse de son bord gauche dans la fiche. */
  async function painter({ width: visible, height, origin, fibres }) {
    const width = visible + BLEED;
    const [relief, strands] = await Promise.all([load(RELIEF), load(fibres.src)]);
    const scale = window.devicePixelRatio;

    const layer = (zIndex) => {
      const canvas = document.createElement('canvas');
      canvas.className = 'felt-layer';
      canvas.width = width * scale; canvas.height = height * scale;
      canvas.style.cssText = `width:${width}px;height:${height}px;z-index:${zIndex}`;
      document.body.appendChild(canvas);
      const pen = canvas.getContext('2d');
      pen.scale(scale, scale);
      pen.translate(-origin, 0);
      return pen;
    };

    const pattern = (pen, image, side) => {
      const fill = pen.createPattern(image, 'repeat');
      fill.setTransform(new DOMMatrix().scale(side / image.width));
      return fill;
    };
    const texture = (pen, path, grain) => {
      pen.save();
      pen.clip(path);
      pen.globalCompositeOperation = 'multiply'; pen.globalAlpha = 0.22 * grain;
      pen.fillStyle = pattern(pen, relief, 300);
      pen.fillRect(origin, 0, width, height);
      pen.globalCompositeOperation = 'soft-light'; pen.globalAlpha = grain;
      pen.fillStyle = pattern(pen, strands, fibres.side);
      pen.fillRect(origin, 0, width, height);
      pen.restore();
    };

    // Les brins qui dépassent d'un bord. `edge` va de gauche à droite, le dehors en
    // haut : une forme fermée se donne donc dans le sens des aiguilles d'une montre.
    const fuzz = (pen, edge, color, seed, reach) => {
      pen.save();
      pen.lineCap = 'round';
      for (let i = 1; i < edge.length; i += 1) {
        const [[ax, ay], [bx, by]] = [edge[i - 1], edge[i]];
        if (Math.max(ax, bx) < origin - 20 || Math.min(ax, bx) > origin + width + 20) continue;
        const span = Math.hypot(bx - ax, by - ay);
        const out = Math.atan2(by - ay, bx - ax) - Math.PI / 2;
        const count = Math.floor(span * 3.4 + hash(i, seed));
        for (let j = 0; j < count; j += 1) {
          const at = (k) => hash(i * 64 + j * 8 + k, seed + 7);
          const along = at(0), depth = at(1) * 4 * reach;
          const x = ax + (bx - ax) * along - Math.cos(out) * depth, y = ay + (by - ay) * along - Math.sin(out) * depth;
          const angle = out + (at(2) - 0.5) * 2.7, length = (2.6 + at(3) * at(3) * 5.4) * reach;
          const [ex, ey] = [x + Math.cos(angle) * length, y + Math.sin(angle) * length];
          const bend = (at(4) - 0.5) * length;
          pen.lineWidth = 0.5 + at(5) * 0.6;
          pen.globalAlpha = 0.4 + at(6) * 0.45;
          pen.strokeStyle = shade(color, (at(7) - 0.45) * 0.3);
          pen.beginPath(); pen.moveTo(x, y);
          pen.quadraticCurveTo((x + ex) / 2 - Math.sin(angle) * bend, (y + ey) / 2 + Math.cos(angle) * bend, ex, ey);
          pen.stroke();
        }
      }
      pen.restore();
    };

    /** Une pièce de feutrine : ombre douce, aplat, trame (`grain`, de 0 à 1), brins du bord. */
    const piece = (pen, outline, hex, { edge = outline, seed = 1, hair = 1, blur = 16, lift = -5, shadow = 0.5, grain = 1 } = {}) => {
      const path = trace(outline);
      pen.save();
      if (shadow) {
        pen.shadowColor = `rgba(${SHADOW}, ${shadow})`; pen.shadowBlur = blur * scale; pen.shadowOffsetY = lift * scale;
      }
      pen.fillStyle = hex;
      pen.fill(path);
      pen.restore();
      if (grain) texture(pen, path, grain);
      if (edge) fuzz(pen, edge, rgb(hex), seed, hair);
    };

    /** Une couture : le creux du fil, le fil, son brillant. */
    const stitch = (pen, points, hex, { size = 3.8, dash = [15, 12] } = {}) => {
      pen.save();
      pen.lineCap = 'round'; pen.lineJoin = 'round';
      pen.setLineDash(dash);
      pen.lineWidth = size + 1; pen.strokeStyle = `rgba(${SHADOW}, .3)`;
      pen.stroke(trace(points, 1.4));
      pen.lineWidth = size; pen.strokeStyle = hex;
      pen.stroke(trace(points));
      pen.restore();
    };

    const sky = (pen, hex) => piece(pen, [[origin - 60, -60], [origin + width + 60, -60],
      [origin + width + 60, height + 60], [origin - 60, height + 60]], hex, { edge: null, shadow: 0 });

    const level = ([base, swell, length, phase], x) => base + Math.sin(x / length + phase) * swell
      + Math.sin(x / (length * 0.47) + phase * 2) * swell * 0.22;

    /** Une vague : [hauteur, amplitude, longueur, phase, couleur, fil] (cotes de la maquette). */
    const wave = (pen, shape, seed) => {
      const [color, thread] = shape.slice(4);
      const end = origin + width + 80;
      const crest = [], seam = [];
      // Le tireté part toujours du bord gauche de la fiche : il se raccorde lui aussi.
      for (let x = -80; x <= end; x += 2) {
        const y = level(shape, x);
        seam.push([x, y + 18]);
        crest.push([x, y + noise(x / 9, seed) * 1.6 + noise(x / 3.1, seed + 50) * 0.8]);
      }
      piece(pen, [...crest, [end, height + 60], [-80, height + 60]], color, { edge: crest, seed });
      stitch(pen, seam, thread);
    };

    /** Une étoile à quatre branches, découpée dans la feutrine. `x` part du bord de l'image. */
    const star = (pen, [x, y, size], seed) => {
      // Pointes fines et creux nets, comme sur la maquette : à cette taille, des brins
      // longs en feraient une croix. Le bout de chaque branche est à peine arrondi.
      const at = (angle, reach) => [origin + x + Math.cos(angle) * reach, y + Math.sin(angle) * reach];
      const outline = [];
      for (let branch = 0; branch < 4; branch += 1) {
        const angle = (branch - 1) * Math.PI / 2;
        for (const turn of [-0.07, 0, 0.07]) outline.push(at(angle + turn, size * (turn ? 0.95 : 1)));
        outline.push(at(angle + Math.PI / 4, size * 0.42));
      }
      piece(pen, [...outline, outline[0]], '#ffe9a8', { seed, hair: 0.22, blur: 7, lift: 3, shadow: 0.55 });
    };

    /** La hauteur d'une vague au bord droit de l'image. */
    const leaves = (shape) => level(shape, origin + visible);

    return { layer, piece, stitch, sky, wave, star, leaves };
  }

  /** Le contour d'un rectangle aux coins ronds, dans le sens des aiguilles d'une montre, fermé. */
  const rounded = ({ x, y, width, height, radius }) => {
    const points = [];
    [[x + width - radius, y + radius, -90], [x + width - radius, y + height - radius, 0],
      [x + radius, y + height - radius, 90], [x + radius, y + radius, 180]].forEach(([cx, cy, from]) => {
      for (let turn = 0; turn <= 90; turn += 6) {
        const angle = (from + turn) * Math.PI / 180;
        points.push([cx + Math.cos(angle) * radius, cy + Math.sin(angle) * radius]);
      }
    });
    return [...points, points[0]];
  };

  // MARK: Goutte et titres

  /** Un contour donné en parts d'un cadre, dans la page, une fois le cadre penché. */
  const tilted = (outline, { x, y, width, height, tilt }) => {
    const turn = tilt * Math.PI / 180;
    return outline.map(([u, v]) => {
      const [dx, dy] = [(u - 0.5) * width, (v - 0.5) * height];
      return [x + width / 2 + dx * Math.cos(turn) - dy * Math.sin(turn), y + height / 2 + dx * Math.sin(turn) + dy * Math.cos(turn)];
    });
  };

  /** La goutte, dans la page : le navigateur pose son ombre. */
  function drop({ x, y, height, tilt = 0, z = 1 }) {
    const image = new Image();
    image.className = 'felt-drop';
    image.src = 'assets/drop.png';
    image.style.cssText = `left:${x}px;top:${y}px;width:${height * DROP_RATIO}px;height:${height}px;transform:rotate(${tilt}deg);z-index:${z}`;
    document.body.appendChild(image);
    image.outline = tilted(DROP_OUTLINE, { x, y, width: height * DROP_RATIO, height, tilt });
    return image;
  }

  const inside = ([x, y], outline) => outline.reduce((odd, [ax, ay], i) => {
    const [bx, by] = outline[(i + 1) % outline.length];
    return (ay > y) !== (by > y) && x < ((bx - ax) * (y - ay)) / (by - ay) + ax ? !odd : odd;
  }, false);
  /** Un rectangle de la page touche-t-il cette silhouette ? */
  const overlaps = (outline, { left, top, right, bottom }) => {
    for (let x = left; x <= right + 5; x += 6) {
      for (let y = top; y <= bottom + 5; y += 6) if (inside([Math.min(x, right), Math.min(y, bottom)], outline)) return true;
    }
    return false;
  };
  /** Le texte (ligne par ligne) touche-t-il la goutte, à `margin` près ? */
  function hits(element, outline, margin = 18) {
    const range = document.createRange();
    range.selectNodeContents(element);
    return [...range.getClientRects()].some(({ left, top, right, bottom }) => overlaps(outline, { left, top, right: right + margin, bottom }));
  }

  /** Réduit le titre, puis le sous-titre, jusqu'à tenir dans la boîte sans toucher la
      goutte. Un titre sous `floor` points ou un texte qui ne tient pas : render.cjs le signale. */
  function fit(copy, { title, min, floor, sub, subMin, avoid }) {
    const h1 = copy.querySelector('h1'), p = copy.querySelector('p');
    const clash = (element) => avoid && hits(element, avoid);
    const tall = () => copy.scrollHeight > copy.clientHeight + 1;
    let size = title, small = sub;
    const apply = () => { h1.style.fontSize = `${size}px`; p.style.fontSize = `${small}px`; p.style.marginTop = `${Math.round(size * 0.27)}px`; };
    apply();
    while (small > subMin && clash(p)) { small -= 0.5; apply(); }
    while (size > min && (h1.scrollWidth > h1.clientWidth + 1 || tall() || clash(h1) || clash(p))) { size -= 1; apply(); }
    copy.dataset.small = size < floor ? size : '';
    copy.dataset.size = `${size}/${small}`;
    copy.dataset.clash = clash(h1) || clash(p) ? 'yes' : '';
  }

  return { SKIES, NIGHT, BLEED, painter, rounded, drop, fit, overlaps, tilted };
})();
