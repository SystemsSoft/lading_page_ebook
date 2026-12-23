/* =========================================================
   450 Parcerias no Instagram — lógica da página
   ========================================================= */
(() => {
  "use strict";

  const CHECKOUT_URL = "https://buy.stripe.com/5kQ9AMbqecckdFl9Fh7wA00";
  const STATUS_URL = "https://athennaserver-5c57d33a2f13.herokuapp.com/ebook-status";

  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const finePointer = window.matchMedia("(hover: hover) and (pointer: fine)").matches;

  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

  /* ---------------------------------------------------------
     ROTAS
     Suporta os mesmos formatos de retorno do Stripe que o app
     Flutter aceitava:
       /?session_id=...#/download
       /#/download?session_id=...
       /download?session_id=...
       /#/payment-success   ou   /payment-success
     --------------------------------------------------------- */
  function parseRoute() {
    const url = new URL(window.location.href);
    const params = new URLSearchParams(url.search);
    let path = url.pathname;

    const hash = url.hash.replace(/^#/, "");
    if (hash) {
      const h = new URL(hash.startsWith("/") ? hash : "/" + hash, url.origin);
      h.searchParams.forEach((v, k) => params.set(k, v));
      if (h.pathname !== "/") path = h.pathname;
    }

    path = path.replace(/\/index\.html$/, "/").replace(/\/+$/, "") || "/";
    return { path, params };
  }

  function showView(name) {
    $$(".view").forEach((v) => { v.hidden = v.dataset.view !== name; });
    window.scrollTo(0, 0);
  }

  function goToSuccess() {
    history.replaceState(null, "", window.location.pathname.replace(/[^/]*$/, "") + "#/payment-success");
    showView("success");
    document.title = "Pagamento confirmado — 450 Parcerias no Instagram";
    // reinicia as animações da tela
    const view = $('[data-view="success"]');
    view.querySelectorAll(".check, .s-in").forEach((el) => {
      el.style.animation = "none"; void el.offsetWidth; el.style.animation = "";
    });
    setTimeout(() => confetti(), 900);
  }

  /* ---------------------------------------------------------
     TOASTS
     --------------------------------------------------------- */
  function toast(message, action) {
    const box = $("#toasts");
    const el = document.createElement("div");
    el.className = "toast";
    const msg = document.createElement("span");
    msg.className = "toast__msg";
    msg.textContent = message;
    el.append(msg);

    const close = () => {
      el.classList.add("is-out");
      el.addEventListener("animationend", () => el.remove(), { once: true });
    };

    if (action) {
      const b = document.createElement("button");
      b.type = "button";
      b.textContent = action.label;
      b.addEventListener("click", () => { close(); action.onClick(); });
      el.append(b);
    }
    box.append(el);
    setTimeout(close, action ? 9000 : 5000);
  }

  /* ---------------------------------------------------------
     PAGAMENTO
     --------------------------------------------------------- */
  function startCheckout() {
    window.location.href = CHECKOUT_URL;
  }

  async function checkPaymentStatus(sessionId) {
    if (!sessionId) {
      toast("Sessão de pagamento não encontrada no retorno do Stripe.");
      return;
    }
    const loader = $("#loader");
    loader.hidden = false;
    try {
      const res = await fetch(`${STATUS_URL}?session_id=${encodeURIComponent(sessionId)}`);
      const body = (await res.text()).trim();
      if (res.ok && body === "success") {
        goToSuccess();
      } else {
        toast("Pagamento ainda não aprovado. Tente novamente em alguns segundos.", {
          label: "Verificar",
          onClick: () => checkPaymentStatus(sessionId),
        });
      }
    } catch (_) {
      toast("Falha ao consultar pagamento. Verifique sua conexão.", {
        label: "Tentar de novo",
        onClick: () => checkPaymentStatus(sessionId),
      });
    } finally {
      loader.hidden = true;
    }
  }

  function initRoute() {
    const { path, params } = parseRoute();
    const sessionId = params.get("session_id");

    if (/\/payment-success$/.test(path)) {
      goToSuccess();
      return;
    }

    showView("landing");

    if (sessionId) {
      checkPaymentStatus(sessionId);
    } else if (/\/download$/.test(path)) {
      toast("Retorno sem session_id. Finalize a compra para liberar o download.");
    }
  }

  /* ---------------------------------------------------------
     BOTÕES: checkout, ripple e efeito magnético
     --------------------------------------------------------- */
  function initButtons() {
    $$(".js-checkout").forEach((b) => b.addEventListener("click", startCheckout));

    $$(".btn").forEach((btn) => {
      btn.addEventListener("pointerdown", (e) => {
        const r = btn.getBoundingClientRect();
        const size = Math.max(r.width, r.height) * 2.2;
        const s = document.createElement("span");
        s.className = "ripple";
        s.style.width = s.style.height = size + "px";
        s.style.left = e.clientX - r.left + "px";
        s.style.top = e.clientY - r.top + "px";
        btn.append(s);
        s.addEventListener("animationend", () => s.remove());
      });
    });

    if (!finePointer || reduceMotion) return;
    $$(".magnetic").forEach((btn) => {
      btn.addEventListener("pointermove", (e) => {
        const r = btn.getBoundingClientRect();
        const x = (e.clientX - r.left - r.width / 2) * 0.25;
        const y = (e.clientY - r.top - r.height / 2) * 0.35;
        btn.style.transform = `translate(${x}px, ${y}px)`;
      });
      btn.addEventListener("pointerleave", () => { btn.style.transform = ""; });
    });
  }

  /* ---------------------------------------------------------
     SCROLL: reveal, nav, barra fixa, progresso
     --------------------------------------------------------- */
  function initScroll() {
    const io = new IntersectionObserver((entries) => {
      entries.forEach((en) => {
        if (en.isIntersecting) {
          en.target.classList.add("is-in");
          io.unobserve(en.target);
        }
      });
    }, { threshold: 0.15, rootMargin: "0px 0px -40px 0px" });
    $$(".reveal").forEach((el) => io.observe(el));

    const nav = $("#nav");
    const sticky = $("#stickyCta");
    const bar = $(".progress span");
    const hero = $(".hero");
    const footer = $(".footer");

    let ticking = false;
    const onScroll = () => {
      ticking = false;
      const y = window.scrollY;
      const max = document.documentElement.scrollHeight - window.innerHeight;
      bar.style.setProperty("--p", max > 0 ? (y / max).toFixed(4) : 0);

      const pastHero = y > hero.offsetHeight * 0.6;
      nav.classList.toggle("is-visible", pastHero);
      const nearFooter = footer.getBoundingClientRect().top < window.innerHeight;
      sticky.classList.toggle("is-visible", pastHero && !nearFooter);
    };
    window.addEventListener("scroll", () => {
      if (!ticking) { ticking = true; requestAnimationFrame(onScroll); }
    }, { passive: true });
    onScroll();
  }

  /* ---------------------------------------------------------
     CONTADOR 0 → 450
     --------------------------------------------------------- */
  function initCounter() {
    $$("[data-count]").forEach((el) => {
      const target = +el.dataset.count;
      if (reduceMotion) { el.textContent = target; return; }
      const duration = 2000;
      const start = performance.now() + 400;
      const tick = (now) => {
        const t = Math.min(Math.max((now - start) / duration, 0), 1);
        const eased = 1 - Math.pow(1 - t, 4);
        el.textContent = Math.round(target * eased);
        if (t < 1) requestAnimationFrame(tick);
      };
      requestAnimationFrame(tick);
    });
  }

  /* ---------------------------------------------------------
     LIVRO 3D (tilt com o mouse) + brilho do cursor + spotlight
     --------------------------------------------------------- */
  function initPointerFx() {
    if (!finePointer || reduceMotion) return;

    const book = $("#book");
    const shine = $(".book__shine");
    const visual = $(".hero__visual");

    visual.addEventListener("pointermove", (e) => {
      const r = visual.getBoundingClientRect();
      const px = (e.clientX - r.left) / r.width - 0.5;
      const py = (e.clientY - r.top) / r.height - 0.5;
      book.style.setProperty("--ry", `${px * 30}deg`);
      book.style.setProperty("--rx", `${-py * 22}deg`);
      shine.style.setProperty("--shine", `${(1 - (px + 0.5)) * 100}%`);
    });
    visual.addEventListener("pointerleave", () => {
      book.style.removeProperty("--ry");
      book.style.removeProperty("--rx");
      shine.style.removeProperty("--shine");
    });

    const glow = $(".cursor-glow");
    window.addEventListener("pointermove", (e) => {
      glow.style.setProperty("--cx", e.clientX + "px");
      glow.style.setProperty("--cy", e.clientY + "px");
    }, { passive: true });

    $$(".card").forEach((c) => {
      c.addEventListener("pointermove", (e) => {
        const r = c.getBoundingClientRect();
        c.style.setProperty("--mx", e.clientX - r.left + "px");
        c.style.setProperty("--my", e.clientY - r.top + "px");
      });
    });
  }

  /* ---------------------------------------------------------
     FAQ com abertura suave
     --------------------------------------------------------- */
  function initFaq() {
    $$(".faq__item").forEach((item) => {
      const summary = $("summary", item);
      const body = $(".faq__body", item);
      summary.addEventListener("click", (e) => {
        if (reduceMotion) return;
        e.preventDefault();
        if (item.open) {
          const h = body.scrollHeight;
          body.animate([{ height: h + "px", opacity: 1 }, { height: "0px", opacity: 0 }], { duration: 350, easing: "cubic-bezier(.16,1,.3,1)" })
            .onfinish = () => { item.open = false; };
        } else {
          // fecha os outros
          $$(".faq__item[open]").forEach((o) => { if (o !== item) o.open = false; });
          item.open = true;
          const h = body.scrollHeight;
          body.animate([{ height: "0px", opacity: 0 }, { height: h + "px", opacity: 1 }], { duration: 450, easing: "cubic-bezier(.16,1,.3,1)" });
        }
      });
    });
  }

  /* ---------------------------------------------------------
     FAÍSCAS DOURADAS SUBINDO (canvas de fundo)
     --------------------------------------------------------- */
  function initEmbers() {
    if (reduceMotion) return;
    const canvas = $("#embers");
    const ctx = canvas.getContext("2d");
    let w, h, dpr, particles;
    const colors = ["255,179,0", "255,122,26", "255,213,106", "255,45,122"];

    const make = (initial) => ({
      x: Math.random() * w,
      y: initial ? Math.random() * h : h + 10,
      r: Math.random() * 1.8 + 0.4,
      vy: Math.random() * 0.5 + 0.15,
      vx: (Math.random() - 0.5) * 0.25,
      phase: Math.random() * Math.PI * 2,
      c: colors[(Math.random() * colors.length) | 0],
    });

    function resize() {
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.clientWidth; h = canvas.clientHeight;
      canvas.width = w * dpr; canvas.height = h * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      const count = Math.round(Math.min(90, (w * h) / 16000));
      particles = Array.from({ length: count }, () => make(true));
    }

    let mouseX = 0;
    window.addEventListener("pointermove", (e) => { mouseX = (e.clientX / w - 0.5); }, { passive: true });

    let t = 0;
    function frame() {
      t += 0.016;
      ctx.clearRect(0, 0, w, h);
      ctx.globalCompositeOperation = "lighter";
      for (const p of particles) {
        p.y -= p.vy;
        p.x += p.vx + Math.sin(t + p.phase) * 0.2 + mouseX * 0.3;
        if (p.y < -10 || p.x < -20 || p.x > w + 20) Object.assign(p, make(false));
        const alpha = 0.35 + Math.sin(t * 2 + p.phase) * 0.35;
        const g = ctx.createRadialGradient(p.x, p.y, 0, p.x, p.y, p.r * 6);
        g.addColorStop(0, `rgba(${p.c},${alpha})`);
        g.addColorStop(1, `rgba(${p.c},0)`);
        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.r * 6, 0, Math.PI * 2);
        ctx.fill();
      }
      requestAnimationFrame(frame);
    }

    resize();
    window.addEventListener("resize", resize);
    requestAnimationFrame(frame);
  }

  /* ---------------------------------------------------------
     CONFETE (tela de sucesso)
     --------------------------------------------------------- */
  function confetti() {
    if (reduceMotion) return;
    const canvas = $("#confetti");
    const ctx = canvas.getContext("2d");
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const w = window.innerWidth, h = window.innerHeight;
    canvas.width = w * dpr; canvas.height = h * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

    const colors = ["#ffb300", "#ff6a1a", "#ff2d7a", "#8a3dff", "#22c55e", "#ffd56a", "#ffffff"];
    const pieces = [];
    const burst = (x, dir) => {
      for (let i = 0; i < 90; i++) {
        const angle = (-Math.PI / 2) + dir * (Math.random() * 0.9) + (Math.random() - 0.5) * 0.6;
        const speed = Math.random() * 14 + 8;
        pieces.push({
          x, y: h + 10,
          vx: Math.cos(angle) * speed, vy: Math.sin(angle) * speed,
          w: Math.random() * 8 + 5, h: Math.random() * 12 + 6,
          rot: Math.random() * Math.PI, vr: (Math.random() - 0.5) * 0.4,
          c: colors[(Math.random() * colors.length) | 0],
          life: 0,
        });
      }
    };
    burst(w * 0.1, 0.6);
    burst(w * 0.9, -0.6);
    setTimeout(() => burst(w * 0.5, 0), 350);

    const start = performance.now();
    function frame(now) {
      ctx.clearRect(0, 0, w, h);
      for (const p of pieces) {
        p.vy += 0.32; p.vx *= 0.985; p.vy *= 0.985;
        p.x += p.vx; p.y += p.vy; p.rot += p.vr; p.life++;
        ctx.save();
        ctx.translate(p.x, p.y);
        ctx.rotate(p.rot);
        ctx.scale(1, Math.cos(p.life * 0.15));
        ctx.fillStyle = p.c;
        ctx.fillRect(-p.w / 2, -p.h / 2, p.w, p.h);
        ctx.restore();
      }
      if (now - start < 5000) requestAnimationFrame(frame);
      else ctx.clearRect(0, 0, w, h);
    }
    requestAnimationFrame(frame);
  }

  /* --------------------------------------------------------- */
  $("#year").textContent = new Date().getFullYear();
  initButtons();
  initScroll();
  initCounter();
  initPointerFx();
  initFaq();
  initEmbers();
  initRoute();
  window.addEventListener("hashchange", initRoute);
})();
