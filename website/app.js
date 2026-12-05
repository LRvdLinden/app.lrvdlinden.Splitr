/* Splitr-website: taal van het toestel, cookiebanner, verdeel-demo en animaties. */
(() => {
  const dict = window.SPLITR_I18N || {};
  const LOCALES = { nl: "nl-NL", fr: "fr-BE", en: "en-GB" };
  const store = (area, key, value) => {
    try {
      if (value === undefined) return window[area].getItem(key);
      window[area].setItem(key, value);
    } catch (e) { /* opslag geblokkeerd: dan gewoon niet onthouden */ }
    return null;
  };

  // Nederlands staat in de HTML; bewaar het als bron.
  const nl = {};
  document.querySelectorAll("[data-i18n]").forEach((el) => { nl[el.dataset.i18n] = el.textContent; });
  document.querySelectorAll("[data-i18n-html]").forEach((el) => { nl[el.dataset.i18nHtml] = el.innerHTML; });
  document.querySelectorAll("[data-i18n-attr]").forEach((el) => {
    const [attr, key] = el.dataset.i18nAttr.split(":");
    nl[key] = el.getAttribute(attr);
  });

  /** Taal van het toestel. Nederlands of Frans in de voorkeuren gaat voor;
   *  staat het toestel op Engels maar ben je in Nederland of België (regio of
   *  tijdzone), dan opent de site in het Nederlands. Elders: Engels. */
  const deviceLang = () => {
    const list = navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language || "en"];
    const tags = list.map((l) => String(l).toLowerCase());
    for (const t of tags) {
      const code = t.slice(0, 2);
      if (code === "nl" || code === "fr") return code;
    }
    let zone = "";
    try { zone = Intl.DateTimeFormat().resolvedOptions().timeZone || ""; } catch (e) { zone = ""; }
    const local = tags.some((t) => /-(nl|be)\b/.test(t)) || zone === "Europe/Amsterdam" || zone === "Europe/Brussels";
    return local ? "nl" : "en";
  };

  let lang = "nl";
  const money = (cents) => (cents / 100).toLocaleString(LOCALES[lang], { style: "currency", currency: "EUR" });

  // ---------- verdeel-demo (zelfde eerlijke verdeling als de app) ----------
  const distribute = (total, weights, offset = 0) => {
    const sum = weights.reduce((a, b) => a + b, 0);
    if (sum <= 0) return weights.map(() => 0);
    const base = weights.map((w) => Math.floor((total * w) / sum));
    let rest = total - base.reduce((a, b) => a + b, 0);
    const n = weights.length;
    const order = weights.map((w, i) => [i, (total * w) % sum])
      .sort((a, b) => (b[1] - a[1]) || (((a[0] - offset + n) % n) - ((b[0] - offset + n) % n)));
    for (let k = 0; rest > 0; k++) {
      const idx = order[k % n][0];
      if (weights[idx] > 0) { base[idx] += 1; rest -= 1; }
    }
    return base;
  };

  const PAID = 7325;
  const demo = document.getElementById("demo");
  const renderDemo = () => {
    if (!demo) return;
    const items = [0, 0, 0];
    let subtotal = 0;
    demo.querySelectorAll(".ph-items li").forEach((row, r) => {
      const cents = Number(row.dataset.cents);
      subtotal += cents;
      const who = [...row.querySelectorAll(".pchip")]
        .filter((b) => b.getAttribute("aria-pressed") === "true")
        .map((b) => Number(b.dataset.person));
      if (!who.length) return;
      distribute(cents, who.map(() => 1), r).forEach((part, i) => { items[who[i]] += part; });
    });
    const tips = distribute(Math.max(0, PAID - subtotal), items);
    demo.querySelectorAll("[data-total]").forEach((el) => {
      const p = Number(el.dataset.total);
      el.textContent = money(items[p] + tips[p]);
    });
  };
  demo?.addEventListener("click", (e) => {
    const b = e.target.closest(".pchip");
    if (!b) return;
    b.setAttribute("aria-pressed", String(b.getAttribute("aria-pressed") !== "true"));
    renderDemo();
  });

  const apply = (next) => {
    lang = LOCALES[next] ? next : "en";
    const d = lang === "nl" ? nl : (dict[lang] || {});
    document.documentElement.lang = lang;
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const v = d[el.dataset.i18n] ?? nl[el.dataset.i18n];
      if (v != null) el.textContent = v;
    });
    document.querySelectorAll("[data-i18n-html]").forEach((el) => {
      const v = d[el.dataset.i18nHtml] ?? nl[el.dataset.i18nHtml];
      if (v != null) el.innerHTML = v;
    });
    document.querySelectorAll("[data-i18n-attr]").forEach((el) => {
      const [attr, key] = el.dataset.i18nAttr.split(":");
      const v = d[key] ?? nl[key];
      if (v != null) el.setAttribute(attr, v);
    });
    document.querySelectorAll("[data-money]").forEach((el) => {
      const plus = el.textContent.trim().startsWith("+") ? "+" : "";
      el.textContent = plus + money(Number(el.dataset.money));
    });
    document.querySelectorAll(".lang button").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.lang === lang)));
    renderDemo();
  };

  // ---------- cookiebanner ----------
  const banner = document.querySelector(".cookie");
  const showBanner = () => { if (banner) banner.hidden = false; };
  document.querySelectorAll("[data-cookie]").forEach((b) => b.addEventListener("click", () => {
    store("localStorage", "splitr.cookies", b.dataset.cookie);
    banner.hidden = true;
  }));
  document.querySelectorAll("[data-cookie-open]").forEach((b) => b.addEventListener("click", showBanner));
  if (!store("localStorage", "splitr.cookies")) showBanner();

  // ---------- navigatie ----------
  const nav = document.querySelector(".nav");
  const onScroll = () => nav?.classList.toggle("is-stuck", window.scrollY > 8);
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  // ---------- onthullen bij scrollen ----------
  if ("IntersectionObserver" in window && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
    document.documentElement.classList.add("js-reveal");
    const io = new IntersectionObserver((entries) => {
      entries.forEach((e) => {
        if (!e.isIntersecting) return;
        const siblings = [...e.target.parentElement.children].filter((c) => c.hasAttribute("data-reveal"));
        e.target.style.transitionDelay = `${(siblings.indexOf(e.target) % 3) * 80}ms`;
        e.target.classList.add("is-in");
        io.unobserve(e.target);
      });
    }, { rootMargin: "0px 0px -8% 0px" });
    document.querySelectorAll("[data-reveal]").forEach((el) => io.observe(el));
  }

  // ---------- taal: elk bezoek opent in de taal van het toestel ----------
  document.querySelectorAll(".lang button").forEach((b) => b.addEventListener("click", () => {
    store("sessionStorage", "splitr.lang", b.dataset.lang); // geldt alleen voor dit bezoek
    apply(b.dataset.lang);
  }));
  document.querySelectorAll("[data-year]").forEach((el) => { el.textContent = String(new Date().getFullYear()); });
  apply(store("sessionStorage", "splitr.lang") || deviceLang());
})();
