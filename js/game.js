/* Bloody Blox — side-view physics sandbox. No build step. */
(() => {
  const canvas = document.getElementById("view");
  const ctx = canvas.getContext("2d");

  const GRAVITY = 2100;
  const STEP = 1 / 120;
  const SLOP = 0.8;
  const ITEM_KEYS = {
    Digit1: "blox",
    Digit2: "crate",
    Digit3: "metal",
    Digit4: "glass",
    Digit5: "barrel",
    Digit6: "pistol",
    Digit7: "shotgun",
    Digit8: "blade",
    Digit9: "grenade",
  };
  const BOOMS = {
    grenade: { radius: 280, power: 720, damage: 72, structure: 130, shake: 10 },
    barrel: { radius: 320, power: 920, damage: 86, structure: 140, shake: 14 },
  };

  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  const COPY = {
    en: {
      group: { people: "People", objects: "Objects", weapons: "Weapons", tools: "Tools" },
      item: {
        crate: "Crate", metal: "Metal", glass: "Glass", barrel: "Barrel",
        pistol: "Pistol", shotgun: "Shotgun", blade: "Blade", grenade: "Grenade",
      },
      drag: "Drag",
      delete: "Delete",
      pause: "Pause",
      resume: "Resume",
      reset: "Reset",
      hint: "Click to place · Tap a weapon to fire · Wheel rotates · Right-click deletes",
      room: [
        "Pick something on the left",
        "and click in the room.",
        "",
        "Tap a weapon to fire.",
        "Grenades bounce, then boom.",
      ],
      fire: "Fire",
      slash: "Slash",
      full: "The room is full.",
      pausedWord: "Paused",
      language: "Language",
      aria: { room: "Play room", catalog: "Parts", tools: "Tools" },
      title: {
        blox: "Blox (1)", crate: "Crate (2)", metal: "Metal (3)", glass: "Glass (4)",
        barrel: "Barrel (5)", pistol: "Pistol (6)", shotgun: "Shotgun (7)",
        blade: "Blade (8)", grenade: "Grenade (9)",
        drag: "Drag (Esc)", delete: "Delete (X)", pause: "Pause (Space)", reset: "Reset (R)",
        resume: "Resume (Space)",
      },
    },
    de: {
      group: { people: "Menschen", objects: "Objekte", weapons: "Waffen", tools: "Werkzeuge" },
      item: {
        crate: "Kiste", metal: "Metall", glass: "Glas", barrel: "Fass",
        pistol: "Pistole", shotgun: "Flinte", blade: "Klinge", grenade: "Granate",
      },
      drag: "Ziehen",
      delete: "Löschen",
      pause: "Pause",
      resume: "Weiter",
      reset: "Zurücksetzen",
      hint: "Klick setzt · Waffe antippen feuert · Rad dreht · Rechtsklick löscht",
      room: [
        "Wähle links ein Teil",
        "und klicke in den Raum.",
        "",
        "Waffen antippen feuert.",
        "Granaten hüpfen, dann bumm.",
      ],
      fire: "Feuern",
      slash: "Schlagen",
      full: "Der Raum ist voll.",
      pausedWord: "Pause",
      language: "Sprache",
      aria: { room: "Spielraum", catalog: "Bauteile", tools: "Werkzeuge" },
      title: {
        blox: "Blox (1)", crate: "Kiste (2)", metal: "Metall (3)", glass: "Glas (4)",
        barrel: "Fass (5)", pistol: "Pistole (6)", shotgun: "Flinte (7)",
        blade: "Klinge (8)", grenade: "Granate (9)",
        drag: "Ziehen (Esc)", delete: "Löschen (X)", pause: "Pause (Leertaste)",
        reset: "Zurücksetzen (R)", resume: "Weiter (Leertaste)",
      },
    },
  };

  const LANG_KEY = "bloody-blox-lang";
  let lang = "en";
  try {
    const saved = sessionStorage.getItem(LANG_KEY);
    if (saved === "en" || saved === "de") lang = saved;
  } catch (err) { /* private mode */ }

  function lookup(dict, path) {
    return path.split(".").reduce((obj, key) => (obj == null ? obj : obj[key]), dict);
  }
  function t(path) {
    const value = lookup(COPY[lang], path);
    return value === undefined ? lookup(COPY.en, path) : value;
  }

  const state = {
    tool: "spawn",
    item: "blox",
    paused: false,
    pristine: true,
    placeAngle: 0,
    aimOverride: false,
  };

  const mouse = { x: 0, y: 0, in: false, down: false };
  const pointerV = { x: 0, y: 0 };
  const drag = { body: null, lx: 0, ly: 0, moved: 0, sx: 0, sy: 0, px: 0, py: 0 };
  const room = { left: 180, right: 1100, top: 8, bottom: 640 };

  let viewW = 1280;
  let viewH = 720;
  let dpr = 1;
  let bodies = [];
  let joints = [];
  let bullets = [];
  let particles = [];
  let decals = [];
  let flashes = [];
  let arcs = [];
  const fxQueue = [];
  const pendingHits = [];
  const hitPairs = new Set();
  let spawnSeq = 1;
  let groupSeq = 1;
  let uidSeq = 1;
  let acc = 0;
  let lastTime = 0;
  let shake = 0;
  let toastMsg = "";
  let toastT = 0;
  let bg = null;
  let bgKey = "";
  let audioCtx = null;
  let lastSnd = 0;
  let boomDepth = 0;
  let lastPX = 0;
  let lastPY = 0;
  let lastPT = 0;

  function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }
  function normAngle(a) {
    const t = Math.PI * 2;
    a = (a + Math.PI) % t;
    if (a < 0) a += t;
    return a - Math.PI;
  }
  function worldPoint(b, lx, ly) {
    const c = Math.cos(b.angle);
    const s = Math.sin(b.angle);
    return [b.x + c * lx - s * ly, b.y + s * lx + c * ly];
  }
  function localPoint(b, x, y) {
    const dx = x - b.x;
    const dy = y - b.y;
    const c = Math.cos(b.angle);
    const s = Math.sin(b.angle);
    return [dx * c + dy * s, -dx * s + dy * c];
  }
  function roundPath(g, x, y, w, h, r) {
    const rr = Math.max(0, Math.min(r, w / 2, h / 2));
    g.beginPath();
    g.moveTo(x + rr, y);
    g.arcTo(x + w, y, x + w, y + h, rr);
    g.arcTo(x + w, y + h, x, y + h, rr);
    g.arcTo(x, y + h, x, y, rr);
    g.arcTo(x, y, x + w, y, rr);
    g.closePath();
  }

  function makeBody(o) {
    const mass = o.mass ?? 1;
    let invMass = 0;
    let invInertia = 0;
    if (!o.static) {
      invMass = 1 / mass;
      const w = (o.hw || 1) * 2;
      const h = (o.hh || 1) * 2;
      const inertia = o.shape === "circle"
        ? 0.5 * mass * o.hw * o.hw
        : mass * (w * w + h * h) / 12;
      invInertia = 1 / Math.max(inertia, 1e-4);
    }
    return {
      uid: ++uidSeq,
      x: o.x, y: o.y,
      vx: o.vx || 0, vy: o.vy || 0, w: o.w || 0,
      angle: o.angle || 0,
      hw: o.hw, hh: o.hh,
      shape: o.shape || "rect",
      mass: o.static ? 0 : mass,
      invMass, invInertia,
      restitution: o.restitution ?? 0.12,
      friction: o.friction ?? 0.5,
      static: !!o.static,
      kind: o.kind || "prop",
      role: o.role || "",
      group: o.group !== undefined ? o.group : ++groupSeq,
      spawnId: o.spawnId !== undefined ? o.spawnId : ++spawnSeq,
      humanId: o.humanId || 0,
      hp: o.hp ?? 100,
      maxHp: o.hp ?? 100,
      stains: [],
      childParts: [],
      parentJoint: null,
      parentAnchor: null,
      severed: false,
      removed: false,
      debris: !!o.debris,
      ttl: o.ttl ?? null,
      fuse: o.fuse ?? null,
      cooldown: 0,
      cracked: false,
      boomed: false,
      color: o.color || null,
    };
  }

  function countHumans() {
    const ids = new Set();
    for (const b of bodies) {
      if (b.humanId && !b.removed && b.role === "torso") ids.add(b.humanId);
    }
    return ids.size;
  }
  function countProps() {
    let n = 0;
    for (const b of bodies) {
      if (!b.static && !b.removed && !b.humanId && !b.debris) n++;
    }
    return n;
  }
  function notify(msg) {
    toastMsg = msg;
    toastT = 1.8;
  }
  function removeBody(b) {
    if (!b || b.removed || b.static) return;
    b.removed = true;
    if (drag.body === b) drag.body = null;
    for (const j of joints) {
      if (j.a === b || j.b === b) j.broken = true;
    }
  }
  function removeSpawn(spawnId) {
    if (!spawnId) return;
    for (const b of bodies) if (b.spawnId === spawnId) removeBody(b);
  }
  function sweep() {
    bodies = bodies.filter((b) => !b.removed);
    joints = joints.filter((j) => !j.broken && !j.a.removed && !j.b.removed);
  }
  function clampSpeed(b) {
    if (b.static || b.removed) return;
    const s = Math.hypot(b.vx, b.vy);
    const max = 2400;
    if (s > max) {
      b.vx *= max / s;
      b.vy *= max / s;
    }
    b.w = clamp(b.w, -24, 24);
    if (!Number.isFinite(b.x) || !Number.isFinite(b.y)) removeBody(b);
  }

  function layoutHuman(x, y, ids) {
    const parts = [];
    const jointsLocal = [];
    function part(o) {
      const b = makeBody({
        x, y,
        restitution: 0.04,
        friction: 0.92,
        kind: "person",
        color: ids.color,
        spawnId: ids.spawnId,
        group: ids.group,
        humanId: ids.humanId,
        ...o,
      });
      parts.push(b);
      return b;
    }
    function link(parent, child, pa, ca, min, max) {
      const [wx, wy] = worldPoint(parent, pa[0], pa[1]);
      const c = Math.cos(child.angle);
      const s = Math.sin(child.angle);
      child.x = wx - (c * ca[0] - s * ca[1]);
      child.y = wy - (s * ca[0] + c * ca[1]);
      const j = {
        a: parent, b: child,
        lax: pa[0], lay: pa[1], lbx: ca[0], lby: ca[1],
        min, max, broken: false,
      };
      jointsLocal.push(j);
      child.parentJoint = j;
      child.parentAnchor = ca;
      parent.childParts.push(child);
    }

    const torso = part({ hw: 26, hh: 40, mass: 3.2, role: "torso", hp: 140, angle: 0 });
    const head = part({ hw: 21, hh: 21, shape: "circle", mass: 1.05, role: "head", hp: 48, angle: 0.04 });
    link(torso, head, [0, -40], [0, 21], -0.85, 0.85);

    const uaL = part({ hw: 8, hh: 26, mass: 0.58, role: "limb", hp: 30, angle: 0.35 });
    link(torso, uaL, [-24, -18], [0, -26], -2.7, 2.7);
    const laL = part({ hw: 7, hh: 23, mass: 0.44, role: "limb", hp: 22, angle: 0.7 });
    link(uaL, laL, [0, 26], [0, -23], -0.35, 2.3);

    const uaR = part({ hw: 8, hh: 26, mass: 0.58, role: "limb", hp: 30, angle: -0.32 });
    link(torso, uaR, [24, -18], [0, -26], -2.7, 2.7);
    const laR = part({ hw: 7, hh: 23, mass: 0.44, role: "limb", hp: 22, angle: -0.62 });
    link(uaR, laR, [0, 26], [0, -23], -2.3, 0.35);

    const ulL = part({ hw: 9, hh: 28, mass: 0.8, role: "limb", hp: 38, angle: 0.08 });
    link(torso, ulL, [-11, 40], [0, -28], -1.7, 1.7);
    const llL = part({ hw: 8, hh: 25, mass: 0.55, role: "limb", hp: 26, angle: 0.18 });
    link(ulL, llL, [0, 28], [0, -25], -0.25, 2.15);

    const ulR = part({ hw: 9, hh: 28, mass: 0.8, role: "limb", hp: 38, angle: -0.08 });
    link(torso, ulR, [11, 40], [0, -28], -1.7, 1.7);
    const llR = part({ hw: 8, hh: 25, mass: 0.55, role: "limb", hp: 26, angle: -0.16 });
    link(ulR, llR, [0, 28], [0, -25], -2.15, 0.25);

    const order = [ulL, llL, ulR, llR, torso, uaL, laL, uaR, laR, head];
    return { parts: order, joints: jointsLocal };
  }

  function aimAtNearestHuman(x, y) {
    let best = null;
    let bestD = 1e12;
    for (const b of bodies) {
      if (b.role !== "torso" || b.removed) continue;
      const d = (b.x - x) ** 2 + (b.y - y) ** 2;
      if (d < bestD && d > 50 * 50) {
        bestD = d;
        best = b;
      }
    }
    if (!best) return 0;
    return Math.atan2(best.y - y, best.x - x);
  }
  function aimFor(item, x, y) {
    if (item === "pistol" || item === "shotgun" || item === "blade") {
      if (state.aimOverride) return state.placeAngle;
      return aimAtNearestHuman(x, y);
    }
    return 0;
  }
  function clampSpawn(x, y, item) {
    const foot = item === "blox" ? 158 : 36;
    const head = item === "blox" ? 92 : 28;
    const side = item === "blox" ? 36 : 28;
    return {
      x: clamp(x, room.left + side, room.right - side),
      y: clamp(y, room.top + head, room.bottom - foot),
    };
  }

  function spawnHuman(x, y) {
    if (countHumans() >= 14) {
      notify(t("full"));
      return;
    }
    const colors = ["#f4f2ec", "#ece9e1", "#f7f6f2", "#e8e4db"];
    const spawnId = ++spawnSeq;
    const built = layoutHuman(x, y, {
      spawnId,
      group: ++groupSeq,
      humanId: spawnId,
      color: colors[spawnId % colors.length],
    });
    for (const p of built.parts) {
      p.vx = (Math.random() - 0.5) * 24;
      p.w = (Math.random() - 0.5) * 0.7;
      bodies.push(p);
    }
    for (const j of built.joints) joints.push(j);
    snd("ui");
  }

  function spawnProp(kind, x, y, angle) {
    if (countProps() >= 28) {
      notify(t("full"));
      return;
    }
    const specs = {
      crate: { hw: 34, hh: 34, mass: 1.45, hp: 40, restitution: 0.16, friction: 0.56 },
      metal: { hw: 30, hh: 30, mass: 6.4, hp: 9999, restitution: 0.1, friction: 0.4 },
      glass: { hw: 18, hh: 42, mass: 0.55, hp: 8, restitution: 0.06, friction: 0.22 },
      barrel: { hw: 28, hh: 38, mass: 2.8, hp: 30, restitution: 0.22, friction: 0.55 },
      pistol: { hw: 28, hh: 10, mass: 1.15, hp: 9999, restitution: 0.08, friction: 0.7 },
      shotgun: { hw: 46, hh: 9, mass: 1.5, hp: 9999, restitution: 0.08, friction: 0.72 },
      blade: { hw: 32, hh: 7, mass: 0.7, hp: 9999, restitution: 0.08, friction: 0.6 },
      grenade: {
        hw: 14, hh: 14, shape: "circle", mass: 0.55, hp: 40,
        restitution: 0.34, friction: 0.5, fuse: 1.45,
      },
    };
    const spec = specs[kind];
    bodies.push(makeBody({
      x, y, angle: angle || 0, kind, ...spec,
    }));
    snd("ui");
  }

  function spawnItem(item, x, y) {
    const p = clampSpawn(x, y, item);
    state.pristine = false;
    if (item === "blox") spawnHuman(p.x, p.y);
    else spawnProp(item, p.x, p.y, aimFor(item, p.x, p.y));
  }

  function addDecal(x, y, size, color) {
    decals.push({
      x: x + (Math.random() - 0.5) * size,
      y: y + (Math.random() - 0.5) * size * 0.6,
      rx: size * (0.85 + Math.random() * 1.05),
      ry: size * (0.45 + Math.random() * 0.7),
      rot: Math.random() * Math.PI,
      a: 0.38 + Math.random() * 0.4,
      color: color || (Math.random() < 0.35 ? "#7c1224" : "#c42136"),
    });
    if (decals.length > 280) decals.splice(0, decals.length - 280);
  }

  function splatter(x, y, nx, ny, amount) {
    const n = Math.max(3, Math.round(amount));
    for (let i = 0; i < n; i++) {
      addDecal(
        x + (Math.random() - 0.5) * 18 + nx * 6,
        y + (Math.random() - 0.5) * 12 + ny * 4,
        7 + Math.random() * 12,
      );
    }
    // A couple of drip marks down the wall.
    for (let i = 0; i < 2; i++) {
      addDecal(x + (Math.random() - 0.5) * 10, y + 8 + Math.random() * 16, 2.5 + Math.random() * 2, "#8e1830");
    }
    if (particles.length > 380) return;
    for (let i = 0; i < n * 2; i++) {
      const ang = Math.atan2(ny, nx) + (Math.random() - 0.5) * 1.5;
      const sp = 70 + Math.random() * 340;
      particles.push({
        x, y,
        vx: Math.cos(ang) * sp,
        vy: Math.sin(ang) * sp - 30,
        life: 0.35 + Math.random() * 0.45,
        r: 1.6 + Math.random() * 2.6,
        kind: "blood",
        grav: 1500,
        color: Math.random() < 0.3 ? "#ff5d6c" : "#d3182e",
      });
    }
  }

  function spark(x, y, color) {
    if (particles.length > 380) return;
    for (let i = 0; i < 5; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 40 + Math.random() * 180;
      particles.push({
        x, y,
        vx: Math.cos(a) * sp,
        vy: Math.sin(a) * sp,
        life: 0.15 + Math.random() * 0.2,
        r: 1.4,
        kind: "spark",
        grav: 400,
        color: color || "#ffd27a",
      });
    }
  }

  function hurt(b, dmg, x, y, nx, ny) {
    if (!b || !b.humanId || b.removed || dmg <= 0) return;
    b.hp -= dmg;
    if (b.stains.length < 10) {
      const [lx, ly] = localPoint(b, x, y);
      b.stains.push({
        x: clamp(lx, -b.hw, b.hw) * 0.65,
        y: clamp(ly, -b.hh, b.hh) * 0.65,
        rx: 3.5 + Math.random() * 5 + Math.min(dmg, 30) * 0.06,
        ry: 2.2 + Math.random() * 3.2,
        rot: Math.random() * 3,
        a: 0.6 + Math.random() * 0.35,
      });
    }
    splatter(x, y, nx || 0, ny || -1, Math.min(16, 4 + dmg * 0.16));
    if (b.hp <= 0 && !b.severed) sever(b);
  }

  function sever(b) {
    if (!b || b.severed || !b.humanId) return;
    b.severed = true;
    if (b.role === "torso") {
      splatter(b.x, b.y, 0, -1, 16);
      for (const c of b.childParts) {
        if (c.role === "head" && !c.severed) {
          c.hp = 0;
          sever(c);
        }
      }
      return;
    }
    const j = b.parentJoint;
    if (j && !j.broken) j.broken = true;
    const gid = ++groupSeq;
    const stack = [b];
    const seen = new Set();
    while (stack.length) {
      const p = stack.pop();
      if (!p || seen.has(p)) continue;
      seen.add(p);
      p.group = gid;
      for (const c of p.childParts) stack.push(c);
    }
    const anchor = b.parentAnchor || [0, -b.hh];
    const [jx, jy] = worldPoint(b, anchor[0], anchor[1]);
    splatter(jx, jy, (Math.random() - 0.5), -0.6, 12);
    b.vy -= 70;
    b.vx += (Math.random() - 0.5) * 120;
    const sp = Math.hypot(b.vx, b.vy);
    if (sp > 720) {
      b.vx *= 720 / sp;
      b.vy *= 720 / sp;
    }
    snd("sever");
  }

  function shatter(b, kind) {
    const n = kind === "shard" ? 6 : 4;
    for (let i = 0; i < n; i++) {
      if (bodies.length > 170) break;
      bodies.push(makeBody({
        x: b.x + (Math.random() - 0.5) * b.hw,
        y: b.y + (Math.random() - 0.5) * b.hh,
        hw: kind === "shard" ? 4 + Math.random() * 6 : 6 + Math.random() * 10,
        hh: kind === "shard" ? 3 + Math.random() * 5 : 4 + Math.random() * 7,
        angle: Math.random() * 6,
        mass: 0.16,
        kind,
        color: kind === "shard" ? "rgba(198,236,246,0.85)" : "#b5845a",
        restitution: 0.22,
        friction: 0.45,
        debris: true,
        ttl: 3.4 + Math.random() * 1.2,
        vx: (Math.random() - 0.5) * 320,
        vy: (Math.random() - 0.5) * 320 - 40,
        w: (Math.random() - 0.5) * 10,
      }));
    }
    removeBody(b);
  }

  function damageProp(b, dmg, x, y) {
    if (!b || b.removed || b.static || b.humanId || dmg <= 0) return;
    if (b.kind === "metal" || b.debris) {
      spark(x, y);
      return;
    }
    if (b.kind === "grenade") {
      if (b.fuse != null) b.fuse = Math.min(b.fuse, 0.1);
      spark(x, y, "#d0d4a8");
      return;
    }
    if (b.kind !== "glass" && b.kind !== "crate" && b.kind !== "barrel") return;
    b.hp -= dmg;
    b.cracked = b.hp < b.maxHp * 0.55;
    spark(x, y, b.kind === "glass" ? "#d7f6ff" : "#ffd27a");
    if (b.hp > 0 || b.boomed) return;
    b.boomed = true;
    if (b.kind === "barrel") fxQueue.push({ type: "barrel", x: b.x, y: b.y, b });
    else if (b.kind === "glass") fxQueue.push({ type: "glass", b });
    else if (b.kind === "crate") fxQueue.push({ type: "crate", b });
  }

  function explode(x, y, spec) {
    if (boomDepth > 8) return;
    boomDepth++;
    addShake(spec.shake);
    snd("boom");
    flashes.push({ x, y, life: 0.28, max: 0.28, radius: spec.radius, kind: "boom" });
    for (let i = 0; i < 16; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 40 + Math.random() * 180;
      particles.push({
        x, y,
        vx: Math.cos(a) * sp,
        vy: Math.sin(a) * sp - 20,
        life: 0.45 + Math.random() * 0.4,
        r: 6 + Math.random() * 10,
        kind: "smoke",
        grav: -30,
        color: Math.random() < 0.5 ? "rgba(80,80,84,0.5)" : "rgba(40,40,44,0.45)",
      });
    }
    for (let i = 0; i < 10; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 120 + Math.random() * 420;
      particles.push({
        x, y,
        vx: Math.cos(a) * sp,
        vy: Math.sin(a) * sp,
        life: 0.2 + Math.random() * 0.25,
        r: 2,
        kind: "spark",
        grav: 200,
        color: "#ffb15a",
      });
    }
    for (const b of bodies.slice()) {
      if (b.removed || b.static || b.boomed && b.kind === "barrel") continue;
      const dx = b.x - x;
      const dy = b.y - y;
      const d = Math.hypot(dx, dy) || 0.001;
      if (d > spec.radius) continue;
      const fall = 1 - d / spec.radius;
      const nx = dx / d;
      const ny = dy / d;
      const massScale = Math.min(1.2, 0.42 + b.invMass);
      b.vx += nx * spec.power * fall * massScale;
      b.vy += ny * spec.power * fall * massScale;
      b.w += (Math.random() - 0.5) * 10 * fall;
      if (b.humanId) hurt(b, spec.damage * fall, b.x, b.y, nx, ny);
      else damageProp(b, spec.structure * fall, b.x, b.y);
    }
    flushFx();
    boomDepth--;
  }

  function flushFx() {
    const batch = fxQueue.splice(0, fxQueue.length);
    for (const fx of batch) {
      if (!fx.b || fx.b.removed && fx.type !== "barrel") continue;
      if (fx.type === "barrel") {
        const x = fx.x;
        const y = fx.y;
        removeBody(fx.b);
        explode(x, y, BOOMS.barrel);
      } else if (fx.type === "glass") {
        snd("glass");
        shatter(fx.b, "shard");
      } else if (fx.type === "crate") {
        snd("wood");
        shatter(fx.b, "plank");
      }
    }
  }

  function fire(b, pellets) {
    if (b.cooldown > 0 || b.removed) return;
    const c = Math.cos(b.angle);
    const s = Math.sin(b.angle);
    const mx = b.x + c * (b.hw + 8);
    const my = b.y + s * (b.hw + 8);
    for (let i = 0; i < pellets; i++) {
      const spread = pellets === 1 ? (Math.random() - 0.5) * 0.04 : (Math.random() - 0.5) * 0.46;
      const a = b.angle + spread;
      const speed = pellets === 1 ? 1320 : 960 + Math.random() * 240;
      bullets.push({
        x: mx, y: my,
        vx: Math.cos(a) * speed,
        vy: Math.sin(a) * speed,
        damage: pellets === 1 ? 36 : 14,
        structure: pellets === 1 ? 20 : 10,
        knock: pellets === 1 ? 210 : 78,
        range: pellets === 1 ? 1100 : 560,
        traveled: 0,
        ignore: b.spawnId,
        dead: false,
      });
    }
    b.vx -= c * (pellets === 1 ? 110 : 260);
    b.vy -= s * (pellets === 1 ? 110 : 260);
    b.cooldown = pellets === 1 ? 0.2 : 0.5;
    flashes.push({
      x: mx, y: my, life: 0.07, max: 0.07,
      radius: pellets === 1 ? 18 : 30, kind: "muzzle", angle: b.angle,
    });
    addShake(pellets === 1 ? 1.6 : 3.6);
    snd(pellets === 1 ? "pistol" : "shotgun");
  }

  function slash(b) {
    if (b.cooldown > 0 || b.removed) return;
    const c = Math.cos(b.angle);
    const s = Math.sin(b.angle);
    for (const o of bodies) {
      if (o.removed || o.static || o.spawnId === b.spawnId) continue;
      const dx = o.x - b.x;
      const dy = o.y - b.y;
      const along = dx * c + dy * s;
      const side = -dx * s + dy * c;
      if (along > -8 && along < b.hw + 64 && Math.abs(side) < 22 + o.hw * 0.8) {
        o.vx += c * 420;
        o.vy += s * 380;
        o.w += (Math.random() - 0.5) * 7;
        if (o.humanId) hurt(o, 44, o.x, o.y, c, s);
        else damageProp(o, 26, o.x, o.y);
      }
    }
    arcs.push({ x: b.x + c * 10, y: b.y + s * 10, angle: b.angle, life: 0.12, max: 0.12 });
    b.cooldown = 0.32;
    snd("slash");
    addShake(1.4);
    flushFx();
  }

  function activate(b) {
    if (b.kind === "pistol") fire(b, 1);
    else if (b.kind === "shotgun") fire(b, 6);
    else if (b.kind === "blade") slash(b);
  }

  function contains(b, x, y, pad) {
    const [lx, ly] = localPoint(b, x, y);
    const p = pad || 0;
    if (b.shape === "circle") return lx * lx + ly * ly <= (b.hw + p) * (b.hw + p);
    return Math.abs(lx) <= b.hw + p && Math.abs(ly) <= b.hh + p;
  }
  function hitPad(b) {
    if (b.kind === "person") return 10;
    if (b.kind === "pistol" || b.kind === "blade" || b.kind === "grenade") return 14;
    if (b.kind === "shotgun") return 12;
    return 4;
  }
  function pick(x, y) {
    for (let i = bodies.length - 1; i >= 0; i--) {
      const b = bodies[i];
      if (b.static || b.removed) continue;
      if (contains(b, x, y, hitPad(b))) return b;
    }
    return null;
  }

  function solveRevolute(j, dt) {
    if (j.broken || j.a.removed || j.b.removed) return;
    const A = j.a;
    const B = j.b;
    const [ax, ay] = worldPoint(A, j.lax, j.lay);
    const [bx, by] = worldPoint(B, j.lbx, j.lby);
    const rax = ax - A.x;
    const ray = ay - A.y;
    const rbx = bx - B.x;
    const rby = by - B.y;
    const vax = A.vx - A.w * ray;
    const vay = A.vy + A.w * rax;
    const vbx = B.vx - B.w * rby;
    const vby = B.vy + B.w * rbx;
    let errX = bx - ax;
    let errY = by - ay;
    const elen = Math.hypot(errX, errY);
    if (elen > 24) {
      errX = (errX / elen) * 24;
      errY = (errY / elen) * 24;
    }
    const beta = 0.22;
    const CdotX = vbx - vax + (errX * beta) / dt;
    const CdotY = vby - vay + (errY * beta) / dt;
    const k00 = A.invMass + B.invMass + A.invInertia * ray * ray + B.invInertia * rby * rby;
    const k01 = -A.invInertia * rax * ray - B.invInertia * rbx * rby;
    const k11 = A.invMass + B.invMass + A.invInertia * rax * rax + B.invInertia * rbx * rbx;
    const det = k00 * k11 - k01 * k01;
    if (Math.abs(det) < 1e-8) return;
    const ix = (k11 * CdotX - k01 * CdotY) / det;
    const iy = (-k01 * CdotX + k00 * CdotY) / det;
    let Px = -ix;
    let Py = -iy;
    const pm = Math.hypot(Px, Py);
    const maxP = 1400;
    if (pm > maxP) {
      Px *= maxP / pm;
      Py *= maxP / pm;
    }
    A.vx -= Px * A.invMass;
    A.vy -= Py * A.invMass;
    A.w -= (rax * Py - ray * Px) * A.invInertia;
    B.vx += Px * B.invMass;
    B.vy += Py * B.invMass;
    B.w += (rbx * Py - rby * Px) * B.invInertia;
  }

  function solveLimit(j) {
    if (j.broken || j.min == null || j.a.removed || j.b.removed) return;
    const rel = normAngle(j.b.angle - j.a.angle);
    if (rel >= j.min && rel <= j.max) return;
    const err = rel < j.min ? rel - j.min : rel - j.max;
    const wRel = j.b.w - j.a.w;
    const targetW = -Math.sign(err) * Math.min(Math.abs(err) * 8, 5);
    const dw = (targetW - wRel) * 0.16;
    const inv = j.a.invInertia + j.b.invInertia;
    if (inv === 0) return;
    const impulse = dw / inv;
    j.a.w -= impulse * j.a.invInertia;
    j.b.w += impulse * j.b.invInertia;
  }

  function projectJoint(j) {
    if (j.broken || j.a.removed || j.b.removed) return;
    const [ax, ay] = worldPoint(j.a, j.lax, j.lay);
    const [bx, by] = worldPoint(j.b, j.lbx, j.lby);
    let dx = bx - ax;
    let dy = by - ay;
    const dist = Math.hypot(dx, dy);
    if (dist < 0.9) return;
    const maxC = 3.5;
    if (dist > maxC) {
      dx *= maxC / dist;
      dy *= maxC / dist;
    }
    const inv = j.a.invMass + j.b.invMass;
    if (inv === 0) return;
    const k = 0.4;
    j.a.x += dx * (j.a.invMass / inv) * k;
    j.a.y += dy * (j.a.invMass / inv) * k;
    j.b.x -= dx * (j.b.invMass / inv) * k;
    j.b.y -= dy * (j.b.invMass / inv) * k;
  }

  function solveContact(a, b, c, dt, gameplay) {
    const { nx, ny, pen, px, py } = c;
    const rax = px - a.x;
    const ray = py - a.y;
    const rbx = px - b.x;
    const rby = py - b.y;
    const vax = a.vx - a.w * ray;
    const vay = a.vy + a.w * rax;
    const vbx = b.vx - b.w * rby;
    const vby = b.vy + b.w * rbx;
    const rvx = vbx - vax;
    const rvy = vby - vay;
    const velN = rvx * nx + rvy * ny;
    const raN = rax * ny - ray * nx;
    const rbN = rbx * ny - rby * nx;
    const inv = a.invMass + b.invMass + raN * raN * a.invInertia + rbN * rbN * b.invInertia;
    if (inv <= 1e-8) return;
    if (gameplay && velN < -740) {
      const key = a.uid < b.uid ? a.uid + ":" + b.uid : b.uid + ":" + a.uid;
      if (!hitPairs.has(key)) {
        hitPairs.add(key);
        pendingHits.push({ a, b, nx, ny, velN, px, py });
      }
    }
    let e = 0;
    if (velN < -90) {
      e = (a.kind === "grenade" || b.kind === "grenade")
        ? Math.max(a.restitution, b.restitution)
        : Math.min(a.restitution, b.restitution);
    }
    if (pen > SLOP) {
      const corr = (pen - SLOP) * 0.55;
      const im = a.invMass + b.invMass;
      if (im > 0) {
        a.x -= nx * corr * (a.invMass / im);
        a.y -= ny * corr * (a.invMass / im);
        b.x += nx * corr * (b.invMass / im);
        b.y += ny * corr * (b.invMass / im);
      }
    }
    const bias = (0.12 / dt) * Math.max(pen - SLOP, 0);
    const target = -e * Math.min(velN, 0) + bias;
    let jn = (target - velN) / inv;
    if (jn < 0) jn = 0;
    a.vx -= nx * jn * a.invMass;
    a.vy -= ny * jn * a.invMass;
    a.w -= raN * jn * a.invInertia;
    b.vx += nx * jn * b.invMass;
    b.vy += ny * jn * b.invMass;
    b.w += rbN * jn * b.invInertia;

    const vax2 = a.vx - a.w * ray;
    const vay2 = a.vy + a.w * rax;
    const vbx2 = b.vx - b.w * rby;
    const vby2 = b.vy + b.w * rbx;
    const tx = -ny;
    const ty = nx;
    const velT = (vbx2 - vax2) * tx + (vby2 - vay2) * ty;
    const raT = rax * ty - ray * tx;
    const rbT = rbx * ty - rby * tx;
    const invT = a.invMass + b.invMass + raT * raT * a.invInertia + rbT * rbT * b.invInertia;
    if (invT <= 1e-8) return;
    const mu = Math.sqrt(Math.max(0, a.friction * b.friction));
    let jt = -velT / invT;
    const maxF = mu * jn;
    jt = clamp(jt, -maxF, maxF);
    a.vx -= tx * jt * a.invMass;
    a.vy -= ty * jt * a.invMass;
    a.w -= raT * jt * a.invInertia;
    b.vx += tx * jt * b.invMass;
    b.vy += ty * jt * b.invMass;
    b.w += rbT * jt * b.invInertia;
  }

  function corners(b) {
    const c = Math.cos(b.angle);
    const s = Math.sin(b.angle);
    const hw = b.hw;
    const hh = b.hh;
    return [
      [b.x + c * hw - s * hh, b.y + s * hw + c * hh],
      [b.x - c * hw - s * hh, b.y - s * hw + c * hh],
      [b.x - c * hw + s * hh, b.y - s * hw - c * hh],
      [b.x + c * hw + s * hh, b.y + s * hw - c * hh],
    ];
  }

  function circleCircle(a, b) {
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    const d = Math.hypot(dx, dy) || 0.0001;
    const pen = a.hw + b.hw - d;
    if (pen <= 0) return null;
    return {
      nx: dx / d, ny: dy / d, pen,
      px: a.x + (dx / d) * a.hw, py: a.y + (dy / d) * a.hw,
    };
  }
  function circleOBB(circ, box) {
    const dx = circ.x - box.x;
    const dy = circ.y - box.y;
    const c = Math.cos(box.angle);
    const s = Math.sin(box.angle);
    const lx = dx * c + dy * s;
    const ly = -dx * s + dy * c;
    const hx = box.hw;
    const hy = box.hh;
    const clx = clamp(lx, -hx, hx);
    const cly = clamp(ly, -hy, hy);
    const ddx = lx - clx;
    const ddy = ly - cly;
    const d2 = ddx * ddx + ddy * ddy;
    let lnx;
    let lny;
    let pen;
    if (d2 > 1e-8) {
      if (d2 > circ.hw * circ.hw) return null;
      const d = Math.sqrt(d2);
      pen = circ.hw - d;
      lnx = ddx / d;
      lny = ddy / d;
    } else {
      const px = hx - Math.abs(lx);
      const py = hy - Math.abs(ly);
      if (px < py) {
        pen = circ.hw + px;
        const sign = lx < 0 ? -1 : 1;
        lnx = sign;
        lny = 0;
      } else {
        pen = circ.hw + py;
        const sign = ly < 0 ? -1 : 1;
        lnx = 0;
        lny = sign;
      }
    }
    const nx = c * lnx - s * lny;
    const ny = s * lnx + c * lny;
    return { nx, ny, pen, px: circ.x - nx * circ.hw, py: circ.y - ny * circ.hw };
  }
  function obbOBB(a, b) {
    const axes = [
      [Math.cos(a.angle), Math.sin(a.angle)],
      [-Math.sin(a.angle), Math.cos(a.angle)],
      [Math.cos(b.angle), Math.sin(b.angle)],
      [-Math.sin(b.angle), Math.cos(b.angle)],
    ];
    const ca = corners(a);
    const cb = corners(b);
    let minPen = Infinity;
    let nx = 0;
    let ny = 0;
    for (const axis of axes) {
      let amin = Infinity;
      let amax = -Infinity;
      let bmin = Infinity;
      let bmax = -Infinity;
      for (const p of ca) {
        const pr = p[0] * axis[0] + p[1] * axis[1];
        amin = Math.min(amin, pr);
        amax = Math.max(amax, pr);
      }
      for (const p of cb) {
        const pr = p[0] * axis[0] + p[1] * axis[1];
        bmin = Math.min(bmin, pr);
        bmax = Math.max(bmax, pr);
      }
      const overlap = Math.min(amax, bmax) - Math.max(amin, bmin);
      if (overlap <= 0) return null;
      if (overlap < minPen) {
        minPen = overlap;
        nx = axis[0];
        ny = axis[1];
      }
    }
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    if (dx * nx + dy * ny < 0) {
      nx = -nx;
      ny = -ny;
    }
    return { nx, ny, pen: minPen, px: (a.x + b.x) / 2, py: (a.y + b.y) / 2 };
  }
  function contactOf(a, b) {
    if (a.shape === "circle" && b.shape === "circle") return circleCircle(a, b);
    // circleOBB returns a normal that points from the box toward the circle.
    // Contacts in the solver point from A toward B.
    if (a.shape === "circle" && b.shape !== "circle") {
      const c = circleOBB(a, b);
      if (!c) return null;
      return { nx: -c.nx, ny: -c.ny, pen: c.pen, px: c.px, py: c.py };
    }
    if (b.shape === "circle" && a.shape !== "circle") return circleOBB(b, a);
    return obbOBB(a, b);
  }

  function collideAll(dt, gameplay) {
    const list = bodies;
    for (let i = 0; i < list.length; i++) {
      const a = list[i];
      if (a.removed) continue;
      for (let j = i + 1; j < list.length; j++) {
        const b = list[j];
        if (b.removed) continue;
        if (a.static && b.static) continue;
        if (a.group && a.group === b.group) continue;
        const dx = a.x - b.x;
        const dy = a.y - b.y;
        const reach = a.hw + a.hh + b.hw + b.hh;
        if (dx * dx + dy * dy > reach * reach) continue;
        const c = contactOf(a, b);
        if (!c) continue;
        solveContact(a, b, c, dt, gameplay);
      }
    }
  }

  function solveDrag(dt) {
    const b = drag.body;
    if (!b || b.removed) return;
    if (state.paused) {
      const dx = mouse.x - drag.px;
      const dy = mouse.y - drag.py;
      drag.px = mouse.x;
      drag.py = mouse.y;
      for (const o of bodies) {
        if (o.spawnId === b.spawnId && !o.static && !o.removed) {
          o.x += dx;
          o.y += dy;
          o.vx = 0;
          o.vy = 0;
          o.w = 0;
        }
      }
      return;
    }
    const c = Math.cos(b.angle);
    const s = Math.sin(b.angle);
    const ax = b.x + c * drag.lx - s * drag.ly;
    const ay = b.y + s * drag.lx + c * drag.ly;
    const rax = ax - b.x;
    const ray = ay - b.y;
    const vax = b.vx - b.w * ray;
    const vay = b.vy + b.w * rax;
    const targetVx = (mouse.x - ax) * 22;
    const targetVy = (mouse.y - ay) * 22;
    const CdotX = vax - targetVx;
    const CdotY = vay - targetVy;
    const k00 = b.invMass + b.invInertia * ray * ray;
    const k01 = -b.invInertia * rax * ray;
    const k11 = b.invMass + b.invInertia * rax * rax;
    const det = k00 * k11 - k01 * k01 || 1e-6;
    let Px = -(k11 * CdotX - k01 * CdotY) / det;
    let Py = -(-k01 * CdotX + k00 * CdotY) / det;
    const pm = Math.hypot(Px, Py);
    if (pm > 900) {
      Px *= 900 / pm;
      Py *= 900 / pm;
    }
    b.vx += Px * b.invMass;
    b.vy += Py * b.invMass;
    b.w += (rax * Py - ray * Px) * b.invInertia;
  }

  function applyImpacts() {
    for (const h of pendingHits) {
      if (h.a.removed && h.b.removed) continue;
      const speed = -h.velN;
      const dmg = (speed - 740) * 0.035;
      const flesh = (body, other, nx, ny) => {
        if (!body.humanId) return;
        if (other.static && speed < 1750) return;
        hurt(body, other.static ? dmg * 0.45 : dmg, h.px, h.py, nx, ny);
      };
      flesh(h.a, h.b, -h.nx, -h.ny);
      flesh(h.b, h.a, h.nx, h.ny);
      const sharp = (body, other, nx, ny) => {
        if (body.kind === "blade" && other.humanId && speed > 240) {
          hurt(other, 16, h.px, h.py, nx, ny);
        }
      };
      sharp(h.a, h.b, h.nx, h.ny);
      sharp(h.b, h.a, -h.nx, -h.ny);
      if (h.a.kind === "glass") damageProp(h.a, dmg + 6, h.px, h.py);
      if (h.b.kind === "glass") damageProp(h.b, dmg + 6, h.px, h.py);
      if (speed > 900 && h.a.kind === "crate") damageProp(h.a, dmg * 0.45, h.px, h.py);
      if (speed > 900 && h.b.kind === "crate") damageProp(h.b, dmg * 0.45, h.px, h.py);
      if (speed > 680 && h.a.kind === "barrel") damageProp(h.a, dmg * 0.3, h.px, h.py);
      if (speed > 680 && h.b.kind === "barrel") damageProp(h.b, dmg * 0.3, h.px, h.py);
    }
    pendingHits.length = 0;
    flushFx();
  }

  function substep(dt) {
    const lin = Math.exp(-0.65 * dt);
    const ang = Math.exp(-2.1 * dt);
    for (const b of bodies) {
      if (b.static || b.removed) continue;
      b.vy += GRAVITY * dt;
      b.vx *= lin;
      b.vy *= lin;
      b.w *= ang;
      if (b.kind === "pistol" || b.kind === "shotgun" || b.kind === "blade") b.w *= Math.exp(-6 * dt);
    }
    for (const b of bodies) {
      if (b.static || b.removed) continue;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.angle = normAngle(b.angle + b.w * dt);
    }
    for (let iter = 0; iter < 10; iter++) {
      if (drag.body) solveDrag(dt);
      for (const j of joints) solveRevolute(j, dt);
      for (const j of joints) solveLimit(j);
      if ((iter & 1) === 0) {
        for (const j of joints) projectJoint(j);
      }
      collideAll(dt, iter === 0);
    }
    for (const b of bodies) {
      clampSpeed(b);
      if (b.static || b.removed) continue;
      if (b.y > room.bottom + b.hh + 24) {
        if (b.debris) removeBody(b);
        else {
          b.y = room.bottom - b.hh - 2;
          b.vy = Math.min(b.vy, 0) * 0.2;
        }
      }
      if (!b.removed && b.y + Math.max(b.hh, 8) > room.bottom - 10 && Math.abs(b.vy) < 140) {
        b.vx *= Math.exp(-12 * dt);
        b.w *= Math.exp(-8 * dt);
      }
      if (b.x < room.left - 20) {
        b.x = room.left + b.hw;
        b.vx = Math.abs(b.vx) * 0.25;
      } else if (b.x > room.right + 20) {
        b.x = room.right - b.hw;
        b.vx = -Math.abs(b.vx) * 0.25;
      }
    }
  }

  function stepBullets(dt) {
    const steps = 4;
    const sdt = dt / steps;
    for (const p of bullets) {
      for (let s = 0; s < steps && !p.dead; s++) {
        p.x += p.vx * sdt;
        p.y += p.vy * sdt;
        p.traveled += Math.hypot(p.vx, p.vy) * sdt;
        if (p.x < room.left || p.x > room.right || p.y < room.top || p.y > room.bottom) {
          spark(clamp(p.x, room.left, room.right), clamp(p.y, room.top, room.bottom), "#d5dde6");
          p.dead = true;
          break;
        }
        for (const b of bodies) {
          if (b.static || b.removed || b.spawnId === p.ignore) continue;
          if (!contains(b, p.x, p.y, 6)) continue;
          const mag = Math.hypot(p.vx, p.vy) || 1;
          const nx = p.vx / mag;
          const ny = p.vy / mag;
          b.vx += nx * p.knock * b.invMass;
          b.vy += ny * p.knock * b.invMass;
          b.w += (Math.random() - 0.5) * 3;
          if (b.humanId) hurt(b, p.damage, p.x, p.y, nx, ny);
          else damageProp(b, p.structure, p.x, p.y);
          p.dead = true;
          break;
        }
      }
      if (p.traveled > p.range) p.dead = true;
    }
    bullets = bullets.filter((p) => !p.dead);
    flushFx();
  }

  function stepFuses(dt) {
    const ready = [];
    for (const b of bodies) {
      if (b.removed) continue;
      if (b.cooldown > 0) b.cooldown -= dt;
      if (b.ttl != null) {
        b.ttl -= dt;
        if (b.ttl <= 0) removeBody(b);
      }
      if (b.kind === "grenade" && b.fuse != null) {
        b.fuse -= dt;
        if (b.fuse <= 0) ready.push(b);
      }
    }
    for (const b of ready) {
      if (b.boomed || b.removed) continue;
      b.boomed = true;
      const x = b.x;
      const y = b.y;
      removeBody(b);
      explode(x, y, BOOMS.grenade);
    }
  }

  function stepParticles(dt) {
    for (const p of particles) {
      p.vy += (p.grav ?? 0) * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      if (p.kind === "blood") {
        if (p.y >= room.bottom - 1) {
          addDecal(p.x, room.bottom - 2, p.r + 1);
          p.life = 0;
        } else if (p.x <= room.left + 1 || p.x >= room.right - 1) {
          addDecal(clamp(p.x, room.left + 2, room.right - 2), p.y, p.r);
          p.life = 0;
        }
      }
    }
    particles = particles.filter((p) => p.life > 0);
  }

  function stepDrips(dt) {
    if (particles.length > 320) return;
    for (const b of bodies) {
      if (!b.humanId || b.removed || b.hp >= b.maxHp - 0.5) continue;
      if (Math.random() > dt * 0.7) continue;
      const [x, y] = worldPoint(b, (Math.random() - 0.5) * b.hw, b.hh * 0.8);
      particles.push({
        x, y,
        vx: (Math.random() - 0.5) * 16,
        vy: 20 + Math.random() * 30,
        life: 0.7,
        r: 2,
        kind: "blood",
        grav: 1700,
        color: "#b11d32",
      });
    }
  }

  function addShake(n) {
    if (reduceMotion) return;
    shake = Math.min(16, shake + n);
  }

  function buildWalls() {
    bodies = bodies.filter((b) => !b.static);
    const t = 40;
    const cx = (room.left + room.right) / 2;
    const cy = (room.top + room.bottom) / 2;
    const rw = (room.right - room.left) / 2 + t;
    const rh = (room.bottom - room.top) / 2 + t * 2;
    const wall = (x, y, hw, hh) => makeBody({
      x, y, hw, hh, static: true, group: 0, spawnId: 0, kind: "wall",
      friction: 0.82, restitution: 0.16,
    });
    bodies.push(
      wall(cx, room.bottom + t, rw, t),
      wall(cx, room.top - t, rw, t),
      wall(room.left - t, cy, t, rh),
      wall(room.right + t, cy, t, rh),
    );
  }

  function layout() {
    dpr = Math.min(2, window.devicePixelRatio || 1);
    viewW = window.innerWidth;
    viewH = window.innerHeight;
    canvas.width = Math.floor(viewW * dpr);
    canvas.height = Math.floor(viewH * dpr);
    canvas.style.width = viewW + "px";
    canvas.style.height = viewH + "px";
    const cat = document.getElementById("catalog").getBoundingClientRect();
    const tools = document.getElementById("tools").getBoundingClientRect();
    const bar = document.getElementById("bar").getBoundingClientRect();
    const narrow = viewW <= 820;
    if (!narrow) {
      room.left = Math.round(cat.right);
      room.right = Math.round(tools.left);
      room.top = 10;
      room.bottom = Math.round(bar.top) - 6;
    } else {
      room.left = 10;
      room.right = viewW - 10;
      room.top = Math.round(tools.bottom) + 10;
      room.bottom = Math.round(cat.top) - 6;
    }
    if (room.right - room.left < 220) {
      room.left = 12;
      room.right = viewW - 12;
    }
    if (room.bottom - room.top < 180) {
      room.top = 12;
      room.bottom = viewH - 64;
    }
    buildWalls();
    const key = viewW + "x" + viewH + "@" + dpr;
    if (key !== bgKey) {
      bgKey = key;
      bg = buildBackground(viewW, viewH, dpr);
    }
  }

  function buildBackground(w, h, ratio) {
    const c = document.createElement("canvas");
    c.width = Math.floor(w * ratio);
    c.height = Math.floor(h * ratio);
    const g = c.getContext("2d");
    g.setTransform(ratio, 0, 0, ratio, 0, 0);
    g.fillStyle = "#3a3e44";
    g.fillRect(0, 0, w, h);
    const tile = 148;
    for (let y = 0; y < h + tile; y += tile) {
      for (let x = 0; x < w + tile; x += tile) {
        const alt = ((x / tile) + (y / tile)) % 2;
        g.fillStyle = alt ? "#41464d" : "#383c42";
        g.fillRect(x + 2, y + 2, tile - 4, tile - 4);
        g.strokeStyle = "#2e3238";
        g.strokeRect(x + 0.5, y + 0.5, tile - 1, tile - 1);
        g.strokeStyle = "rgba(255,255,255,0.035)";
        g.strokeRect(x + 5, y + 5, tile - 10, tile - 10);
      }
    }
    let seed = 17;
    const rnd = () => {
      seed = (seed * 16807) % 2147483647;
      return (seed - 1) / 2147483646;
    };
    for (let i = 0; i < 18; i++) {
      g.fillStyle = `rgba(0,0,0,${0.04 + rnd() * 0.05})`;
      g.fillRect(rnd() * w, rnd() * h, 30 + rnd() * 80, 8 + rnd() * 16);
    }
    const vg = g.createRadialGradient(w * 0.5, h * 0.45, w * 0.15, w * 0.5, h * 0.5, w * 0.72);
    vg.addColorStop(0, "rgba(0,0,0,0)");
    vg.addColorStop(1, "rgba(0,0,0,0.38)");
    g.fillStyle = vg;
    g.fillRect(0, 0, w, h);
    return c;
  }

  function drawRoomFrame() {
    const x0 = room.left;
    const x1 = room.right;
    const y = room.bottom;
    ctx.fillStyle = "#2b2f34";
    ctx.fillRect(x0, y, x1 - x0, 22);
    ctx.fillStyle = "#8b939e";
    ctx.fillRect(x0, y, x1 - x0, 2);
    const stripe = 16;
    for (let x = x0; x < x1; x += stripe) {
      ctx.fillStyle = (Math.floor((x - x0) / stripe) % 2 === 0) ? "#e0be45" : "#17191c";
      ctx.fillRect(x, y + 2, Math.min(stripe, x1 - x), 9);
    }
    ctx.fillStyle = "rgba(0,0,0,0.28)";
    ctx.fillRect(x0, room.top, 18, y - room.top);
    ctx.fillRect(x1 - 18, room.top, 18, y - room.top);
    ctx.fillStyle = "rgba(255,255,255,0.05)";
    ctx.fillRect(x0, room.top, x1 - x0, 2);
  }

  function drawShadow(b) {
    ctx.save();
    ctx.translate(b.x + 4, b.y + 6);
    ctx.rotate(b.angle);
    ctx.fillStyle = "rgba(0,0,0,0.22)";
    ctx.beginPath();
    ctx.ellipse(0, 0, Math.max(5, b.hw * 0.9), Math.max(3.5, Math.min(b.hh, b.hw) * 0.55), 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  function drawStains(b) {
    for (const s of b.stains) {
      ctx.fillStyle = `rgba(164, 22, 42, ${s.a})`;
      ctx.beginPath();
      ctx.ellipse(s.x, s.y, s.rx, s.ry, s.rot, 0, Math.PI * 2);
      ctx.fill();
    }
  }
  function drawCap(b) {
    if (!b.severed || b.role === "torso" || !b.parentAnchor) return;
    ctx.fillStyle = "#d0122c";
    ctx.beginPath();
    ctx.arc(b.parentAnchor[0], b.parentAnchor[1], Math.min(b.hw, 7) * 0.95, 0, Math.PI * 2);
    ctx.fill();
  }
  function shade(b) {
    ctx.save();
    if (b.shape === "circle") {
      ctx.beginPath();
      ctx.arc(0, 0, b.hw, 0, Math.PI * 2);
      ctx.clip();
    } else {
      const r = Math.min(b.hw, b.hh);
      roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, r);
      ctx.clip();
    }
    const g = ctx.createLinearGradient(-b.hw, -b.hh, b.hw, b.hh);
    g.addColorStop(0, "rgba(255,255,255,0.4)");
    g.addColorStop(0.45, "rgba(255,255,255,0)");
    g.addColorStop(1, "rgba(30,24,18,0.2)");
    ctx.fillStyle = g;
    ctx.fillRect(-b.hw - 4, -b.hh - 4, b.hw * 2 + 8, b.hh * 2 + 8);
    ctx.restore();
  }

  function drawPerson(b) {
    ctx.fillStyle = b.color || "#f3f1ea";
    ctx.strokeStyle = "rgba(48, 44, 40, 0.72)";
    ctx.lineWidth = 2;
    if (b.shape === "circle") {
      ctx.beginPath();
      ctx.arc(0, 0, b.hw, 0, Math.PI * 2);
      ctx.fill();
      shade(b);
      drawStains(b);
      drawCap(b);
      ctx.beginPath();
      ctx.arc(0, 0, b.hw, 0, Math.PI * 2);
      ctx.stroke();
      return;
    }
    const r = Math.min(b.hw, b.hh);
    roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, r);
    ctx.fill();
    shade(b);
    drawStains(b);
    drawCap(b);
    roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, r);
    ctx.stroke();
  }

  function drawCrate(b) {
    ctx.fillStyle = b.cracked ? "#a87448" : "#c48a55";
    ctx.strokeStyle = "#5c3b22";
    ctx.lineWidth = 2;
    roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, 3);
    ctx.fill();
    ctx.stroke();
    ctx.beginPath();
    ctx.moveTo(-b.hw + 4, -b.hh + 4);
    ctx.lineTo(b.hw - 4, b.hh - 4);
    ctx.moveTo(b.hw - 4, -b.hh + 4);
    ctx.lineTo(-b.hw + 4, b.hh - 4);
    ctx.stroke();
  }
  function drawMetal(b) {
    ctx.fillStyle = "#c5ccd3";
    ctx.strokeStyle = "#5a636c";
    ctx.lineWidth = 2;
    roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, 3);
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = "rgba(255,255,255,0.55)";
    ctx.fillRect(-b.hw * 0.62, -b.hh * 0.72, b.hw * 0.28, b.hh * 1.4);
  }
  function drawGlass(b) {
    ctx.fillStyle = "rgba(188, 230, 242, 0.38)";
    ctx.strokeStyle = "rgba(236, 250, 255, 0.9)";
    ctx.lineWidth = 2;
    roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, 2);
    ctx.fill();
    ctx.stroke();
    ctx.strokeStyle = "rgba(255,255,255,0.75)";
    ctx.beginPath();
    ctx.moveTo(-b.hw * 0.4, -b.hh + 6);
    ctx.lineTo(-b.hw * 0.15, b.hh - 6);
    ctx.stroke();
    if (b.cracked) {
      ctx.strokeStyle = "rgba(255,255,255,0.8)";
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.lineTo(b.hw * 0.6, -b.hh * 0.4);
      ctx.moveTo(0, 0);
      ctx.lineTo(-b.hw * 0.3, b.hh * 0.5);
      ctx.stroke();
    }
  }
  function drawBarrel(b) {
    ctx.fillStyle = b.cracked ? "#c45428" : "#e06a32";
    ctx.strokeStyle = "#6a2a12";
    ctx.lineWidth = 2;
    roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, b.hw * 0.7);
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = "#6e2c14";
    ctx.fillRect(-b.hw + 2, -b.hh * 0.55, b.hw * 2 - 4, 5);
    ctx.fillRect(-b.hw + 2, b.hh * 0.28, b.hw * 2 - 4, 5);
    ctx.fillStyle = "#1a1a1a";
    ctx.beginPath();
    ctx.arc(0, 2, 8, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#fff";
    ctx.fillRect(-1.3, -3, 2.6, 6);
    ctx.fillRect(-1.3, 5, 2.6, 2.3);
  }
  function drawPistol(b) {
    ctx.fillStyle = "#2c3138";
    ctx.strokeStyle = "#111";
    ctx.lineWidth = 1.5;
    roundPath(ctx, -b.hw, -4, b.hw * 2, 8, 2);
    ctx.fill();
    ctx.stroke();
    ctx.save();
    ctx.translate(-6, 3);
    ctx.rotate(0.55);
    roundPath(ctx, -4, 0, 9, 14, 2);
    ctx.fillStyle = "#3d2c24";
    ctx.fill();
    ctx.stroke();
    ctx.restore();
    ctx.fillStyle = "#15181c";
    ctx.fillRect(b.hw - 8, -3, 10, 6);
  }
  function drawShotgun(b) {
    ctx.fillStyle = "#8d9096";
    roundPath(ctx, -b.hw * 0.2, -3.2, b.hw * 1.25, 6.4, 2);
    ctx.fill();
    ctx.strokeStyle = "#222";
    ctx.stroke();
    ctx.fillStyle = "#6b5344";
    roundPath(ctx, -b.hw, -4.5, b.hw * 0.7, 9, 2);
    ctx.fill();
    ctx.strokeStyle = "#3a2a20";
    ctx.stroke();
  }
  function drawBlade(b) {
    ctx.fillStyle = "#e4e7ee";
    ctx.strokeStyle = "#6a717c";
    ctx.lineWidth = 1.4;
    ctx.beginPath();
    ctx.moveTo(-b.hw * 0.25, -4);
    ctx.lineTo(b.hw, 0);
    ctx.lineTo(-b.hw * 0.25, 4);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = "#6b3a2a";
    roundPath(ctx, -b.hw, -4, b.hw * 0.42, 8, 2);
    ctx.fill();
  }
  function drawGrenade(b) {
    const hot = b.fuse != null && b.fuse < 0.55 && Math.sin(performance.now() / 40) > 0;
    ctx.fillStyle = hot ? "#d23b32" : "#6d7a45";
    ctx.strokeStyle = "#243018";
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(0, 0, b.hw, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
    ctx.strokeStyle = "#d5d8df";
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    ctx.moveTo(0, -b.hw);
    ctx.lineTo(0, -b.hw - 5);
    ctx.stroke();
    ctx.beginPath();
    ctx.arc(5, -b.hw - 4, 3.5, Math.PI * 0.1, Math.PI * 1.15);
    ctx.stroke();
  }

  function drawBody(b) {
    if (b.static || b.removed) return;
    ctx.save();
    ctx.translate(b.x, b.y);
    ctx.rotate(b.angle);
    if (b.ttl != null && b.ttl < 0.7) ctx.globalAlpha *= Math.max(0, b.ttl / 0.7);
    if (b.kind === "person") drawPerson(b);
    else if (b.kind === "crate") drawCrate(b);
    else if (b.kind === "metal") drawMetal(b);
    else if (b.kind === "glass") drawGlass(b);
    else if (b.kind === "barrel") drawBarrel(b);
    else if (b.kind === "pistol") drawPistol(b);
    else if (b.kind === "shotgun") drawShotgun(b);
    else if (b.kind === "blade") drawBlade(b);
    else if (b.kind === "grenade") drawGrenade(b);
    else if (b.kind === "shard" || b.kind === "plank") {
      ctx.fillStyle = b.color || "#ccc";
      roundPath(ctx, -b.hw, -b.hh, b.hw * 2, b.hh * 2, 1);
      ctx.fill();
    }
    ctx.restore();
  }

  function drawAim(b, long) {
    if (b.kind !== "pistol" && b.kind !== "shotgun" && b.kind !== "blade") return;
    const c = Math.cos(b.angle);
    const s = Math.sin(b.angle);
    const x = b.x + c * (b.hw + 4);
    const y = b.y + s * (b.hw + 4);
    ctx.save();
    ctx.strokeStyle = long ? "rgba(180, 244, 255, 0.85)" : "rgba(180, 244, 255, 0.35)";
    ctx.lineWidth = long ? 2 : 1.5;
    ctx.setLineDash(long ? [] : [3, 4]);
    ctx.beginPath();
    ctx.moveTo(x, y);
    ctx.lineTo(x + c * (long ? 90 : 28), y + s * (long ? 90 : 28));
    ctx.stroke();
    ctx.restore();
  }

  function drawOutline(b, color) {
    ctx.save();
    ctx.translate(b.x, b.y);
    ctx.rotate(b.angle);
    ctx.strokeStyle = color;
    ctx.lineWidth = 2;
    if (b.shape === "circle") {
      ctx.beginPath();
      ctx.arc(0, 0, b.hw + 4, 0, Math.PI * 2);
      ctx.stroke();
    } else {
      const pad = 4;
      roundPath(ctx, -b.hw - pad, -b.hh - pad, (b.hw + pad) * 2, (b.hh + pad) * 2, Math.min(b.hw, b.hh) + 2);
      ctx.stroke();
    }
    ctx.restore();
  }

  function drawGhost() {
    if (state.tool !== "spawn" || !mouse.in) return;
    const p = clampSpawn(mouse.x, mouse.y, state.item);
    ctx.save();
    ctx.globalAlpha = 0.42;
    if (state.item === "blox") {
      const built = layoutHuman(p.x, p.y, {
        spawnId: -1, group: -2, humanId: -1, color: "#f4f2ec",
      });
      for (const part of built.parts) drawBody(part);
    } else {
      const angle = aimFor(state.item, p.x, p.y);
      const temp = makeBody({
        x: p.x, y: p.y, angle,
        hw: 20, hh: 20, kind: state.item, fuse: 2, spawnId: -1, group: -3,
        ...(state.item === "crate" ? { hw: 34, hh: 34 } : {}),
        ...(state.item === "metal" ? { hw: 30, hh: 30 } : {}),
        ...(state.item === "glass" ? { hw: 18, hh: 42 } : {}),
        ...(state.item === "barrel" ? { hw: 28, hh: 38 } : {}),
        ...(state.item === "pistol" ? { hw: 28, hh: 10 } : {}),
        ...(state.item === "shotgun" ? { hw: 46, hh: 9 } : {}),
        ...(state.item === "blade" ? { hw: 32, hh: 7 } : {}),
        ...(state.item === "grenade" ? { hw: 14, hh: 14, shape: "circle" } : {}),
      });
      drawBody(temp);
      drawAim(temp, true);
    }
    ctx.restore();
  }

  function drawHint() {
    if (!state.pristine || state.paused) return;
    const lines = t("room");
    const x = room.left + Math.min(80, (room.right - room.left) * 0.12) + (room.right - room.left) * 0.42;
    let y = room.top + (room.bottom - room.top) * 0.36;
    ctx.save();
    ctx.font = "16px ui-monospace, Menlo, Consolas, monospace";
    ctx.fillStyle = "rgba(168, 236, 255, 0.9)";
    ctx.textAlign = "left";
    ctx.textBaseline = "top";
    for (const line of lines) {
      ctx.fillText(line, x, y);
      y += 22;
    }
    ctx.restore();
  }

  function render() {
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, viewW, viewH);
    const sx = shake > 0.2 ? (Math.random() - 0.5) * shake : 0;
    const sy = shake > 0.2 ? (Math.random() - 0.5) * shake : 0;
    ctx.save();
    ctx.translate(sx, sy);
    if (bg) ctx.drawImage(bg, 0, 0, viewW, viewH);
    drawRoomFrame();
    ctx.save();
    for (const d of decals) {
      ctx.globalAlpha = d.a;
      ctx.fillStyle = d.color;
      ctx.beginPath();
      ctx.ellipse(d.x, d.y, d.rx, d.ry, d.rot, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    for (const b of bodies) if (!b.static && !b.removed) drawShadow(b);
    for (const b of bodies) drawBody(b);

    for (const b of bodies) {
      if (!b.static && !b.removed) drawAim(b, false);
    }

    const hover = mouse.in ? pick(mouse.x, mouse.y) : null;
    if (hover && state.tool !== "spawn") {
      const color = state.tool === "delete" ? "#ff6b78" : "#9be7ff";
      if (state.tool === "delete") {
        for (const b of bodies) {
          if (b.spawnId === hover.spawnId && !b.static) drawOutline(b, color);
        }
      } else drawOutline(hover, color);
      if (state.tool === "drag") {
        drawAim(hover, true);
        const label = hover.kind === "pistol" || hover.kind === "shotgun"
          ? t("fire")
          : hover.kind === "blade" ? t("slash") : "";
        if (label) {
          ctx.font = "12px ui-monospace, Menlo, Consolas, monospace";
          ctx.fillStyle = "#d8f7ff";
          ctx.textAlign = "left";
          ctx.fillText(label, mouse.x + 14, mouse.y - 10);
        }
      }
    }

    for (const p of particles) {
      ctx.globalAlpha = clamp(p.life * 2, 0, 1);
      ctx.fillStyle = p.color;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalAlpha = 1;

    for (const f of flashes) {
      const k = f.life / f.max;
      if (f.kind === "muzzle") {
        ctx.save();
        ctx.translate(f.x, f.y);
        ctx.rotate(f.angle || 0);
        ctx.globalAlpha = k;
        ctx.fillStyle = "#fff4d2";
        ctx.beginPath();
        ctx.ellipse(6, 0, 16 * k + 6, 7, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = "#ffb15a";
        ctx.beginPath();
        ctx.arc(0, 0, 7 * k + 3, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      } else {
        ctx.save();
        ctx.globalAlpha = k * 0.85;
        const rad = f.radius * (1.05 - k * 0.35);
        const g = ctx.createRadialGradient(f.x, f.y, 8, f.x, f.y, rad);
        g.addColorStop(0, "rgba(255,244,220,0.95)");
        g.addColorStop(0.25, "rgba(255,150,60,0.7)");
        g.addColorStop(1, "rgba(255,80,30,0)");
        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.arc(f.x, f.y, rad, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }
    }
    ctx.globalAlpha = 1;
    for (const a of arcs) {
      ctx.save();
      ctx.globalAlpha = a.life / a.max;
      ctx.strokeStyle = "#f4f7fb";
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.arc(a.x, a.y, 52, a.angle - 0.9, a.angle + 0.9);
      ctx.stroke();
      ctx.restore();
    }

    for (const bullet of bullets) {
      ctx.strokeStyle = "#f4f0c8";
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(bullet.x, bullet.y);
      const mag = Math.hypot(bullet.vx, bullet.vy) || 1;
      ctx.lineTo(bullet.x - (bullet.vx / mag) * 12, bullet.y - (bullet.vy / mag) * 12);
      ctx.stroke();
    }

    if (drag.body && !drag.body.removed && state.tool === "drag") {
      const [ax, ay] = worldPoint(drag.body, drag.lx, drag.ly);
      ctx.strokeStyle = "rgba(155, 231, 255, 0.45)";
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(ax, ay);
      ctx.lineTo(mouse.x, mouse.y);
      ctx.stroke();
    }

    drawGhost();
    drawHint();

    if (state.paused) {
      ctx.fillStyle = "rgba(6, 8, 10, 0.38)";
      ctx.fillRect(room.left, room.top, room.right - room.left, room.bottom - room.top);
      ctx.fillStyle = "#dff8ff";
      ctx.font = "700 48px Segoe UI, sans-serif";
      ctx.textAlign = "center";
      ctx.textBaseline = "middle";
      ctx.fillText(t("pausedWord"), (room.left + room.right) / 2, (room.top + room.bottom) / 2);
    }
    if (toastT > 0) {
      ctx.globalAlpha = clamp(toastT * 2, 0, 1);
      ctx.font = "14px ui-monospace, Menlo, Consolas, monospace";
      ctx.textAlign = "center";
      ctx.textBaseline = "top";
      const tw = ctx.measureText(toastMsg).width;
      const tx = (room.left + room.right) / 2;
      const ty = room.top + 18;
      ctx.fillStyle = "rgba(8,10,12,0.8)";
      roundPath(ctx, tx - tw / 2 - 12, ty - 6, tw + 24, 28, 6);
      ctx.fill();
      ctx.fillStyle = "#f0f4f8";
      ctx.fillText(toastMsg, tx, ty);
      ctx.globalAlpha = 1;
    }
    ctx.restore();
  }

  function stepVisuals(dt) {
    for (const f of flashes) f.life -= dt;
    flashes = flashes.filter((f) => f.life > 0);
    for (const a of arcs) a.life -= dt;
    arcs = arcs.filter((a) => a.life > 0);
    if (toastT > 0) toastT -= dt;
    if (shake > 0) {
      shake *= Math.pow(0.04, dt);
      if (shake < 0.15) shake = 0;
    }
  }

  function frame(t) {
    const now = t || performance.now();
    let dt = lastTime ? (now - lastTime) / 1000 : 0.016;
    lastTime = now;
    dt = clamp(dt, 0, 0.05);
    if (!state.paused) {
      acc += dt;
      let guard = 0;
      while (acc >= STEP && guard++ < 8) {
        substep(STEP);
        acc -= STEP;
      }
      if (guard >= 8) acc = 0;
      stepBullets(dt);
      stepFuses(dt);
      stepParticles(dt);
      stepDrips(dt);
      applyImpacts();
      sweep();
    } else if (drag.body) {
      solveDrag(dt);
    }
    stepVisuals(dt);
    render();
    requestAnimationFrame(frame);
  }

  function syncUI() {
    document.querySelectorAll("[data-item]").forEach((btn) => {
      const on = state.tool === "spawn" && btn.dataset.item === state.item;
      btn.setAttribute("aria-pressed", on ? "true" : "false");
    });
    document.querySelectorAll("[data-tool]").forEach((btn) => {
      btn.setAttribute("aria-pressed", state.tool === btn.dataset.tool ? "true" : "false");
    });
    const pauseBtn = document.getElementById("pause");
    pauseBtn.setAttribute("aria-pressed", state.paused ? "true" : "false");
    pauseBtn.title = state.paused ? t("title.resume") : t("title.pause");
    document.getElementById("pause-label").textContent = state.paused ? t("resume") : t("pause");
    canvas.dataset.tool = state.tool;
  }
  function applyLanguage() {
    document.documentElement.lang = lang;
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const value = t(el.dataset.i18n);
      if (typeof value === "string") el.textContent = value;
    });
    document.querySelectorAll("[data-i18n-title]").forEach((el) => {
      const value = t(el.dataset.i18nTitle);
      if (typeof value === "string") el.title = value;
    });
    document.querySelectorAll("[data-i18n-aria]").forEach((el) => {
      const value = t(el.dataset.i18nAria);
      if (typeof value === "string") el.setAttribute("aria-label", value);
    });
    document.querySelectorAll("[data-lang]").forEach((btn) => {
      btn.setAttribute("aria-pressed", btn.dataset.lang === lang ? "true" : "false");
    });
    const switcher = document.querySelector(".lang");
    if (switcher) switcher.setAttribute("aria-label", t("language"));
    if (toastT > 0) {
      const fulls = [COPY.en.full, COPY.de.full];
      if (fulls.includes(toastMsg)) toastMsg = t("full");
    }
    syncUI();
  }
  function setLang(next) {
    if (next !== "en" && next !== "de") return;
    lang = next;
    try { sessionStorage.setItem(LANG_KEY, lang); } catch (err) { /* ignore */ }
    applyLanguage();
  }
  function setTool(tool) {
    state.tool = tool;
    drag.body = null;
    canvas.classList.remove("grabbing");
    syncUI();
  }
  function setItem(item) {
    state.item = item;
    state.tool = "spawn";
    state.aimOverride = false;
    state.placeAngle = 0;
    drag.body = null;
    syncUI();
  }
  function togglePause() {
    state.paused = !state.paused;
    if (state.paused) {
      for (const b of bodies) {
        if (!b.static) {
          b.vx = 0;
          b.vy = 0;
          b.w = 0;
        }
      }
    }
    syncUI();
  }
  function resetWorld() {
    bodies = bodies.filter((b) => b.static);
    joints = [];
    bullets = [];
    particles = [];
    decals = [];
    flashes = [];
    arcs = [];
    fxQueue.length = 0;
    pendingHits.length = 0;
    drag.body = null;
    state.paused = false;
    state.pristine = true;
    shake = 0;
    canvas.classList.remove("grabbing");
    syncUI();
    snd("ui");
  }

  function evtPos(e) {
    const rect = canvas.getBoundingClientRect();
    return { x: e.clientX - rect.left, y: e.clientY - rect.top };
  }
  function inRoom(x, y) {
    return x >= room.left && x <= room.right && y >= room.top && y <= room.bottom;
  }

  canvas.addEventListener("pointerdown", (e) => {
    if (e.button === 2) {
      e.preventDefault();
      const p = evtPos(e);
      const b = pick(p.x, p.y);
      if (b) removeSpawn(b.spawnId);
      return;
    }
    if (e.button !== 0) return;
    try { canvas.setPointerCapture(e.pointerId); } catch (err) { /* synthetic events */ }
    const p = evtPos(e);
    mouse.down = true;
    mouse.x = p.x;
    mouse.y = p.y;
    mouse.in = true;
    lastPX = p.x;
    lastPY = p.y;
    lastPT = performance.now();
    pointerV.x = 0;
    pointerV.y = 0;
    try { ac(); } catch (err) { /* audio optional */ }
    if (!inRoom(p.x, p.y)) return;
    if (state.tool === "spawn") {
      spawnItem(state.item, p.x, p.y);
      return;
    }
    if (state.tool === "delete") {
      const b = pick(p.x, p.y);
      if (b) removeSpawn(b.spawnId);
      state.pristine = false;
      return;
    }
    const b = pick(p.x, p.y);
    if (!b) {
      drag.body = null;
      return;
    }
    const [lx, ly] = localPoint(b, p.x, p.y);
    drag.body = b;
    drag.lx = lx;
    drag.ly = ly;
    drag.moved = 0;
    drag.sx = p.x;
    drag.sy = p.y;
    drag.px = p.x;
    drag.py = p.y;
    canvas.classList.add("grabbing");
  });

  canvas.addEventListener("pointermove", (e) => {
    const p = evtPos(e);
    const now = performance.now();
    const dt = Math.max(0.008, (now - lastPT) / 1000);
    const ivx = (p.x - lastPX) / dt;
    const ivy = (p.y - lastPY) / dt;
    if (mouse.down) {
      pointerV.x = pointerV.x * 0.45 + ivx * 0.55;
      pointerV.y = pointerV.y * 0.45 + ivy * 0.55;
    }
    lastPX = p.x;
    lastPY = p.y;
    lastPT = now;
    mouse.x = p.x;
    mouse.y = p.y;
    mouse.in = inRoom(p.x, p.y);
    if (drag.body) drag.moved = Math.max(drag.moved, Math.hypot(p.x - drag.sx, p.y - drag.sy));
    if (mouse.down && state.tool === "delete") {
      const b = pick(p.x, p.y);
      if (b) removeSpawn(b.spawnId);
    }
  });

  function endPointer(e) {
    mouse.down = false;
    canvas.classList.remove("grabbing");
    const b = drag.body;
    const moved = drag.moved;
    drag.body = null;
    if (!b || b.removed || state.tool !== "drag") return;
    if (moved < 8) {
      b.vx = 0;
      b.vy = 0;
      b.w = 0;
      activate(b);
    } else if (!state.paused) {
      const pv = Math.hypot(pointerV.x, pointerV.y);
      const bv = Math.hypot(b.vx, b.vy);
      if (pv > 90 && pv > bv * 0.65) {
        b.vx = clamp(pointerV.x, -1800, 1800);
        b.vy = clamp(pointerV.y, -1800, 1800);
      }
    }
  }
  canvas.addEventListener("pointerup", endPointer);
  canvas.addEventListener("pointercancel", endPointer);
  canvas.addEventListener("pointerleave", () => {
    if (!mouse.down) mouse.in = false;
  });
  canvas.addEventListener("contextmenu", (e) => e.preventDefault());
  canvas.addEventListener("wheel", (e) => {
    e.preventDefault();
    const dir = e.deltaY > 0 ? 1 : -1;
    const step = 0.14 * dir;
    if (drag.body && !drag.body.removed) {
      drag.body.angle = normAngle(drag.body.angle + step);
      drag.body.w = 0;
      return;
    }
    if (state.tool === "drag") {
      const under = pick(mouse.x, mouse.y);
      if (under) {
        under.angle = normAngle(under.angle + step);
        under.w = 0;
        return;
      }
    }
    if (state.tool === "spawn") {
      if (!state.aimOverride) {
        const p = clampSpawn(mouse.x, mouse.y, state.item);
        state.placeAngle = aimFor(state.item, p.x, p.y);
        state.aimOverride = true;
      }
      state.placeAngle = normAngle(state.placeAngle + step);
    }
  }, { passive: false });

  document.querySelectorAll("[data-item]").forEach((btn) => {
    btn.addEventListener("click", () => setItem(btn.dataset.item));
  });
  document.querySelectorAll("[data-tool]").forEach((btn) => {
    btn.addEventListener("click", () => setTool(btn.dataset.tool));
  });
  document.getElementById("pause").addEventListener("click", togglePause);
  document.getElementById("reset").addEventListener("click", resetWorld);
  document.querySelectorAll("[data-lang]").forEach((btn) => {
    btn.addEventListener("click", () => setLang(btn.dataset.lang));
  });

  window.addEventListener("keydown", (e) => {
    if (e.repeat) return;
    if (e.target && (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA")) return;
    if (e.code === "Space") {
      e.preventDefault();
      togglePause();
      return;
    }
    if (e.key === "r" || e.key === "R") {
      if (!e.metaKey && !e.ctrlKey) resetWorld();
      return;
    }
    if (e.key === "Escape") setTool("drag");
    if (e.key === "x" || e.key === "X" || e.key === "Delete") setTool("delete");
    if (e.key === "Backspace") {
      e.preventDefault();
      setTool("delete");
    }
    const item = ITEM_KEYS[e.code];
    if (item) setItem(item);
  });

  window.addEventListener("resize", layout);

  function ac() {
    const Ctx = window.AudioContext || window.webkitAudioContext;
    if (!Ctx) return null;
    if (!audioCtx) audioCtx = new Ctx();
    if (audioCtx.state === "suspended") audioCtx.resume();
    return audioCtx;
  }
  function snd(name) {
    try {
      const actx = ac();
      if (!actx) return;
      const now = performance.now();
      if ((name === "ui" || name === "sever") && now - lastSnd < 50) return;
      lastSnd = now;
      const t = actx.currentTime;
      const tone = (freq, dur, gain, type) => {
        const o = actx.createOscillator();
        const g = actx.createGain();
        o.type = type || "sine";
        o.frequency.setValueAtTime(freq, t);
        g.gain.setValueAtTime(gain, t);
        g.gain.exponentialRampToValueAtTime(0.001, t + dur);
        o.connect(g);
        g.connect(actx.destination);
        o.start(t);
        o.stop(t + dur);
      };
      const noise = (dur, freq, gain) => {
        const n = Math.floor(actx.sampleRate * dur);
        const buffer = actx.createBuffer(1, n, actx.sampleRate);
        const data = buffer.getChannelData(0);
        for (let i = 0; i < n; i++) data[i] = Math.random() * 2 - 1;
        const src = actx.createBufferSource();
        src.buffer = buffer;
        const filter = actx.createBiquadFilter();
        filter.type = "lowpass";
        filter.frequency.value = freq;
        const g = actx.createGain();
        g.gain.setValueAtTime(gain, t);
        g.gain.exponentialRampToValueAtTime(0.001, t + dur);
        src.connect(filter);
        filter.connect(g);
        g.connect(actx.destination);
        src.start(t);
        src.stop(t + dur);
      };
      if (name === "ui") tone(720, 0.04, 0.03, "square");
      else if (name === "pistol") { noise(0.07, 2200, 0.16); tone(380, 0.05, 0.05, "square"); }
      else if (name === "shotgun") { noise(0.16, 900, 0.28); tone(120, 0.12, 0.08, "sine"); }
      else if (name === "slash") noise(0.06, 2600, 0.08);
      else if (name === "boom") { noise(0.4, 280, 0.32); tone(62, 0.38, 0.12, "sine"); }
      else if (name === "glass") { tone(1680, 0.09, 0.05, "triangle"); tone(2200, 0.07, 0.03, "sine"); }
      else if (name === "wood") noise(0.08, 700, 0.08);
      else if (name === "sever") noise(0.05, 500, 0.07);
    } catch (err) { /* sound is optional */ }
  }

  window.BLOODY = {
    get count() { return bodies.filter((b) => !b.static && !b.removed).length; },
    get humans() { return countHumans(); },
    get decals() { return decals.length; },
    get paused() { return state.paused; },
    get pristine() { return state.pristine; },
    bodies() {
      return bodies.filter((b) => !b.static && !b.removed).map((b) => ({
        kind: b.kind, role: b.role, x: b.x, y: b.y, angle: b.angle, hp: b.hp, severed: b.severed, fuse: b.fuse,
      }));
    },
    room() { return { ...room }; },
    spawn(item, x, y) { spawnItem(item, x, y); },
    reset() { resetWorld(); },
    setTool,
    setItem,
    pause: togglePause,
    get lang() { return lang; },
    setLang,
  };

  layout();
  applyLanguage();
  requestAnimationFrame(frame);
})();
