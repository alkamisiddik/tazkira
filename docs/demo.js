(() => {
  const NOTCH = { width: 200, height: 32 };
  const CARD_WIDTH = 480;
  const WIDEST_LINE = 640;
  const LINE_PADDING = 44;
  const SHOW_FOR = 8000;
  const CLOSE_AFTER = 450;
  const SAID_CLOSE_AFTER = 1400;
  const GAP_BETWEEN = 2200;

  const CAPTIONS = {
    quiet: "Quiet is just a moon beside the notch. Point at it to read the words.",
    oneLine: "One line shows the Arabic, and the English letters when there's room.",
    full: "Full shows the whole Remembrance straight away.",
  };

  const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const coarsePointer = matchMedia("(hover: none)").matches;

  // SwiftUI's spring(response:dampingFraction:) sampled into a CSS linear() easing.
  const supportsLinear = CSS.supports("transition-timing-function", "linear(0, 1)");
  function spring(response, damping) {
    if (reducedMotion) return { ms: 200, ease: "ease" };
    const w = (2 * Math.PI) / response;
    const wd = w * Math.sqrt(1 - damping * damping);
    const settle = -Math.log(0.002) / (damping * w);
    if (!supportsLinear) return { ms: Math.round(settle * 1000), ease: "cubic-bezier(0.34, 1.3, 0.64, 1)" };
    const points = [];
    for (let i = 0; i <= 48; i++) {
      const t = (settle * i) / 48;
      const x = 1 - Math.exp(-damping * w * t) * (Math.cos(wd * t) + ((damping * w) / wd) * Math.sin(wd * t));
      points.push(x.toFixed(4));
    }
    points[48] = "1";
    return { ms: Math.round(settle * 1000), ease: `linear(${points.join(", ")})` };
  }
  const GROW = spring(0.5, 0.72);
  const SHRINK = spring(0.4, 0.9);
  const HOVER = spring(0.4, 0.8);

  const el = (tag, cls, text) => {
    const node = document.createElement(tag);
    if (cls) node.className = cls;
    if (text != null) node.textContent = text;
    return node;
  };
  const moon = () => {
    const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    svg.setAttribute("aria-hidden", "true");
    const use = document.createElementNS("http://www.w3.org/2000/svg", "use");
    use.setAttribute("href", "#moon");
    svg.append(use);
    return svg;
  };

  // Shows for 8 seconds, freezes while hovered, and gets at least 1 more second after a hover.
  class Clock {
    constructor(onEnd) { this.onEnd = onEnd; this.timer = null; }
    start(paused) {
      this.stop();
      this.left = SHOW_FOR;
      if (!paused) this.run();
    }
    run() {
      this.since = performance.now();
      this.timer = setTimeout(this.onEnd, this.left);
    }
    pause() {
      if (this.since == null) return;
      this.left -= performance.now() - this.since;
      this.stop();
    }
    resume() {
      if (this.since != null) return;
      this.left = Math.max(this.left, 1000);
      this.run();
    }
    stop() { clearTimeout(this.timer); this.since = null; }
  }

  function wrap(content, width) {
    const layer = el("div", "layer");
    if (width) layer.style.width = width + "px";
    layer.append(content);
    return layer;
  }

  // The whole Remembrance, which every size opens into.
  function cardLayer(r, notch) {
    const card = el("div", "card");
    card.style.paddingTop = (notch ? NOTCH.height : 4) + 14 + "px";
    const foot = el("div", "foot line");
    foot.append(moon(), el("span", null, `${r.kind} · ${r.source}`));
    card.append(el("div", "ar line", r.arabic), el("div", "tr line", r.transliteration),
      el("div", "mn line", r.meaning), foot);
    [...card.children].forEach((line, i) => line.style.setProperty("--i", i));
    return wrap(card, CARD_WIDTH);
  }
  const cardShape = (layers) => ({ width: CARD_WIDTH, height: layers.card.offsetHeight, bottom: 24, top: 10, show: ["card"] });
  const closedShape = (notch) => notch
    ? { width: NOTCH.width, height: NOTCH.height, bottom: 12, top: 6, show: [] }
    : { width: 170, height: 0, bottom: 0, top: 0, opacity: 0, show: [] };

  // The app's three Pill sizes. Quiet and One line open into the card when hovered.
  const STYLES = {
    quiet: {
      build(r, notch) {
        const row = el("div", "quiet-row");
        const gap = el("span");
        gap.style.width = (notch ? NOTCH.width : 16) + "px";
        const left = el("span", "side");
        left.append(moon());
        row.append(left, gap, el("span", "side kind", r.kind));
        row.style.height = (notch ? NOTCH.height : 30) + "px";
        return { main: wrap(row, notch ? NOTCH.width + 100 : 170), card: cardLayer(r, notch) };
      },
      shape(phase, notch, layers) {
        if (phase === "hovered") return cardShape(layers);
        return { width: notch ? NOTCH.width + 100 : 170, height: notch ? NOTCH.height : 30, bottom: 14, top: 8, show: ["main"] };
      },
    },
    oneLine: {
      build(r, notch) {
        const row = el("div", "line-row");
        row.append(moon(), el("span", "ar", r.arabic), el("span", "tr", r.transliteration));
        const main = wrap(row);
        main.style.top = (notch ? NOTCH.height : 0) + "px";
        return { main, card: cardLayer(r, notch) };
      },
      // Drops the English letters when the line would be wider than the widest the app allows.
      fit(layers, notch) {
        const main = layers.main;
        main.style.width = "max-content";
        if (main.offsetWidth > WIDEST_LINE) main.querySelector(".tr").remove();
        const least = notch ? NOTCH.width + 60 : 260;
        main.style.width = Math.min(WIDEST_LINE, Math.max(least, main.offsetWidth)) + "px";
      },
      shape(phase, notch, layers) {
        if (phase === "hovered") return cardShape(layers);
        return { width: layers.main.offsetWidth, height: (notch ? NOTCH.height : 0) + 32, bottom: 16, top: 8, show: ["main"] };
      },
    },
    full: {
      build(r, notch) { return { card: cardLayer(r, notch) }; },
      shape(phase, notch, layers) { return cardShape(layers); },
    },
  };

  // Plays one Pill at a time on the fake screen, like the app's PillPresenter.
  class Demo {
    constructor(stage) {
      this.stage = stage;
      this.style = "full";
      this.notch = true;
      this.phase = "closed";
      this.generation = 0;
      this.pointerInside = false;
      this.saidToday = 0;
      this.queue = [];
      this.clock = new Clock(() => this.close());
      this.makePill();
    }

    next() {
      if (!this.queue.length) {
        const all = window.REMEMBRANCES.slice();
        for (let i = all.length - 1; i > 0; i--) {
          const j = Math.floor(Math.random() * (i + 1));
          [all[i], all[j]] = [all[j], all[i]];
        }
        this.queue = all;
      }
      return this.queue.shift();
    }

    makePill() {
      this.pill?.remove();
      const pill = el("div", "pill");
      pill.hidden = true;
      pill.tabIndex = 0;
      pill.setAttribute("role", "button");
      pill.setAttribute("aria-label", "Mark this Remembrance as said. Escape closes it.");
      this.ears = [el("div", "ear l"), el("div", "ear r")];
      this.body = el("div", "body");
      const x = el("button", "x", "✕");
      x.tabIndex = -1;
      x.setAttribute("aria-hidden", "true");
      x.addEventListener("click", (e) => { e.stopPropagation(); this.close(); });
      pill.append(...this.ears, this.body, x);
      pill.addEventListener("pointerenter", (e) => { if (e.pointerType === "mouse") this.hover(true); });
      pill.addEventListener("pointerleave", (e) => { if (e.pointerType === "mouse") this.hover(false); });
      pill.addEventListener("pointerdown", (e) => { this.lastPointer = e.pointerType; });
      pill.addEventListener("click", () => this.tap());
      pill.addEventListener("keydown", (e) => {
        if (e.key === "Enter" || e.key === " ") { e.preventDefault(); this.lastPointer = "key"; this.tap(); }
        if (e.key === "Escape") this.close();
      });
      this.stage.append(pill);
      this.pill = pill;
      this.layers = {};
    }

    fill(r) {
      this.current = r;
      this.body.replaceChildren();
      this.layers = STYLES[this.style].build(r, this.notch);
      Object.values(this.layers).forEach((layer) => this.body.append(layer));
      STYLES[this.style].fit?.(this.layers, this.notch);
      onRemembrance(r);
    }

    apply(phase, motion) {
      const s = phase === "closed" ? closedShape(this.notch) : STYLES[this.style].shape(phase, this.notch, this.layers);
      const t = motion ? `${motion.ms}ms ${motion.ease}` : "0s";
      this.pill.style.transition = `width ${t}, height ${t}, opacity ${motion ? "0.25s ease" : "0s"}`;
      this.body.style.transition = `border-radius ${t}`;
      this.pill.style.width = s.width + "px";
      this.pill.style.height = s.height + "px";
      this.pill.style.opacity = s.opacity ?? 1;
      this.body.style.borderRadius = `0 0 ${s.bottom}px ${s.bottom}px`;

      // The top corners flare outwards, like the notch melting into the menu bar.
      const top = Math.min(s.top, s.height);
      this.ears.forEach((ear, i) => {
        ear.style.transition = `width ${t}, height ${t}, ${i ? "right" : "left"} ${t}`;
        ear.style.width = ear.style.height = top + "px";
        ear.style[i ? "right" : "left"] = -top + "px";
      });

      for (const [name, layer] of Object.entries(this.layers)) layer.classList.toggle("on", s.show.includes(name));
      this.pill.classList.toggle("lifted", phase !== "closed");
      this.pill.classList.toggle("notched", this.notch);
      this.pill.classList.toggle("show-x", phase === "hovered" && !this.said);
    }

    show(r) {
      const g = ++this.generation;
      clearTimeout(this.pending);
      this.said = false;
      if (this.phase === "closed") {
        this.pill.hidden = false;
        this.fill(r);
        this.apply("closed", null);
        this.pill.getBoundingClientRect();
        this.phase = "open";
        this.apply("open", GROW);
        this.clock.start(false);
        return;
      }
      // A new one while open morphs to the new words, and stays paused under the mouse.
      Object.values(this.layers).forEach((layer) => layer.classList.remove("on"));
      setTimeout(() => {
        if (g !== this.generation) return;
        this.fill(r);
        this.pill.getBoundingClientRect();
        this.phase = this.pointerInside ? "hovered" : "open";
        this.apply(this.phase, GROW);
        this.clock.start(this.pointerInside);
      }, 160);
    }

    hover(inside) {
      this.pointerInside = inside;
      // Once said, it stays open until it closes by itself.
      if (this.phase === "closed" || this.said) return;
      this.phase = inside ? "hovered" : "open";
      this.apply(this.phase, HOVER);
      inside ? this.clock.pause() : this.clock.resume();
    }

    tap() {
      if (this.phase === "closed" || this.said) return;
      if (this.phase === "open" && this.style !== "full") {
        this.phase = "hovered";
        this.apply("hovered", HOVER);
        // On a phone the first tap only opens it, since there is no hover.
        if (this.lastPointer === "touch" || this.lastPointer === "pen") { this.clock.start(false); return; }
      }
      this.markSaid();
    }

    markSaid() {
      this.said = true;
      this.saidToday += 1;
      this.clock.stop();
      const foot = this.pill.querySelector(".foot");
      foot.querySelector("span").textContent = `Said it · ${this.saidToday} today`;
      foot.classList.add("said");
      this.pill.classList.remove("show-x");
      const g = this.generation;
      this.pending = setTimeout(() => { if (g === this.generation) this.close(); }, SAID_CLOSE_AFTER);
    }

    close(then) {
      if (this.phase === "closed") return;
      const g = ++this.generation;
      clearTimeout(this.pending);
      this.phase = "closed";
      this.pointerInside = false;
      this.clock.stop();
      this.apply("closed", SHRINK);
      setTimeout(() => {
        if (g !== this.generation) return;
        this.pill.hidden = true;
        if (then) then();
        else this.pending = setTimeout(() => this.show(this.next()), GAP_BETWEEN);
      }, CLOSE_AFTER);
    }

    // Switching size or screen closes the current Pill, then shows the same words again.
    change(update) {
      clearTimeout(this.pending);
      const again = () => {
        update();
        this.makePill();
        this.show(this.current || this.next());
      };
      if (this.phase === "closed") { this.generation++; again(); }
      else this.close(again);
    }
  }

  // Lays the stage out in the app's points and scales it to the page width.
  const viewport = document.getElementById("viewport");
  const stage = document.getElementById("stage");
  function layout() {
    const available = viewport.clientWidth;
    const width = Math.max(720, available);
    const height = Math.round(Math.max(430, width * 0.52));
    const scale = available / width;
    stage.style.width = width + "px";
    stage.style.height = height + "px";
    stage.style.transform = `scale(${scale})`;
    viewport.style.height = height * scale + "px";
  }
  new ResizeObserver(layout).observe(viewport);
  layout();

  const reader = document.getElementById("reader");
  function onRemembrance(r) {
    reader.replaceChildren(el("div", "ar", r.arabic), el("div", "tr", r.transliteration), el("div", "mn", r.meaning));
  }

  const demo = new Demo(stage);

  // Don't let it close unseen while the tab is hidden.
  document.addEventListener("visibilitychange", () => {
    if (demo.phase === "closed" || demo.said) return;
    if (document.hidden) demo.clock.pause();
    else if (!demo.pointerInside) demo.clock.resume();
  });

  const tabs = [...document.querySelectorAll("#styleTabs button")];
  const caption = document.getElementById("styleCaption");
  tabs.forEach((tab) => tab.addEventListener("click", () => {
    if (tab.dataset.style === demo.style) return;
    tabs.forEach((t) => t.setAttribute("aria-selected", String(t === tab)));
    caption.textContent = CAPTIONS[tab.dataset.style];
    demo.change(() => { demo.style = tab.dataset.style; });
  }));
  caption.textContent = CAPTIONS[demo.style];

  const notchEl = document.getElementById("notch");
  const notchButtons = [...document.querySelectorAll(".toggle button")];
  notchButtons.forEach((b) => b.addEventListener("click", () => {
    const notch = b.dataset.notch === "true";
    if (notch === demo.notch) return;
    notchButtons.forEach((x) => x.setAttribute("aria-pressed", String(x === b)));
    demo.change(() => { demo.notch = notch; notchEl.hidden = !notch; });
  }));

  document.getElementById("another").addEventListener("click", () => {
    clearTimeout(demo.pending);
    demo.show(demo.next());
  });

  if (coarsePointer) {
    document.getElementById("hint").textContent = "Tap the Pill to open it. Tap again once you've said it.";
  }

  const copy = document.getElementById("copy");
  copy.addEventListener("click", async () => {
    const text = document.getElementById("installCmd").textContent;
    try {
      await navigator.clipboard.writeText(text);
      copy.textContent = "Copied";
    } catch {
      getSelection().selectAllChildren(document.getElementById("installCmd"));
      copy.textContent = "Press ⌘C";
    }
    setTimeout(() => { copy.textContent = "Copy"; }, 1800);
  });

  const first = window.REMEMBRANCES.find((r) => r.id === "subhanallah-wa-bihamdihi");
  const start = () => setTimeout(() => demo.show(first), 600);
  document.fonts.load('30px "Amiri"').then(start, start);
})();
