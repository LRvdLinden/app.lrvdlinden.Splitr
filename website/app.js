/* Splitr-website: taalkeuze (nl/fr/en), de verdeel-demo, tabs en afvinken. */
(() => {
  const T = {
    fr: {
      skip: "Aller au contenu", navLabel: "Menu principal", navHow: "Comment ça marche", navFaq: "Questions", navSupport: "Assistance", langLabel: "Langue",
      heroTitle: "L’addition, partagée équitablement.",
      heroLead: "Scannez le ticket, indiquez qui a pris quoi, partagez le message.", widgetFrom: "De 2 personnes",
      heroCta: "Comment ça marche", soon: "Bientôt sur l’App Store",
      heroMeta: "Pour iPhone, iPad et Apple Watch. Gratuit, sans compte.",
      demoTitle: "Qui a pris quoi ?", demoHint: "Touchez pour essayer", demoMe: "Vous",
      demoTip: "Payé 73,25 €, pourboire de 7,50 € au prorata",
      momentsTitle: "Du ticket au remboursement", tab1: "Ajouter le ticket", tab2: "Partager", tab3: "Suivre",
      p1Title: "Scan, photo ou PDF", p1Text: "Un ticket papier se scanne, un ticket en ligne s’ouvre en photo ou en PDF. Splitr lit chaque ligne sur votre téléphone.",
      p1Tag: "7 lignes reconnues",
      p2Title: "Un message pour le groupe", p2Text: "Collez votre propre lien Tikkie ou de paiement. Splitr ajoute les montants, prêt pour WhatsApp.",
      p2Bubble: "Trattoria Bella, ven. 4 déc.\nLéon 23,40 €, Sanne 18,10 €, Mark 31,75 €\nTotal 73,25 € dont 7,50 € de pourboire.\nSanne et Mark : pouvez-vous payer votre part via ce lien ? Merci !\ntikkie.me/pay/exemple",
      p2Copy: "Copier le message", p2Tikkie: "Ouvrir Tikkie",
      p3Title: "Qui a déjà payé ?", p3Text: "Cochez qui a payé, sur votre iPhone ou votre Apple Watch. Si quelqu’un oublie, vous recevez un rappel.",
      p3Open: "Encore à recevoir", p3Mark: "Marquer Sanne comme payée", p3MarkM: "Marquer Mark comme payé",
      compareTitle: "Sanne n’a pris qu’une salade", beforeLabel: "Sur une serviette", afterLabel: "Avec Splitr",
      beforeText: "73,25 € divisé par trois. Tout le monde paie pareil, même qui a peu pris.",
      afterText: "Sanne paie sa salade, sa part du pain et de l’eau et une juste part du pourboire. Au centime près.",
      factsTitle: "Petit, rapide et à vous",
      f1: "Sans compte", f1t: "Tout dans votre iCloud.",
      f2: "Sur votre téléphone", f2t: "Le ticket reste chez vous.",
      f3: "Gratuit", f3t: "Sans abonnement ni pub.",
      f4: "Trois langues", f4t: "Néerlandais, français, anglais.",
      f5: "Apple Watch", f5t: "Cochez depuis votre poignet.",
      f6: "Widget", f6t: "Qui doit encore payer ?",
      platTitle: "Sur quels appareils", platIphone: "iOS 17 ou plus récent", platIpad: "iPadOS 17 ou plus récent", platWatch: "watchOS 10 ou plus récent",
      platShareH: "Partager vers Splitr", platShare: "Tickets depuis Mail, Safari et Fichiers",
      faqTitle: "Questions",
      q1: "Splitr crée-t-il des Tikkies ?", a1: "Non. Vous créez votre Tikkie et collez le lien dans Splitr.", faqMore: "Plus de questions sur la page d’assistance",
      q2: "Où va mon ticket ?", a2: "Sur votre appareil et dans votre propre iCloud. Splitr n’a pas de serveur et ne voit jamais vos tickets.",
      q3: "Ça marche en Belgique ?", a3: "Oui, en néerlandais et en français.",
      q5: "Sur quels appareils fonctionne Splitr ?", a5: "iPhone, iPad et Apple Watch.",
      q4: "Quand Splitr sort-il ?", a4: "Bientôt. L’app est en cours de vérification chez Apple.",
      closeTitle: "Prochain resto ? Splitr calcule.",
      colophon: "Splitr est une app de <a href=\"https://lrvdlinden.app\">LRvdLinden</a>, faite aux Pays-Bas pour les Pays-Bas et la Belgique. Lisez la <a href=\"privacy/\">politique de confidentialité</a> ou consultez l’<a href=\"support/\">assistance</a>. Tikkie est une marque d’ABN AMRO ; Splitr n’y est pas lié.",
      pvTitle: "Politique de confidentialité", pvDate: "Dernière mise à jour le 5 décembre 2026",
      pvIntro: "Splitr est une app de LRvdLinden. Splitr ne collecte aucune donnée personnelle : pas de compte, pas de serveur propre, pas d’analyse et pas de publicité.",
      pvH1: "Vos tickets", pvP1: "Splitr lit le texte d’un ticket sur votre propre appareil, avec la reconnaissance de texte d’Apple. Les photos, scans et PDF ne sont envoyés nulle part.",
      pvH2: "iCloud", pvP2: "Vos tickets, les noms saisis et qui a payé sont conservés dans l’iCloud privé de votre propre compte Apple, pour les retrouver sur votre iPhone, iPad et Apple Watch. LRvdLinden n’y a pas accès. Si vous désactivez iCloud pour Splitr, tout reste uniquement sur votre appareil.",
      pvH3: "Appareil photo, Face ID et notifications", pvP3: "Splitr n’utilise l’appareil photo que lorsque vous scannez un ticket. Face ID est facultatif et géré par iOS ; Splitr ne voit aucune donnée faciale. Les rappels sont des notifications sur votre appareil et ne sont pas envoyés à d’autres.",
      pvH4: "Partage et Tikkie", pvP4: "Vous envoyez vous-même le message au groupe, via l’app de votre choix. Splitr ne se connecte ni à Tikkie ni à votre banque ; vous collez vous-même un lien de paiement.",
      pvH5: "Ce site web", pvP5: "Ce site n’utilise ni cookies, ni analyse, ni services tiers. Les polices sont aussi hébergées sur notre propre serveur.",
      pvH6: "Questions", pvP6: "Des questions sur la confidentialité ? Consultez l’<a href=\"../support/\">assistance</a>.",
      spTitle: "Assistance", spIntro: "De l’aide pour Splitr. Votre question n’y est pas ? Contactez-nous.",
      sq1: "Comment ajouter un ticket en ligne ?", sa1: "Choisissez Nouveau ticket puis Fichier ou PDF, ou Depuis Photos pour une capture d’écran. Depuis Mail ou Safari aussi : touchez Partager et choisissez Splitr.",
      sq2: "Le ticket est mal lu", sa2: "Posez le ticket à plat sous une bonne lumière et scannez-le à nouveau. Corrigez les lignes dans Vérifier les lignes ; vous pouvez aussi en ajouter ou en supprimer.",
      sq3: "Comment utiliser Tikkie ?", sa3: "Créez une demande de paiement dans Tikkie et copiez le lien. Collez-le dans Lien de paiement dans Splitr ; il apparaît alors dans le message du groupe.",
      sq4: "Mes tickets ne sont pas sur mes autres appareils", sa4: "Vérifiez que chaque appareil utilise le même compte Apple et qu’iCloud est activé. La synchronisation peut prendre quelques minutes.",
      sq5: "Je ne reçois pas de rappels", sa5: "Autorisez les notifications pour Splitr dans les Réglages de votre iPhone et choisissez quand être rappelé pour le ticket.",
      spContactH: "Contact", spContact: "Contactez-nous via <a href=\"https://lrvdlinden.app\">lrvdlinden.app</a>.",
    },
    en: {
      skip: "Skip to content", navLabel: "Main menu", navHow: "How it works", navFaq: "Questions", navSupport: "Support", langLabel: "Language",
      heroTitle: "The bill, split fairly.",
      heroLead: "Scan the receipt, tap who had what, share the message.", widgetFrom: "From 2 people",
      heroCta: "How it works", soon: "Coming soon to the App Store",
      heroMeta: "For iPhone, iPad and Apple Watch. Free, no account.",
      demoTitle: "Who had what?", demoHint: "Tap to try", demoMe: "You",
      demoTip: "Paid €73.25, €7.50 tip in proportion",
      momentsTitle: "From receipt to paid back", tab1: "Add the receipt", tab2: "Share", tab3: "Keep track",
      p1Title: "Scan, photo or PDF", p1Text: "Scan a paper receipt, or open an online receipt as a photo or PDF. Splitr reads every line on your phone itself.",
      p1Tag: "7 lines found",
      p2Title: "One message for the group", p2Text: "Paste your own Tikkie or payment link. Splitr adds the amounts, ready for WhatsApp.",
      p2Bubble: "Trattoria Bella, Fri 4 Dec\nLéon €23.40, Sanne €18.10, Mark €31.75\nTotal €73.25 incl. €7.50 tip.\nSanne and Mark: could you pay your share via this link? Thanks!\ntikkie.me/pay/example",
      p2Copy: "Copy message", p2Tikkie: "Open Tikkie",
      p3Title: "Who has paid?", p3Text: "Tick off who has paid, on your iPhone or Apple Watch. If someone forgets, you get a reminder.",
      p3Open: "Still to receive", p3Mark: "Mark Sanne as paid", p3MarkM: "Mark Mark as paid",
      compareTitle: "Sanne only had a salad", beforeLabel: "On a napkin", afterLabel: "With Splitr",
      beforeText: "€73.25 divided by three. Everyone pays the same, even whoever had little.",
      afterText: "Sanne pays for her salad, her share of the bread and water and a fair piece of the tip. Down to the cent.",
      factsTitle: "Small, quick and yours",
      f1: "No account", f1t: "All in your own iCloud.",
      f2: "On your phone", f2t: "The receipt stays with you.",
      f3: "Free", f3t: "No subscription, no ads.",
      f4: "Three languages", f4t: "Dutch, French, English.",
      f5: "Apple Watch", f5t: "Tick off from your wrist.",
      f6: "Widget", f6t: "Who still has to pay?",
      platTitle: "Where it works", platIphone: "iOS 17 or later", platIpad: "iPadOS 17 or later", platWatch: "watchOS 10 or later",
      platShareH: "Share to Splitr", platShare: "Receipts from Mail, Safari and Files",
      faqTitle: "Questions",
      q1: "Does Splitr create Tikkies?", a1: "No. You create your Tikkie and paste the link into Splitr.", faqMore: "More questions on the support page",
      q2: "Where does my receipt go?", a2: "On your device and in your own iCloud. Splitr has no server and never sees your receipts.",
      q3: "Does it work in Belgium?", a3: "Yes, in Dutch and French.",
      q5: "Which devices does Splitr run on?", a5: "iPhone, iPad and Apple Watch.",
      q4: "When is Splitr coming out?", a4: "Soon. The app is now with Apple for review.",
      closeTitle: "Next dinner? Splitr does the maths.",
      colophon: "Splitr is an app by <a href=\"https://lrvdlinden.app\">LRvdLinden</a>, made in the Netherlands for the Netherlands and Belgium. Read the <a href=\"privacy/\">privacy policy</a> or visit <a href=\"support/\">support</a>. Tikkie is a trademark of ABN AMRO; Splitr is not affiliated with it.",
      pvTitle: "Privacy policy", pvDate: "Last updated on 5 December 2026",
      pvIntro: "Splitr is an app by LRvdLinden. Splitr collects no personal data: no account, no server of its own, no analytics and no ads.",
      pvH1: "Your receipts", pvP1: "Splitr reads the text of a receipt on your own device, using Apple’s text recognition. Photos, scans and PDFs are not sent anywhere.",
      pvH2: "iCloud", pvP2: "Your receipts, the names you enter and who has paid are kept in the private iCloud of your own Apple account, so they are on your iPhone, iPad and Apple Watch. LRvdLinden cannot access them. If you turn off iCloud for Splitr, everything stays on your device only.",
      pvH3: "Camera, Face ID and notifications", pvP3: "Splitr only uses the camera when you scan a receipt. Face ID is optional and handled by iOS itself; Splitr sees no face data. Reminders are notifications on your own device and are not sent to others.",
      pvH4: "Sharing and Tikkie", pvP4: "You send the group message yourself, through the app you choose. Splitr does not connect to Tikkie or your bank; you paste a payment link yourself.",
      pvH5: "This website", pvP5: "This website uses no cookies, no analytics and no third-party services. The fonts are hosted on our own server too.",
      pvH6: "Questions", pvP6: "Questions about privacy? Visit <a href=\"../support/\">support</a>.",
      spTitle: "Support", spIntro: "Help with Splitr. Is your question not here? Get in touch.",
      sq1: "How do I add an online receipt?", sa1: "Choose New receipt, then File or PDF, or From Photos for a screenshot. From Mail or Safari too: tap Share and choose Splitr.",
      sq2: "The receipt is not read correctly", sa2: "Lay the receipt flat in good light and scan it again. Fix lines under Check the lines; you can also add or delete lines.",
      sq3: "How do I use Tikkie?", sa3: "Create a payment request in Tikkie and copy the link. Paste it under Payment link in Splitr; it then appears in the group message.",
      sq4: "My receipts are not on my other devices", sa4: "Check that every device uses the same Apple account and that iCloud is on. Syncing can take a few minutes.",
      sq5: "I get no reminders", sa5: "Allow notifications for Splitr in your iPhone’s Settings and choose when to be reminded on the receipt.",
      spContactH: "Contact", spContact: "Get in touch via <a href=\"https://lrvdlinden.app\">lrvdlinden.app</a>.",
    },
  };

  // Nederlands staat in de HTML zelf: bewaar het als bron.
  const nl = {};
  document.querySelectorAll("[data-i18n]").forEach((el) => { nl[el.dataset.i18n] = el.textContent; });
  document.querySelectorAll("[data-i18n-html]").forEach((el) => { nl[el.dataset.i18nHtml] = el.innerHTML; });
  document.querySelectorAll("[data-i18n-attr]").forEach((el) => {
    const [attr, key] = el.dataset.i18nAttr.split(":");
    nl[key] = nl[key] || el.getAttribute(attr);
  });
  T.nl = nl;

  const locales = { nl: "nl-NL", fr: "fr-BE", en: "en-GB" };
  let lang = "nl";

  const applyLang = (next) => {
    lang = T[next] ? next : "nl";
    const dict = T[lang];
    document.documentElement.lang = lang;
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const v = dict[el.dataset.i18n] ?? nl[el.dataset.i18n];
      if (v != null) el.textContent = v;
    });
    document.querySelectorAll("[data-i18n-html]").forEach((el) => {
      const v = dict[el.dataset.i18nHtml] ?? nl[el.dataset.i18nHtml];
      if (v != null) el.innerHTML = v;
    });
    document.querySelectorAll("[data-i18n-attr]").forEach((el) => {
      const [attr, key] = el.dataset.i18nAttr.split(":");
      const v = dict[key] ?? nl[key];
      if (v != null) el.setAttribute(attr, v);
    });
    document.querySelectorAll(".lang button").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.lang === lang)));
    try { localStorage.setItem("splitr.lang", lang); } catch (e) { /* privé-modus */ }
    renderDemo();
    renderTrack();
    document.querySelectorAll("[data-cents].num, .num[data-cents]").forEach((el) => {
      if (el.tagName !== "BUTTON") el.textContent = euro(Number(el.dataset.cents));
    });
  };

  const euro = (cents) => (cents / 100).toLocaleString(locales[lang], { style: "currency", currency: "EUR" });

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

  const paidTotal = 7325;
  const demo = document.getElementById("demo-items");
  const renderDemo = () => {
    if (!demo) return;
    const rows = [...demo.querySelectorAll("li")];
    const items = [0, 0, 0];
    let subtotal = 0;
    rows.forEach((row, r) => {
      const cents = Number(row.dataset.cents);
      subtotal += cents;
      const who = [...row.querySelectorAll(".chip-p")]
        .filter((b) => b.getAttribute("aria-pressed") === "true")
        .map((b) => Number(b.dataset.person));
      if (!who.length) return;
      distribute(cents, who.map(() => 1), r).forEach((part, i) => { items[who[i]] += part; });
    });
    const tip = Math.max(0, paidTotal - subtotal);
    const tips = distribute(tip, items);
    document.querySelectorAll("[data-total]").forEach((el) => {
      const p = Number(el.dataset.total);
      el.textContent = euro(items[p] + tips[p]);
    });
  };
  demo?.addEventListener("click", (e) => {
    const b = e.target.closest(".chip-p");
    if (!b) return;
    b.setAttribute("aria-pressed", String(b.getAttribute("aria-pressed") !== "true"));
    renderDemo();
  });

  // ---------- afvinken ----------
  const trackSum = document.getElementById("track-sum");
  const renderTrack = () => {
    if (!trackSum) return;
    let open = 0;
    document.querySelectorAll(".paid").forEach((b) => { if (b.getAttribute("aria-pressed") !== "true") open += Number(b.dataset.cents); });
    trackSum.textContent = euro(open);
  };
  document.querySelectorAll(".paid").forEach((b) => b.addEventListener("click", () => {
    b.setAttribute("aria-pressed", String(b.getAttribute("aria-pressed") !== "true"));
    renderTrack();
  }));

  // ---------- tabs ----------
  const tabs = [...document.querySelectorAll('[role="tab"]')];
  const select = (tab) => {
    tabs.forEach((t) => {
      const on = t === tab;
      t.setAttribute("aria-selected", String(on));
      t.tabIndex = on ? 0 : -1;
      document.getElementById(t.getAttribute("aria-controls")).hidden = !on;
    });
  };
  tabs.forEach((t, i) => {
    t.addEventListener("click", () => select(t));
    t.addEventListener("keydown", (e) => {
      const d = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
      if (!d) return;
      e.preventDefault();
      const next = tabs[(i + d + tabs.length) % tabs.length];
      select(next);
      next.focus();
    });
  });

  // ---------- één onthulling: kaarten plakken op hun plek ----------
  const reveal = document.querySelectorAll("[data-reveal]");
  if ("IntersectionObserver" in window && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
    document.documentElement.classList.add("js-reveal");
    const io = new IntersectionObserver((entries) => {
      entries.forEach((e) => { if (e.isIntersecting) { e.target.classList.add("is-in"); io.unobserve(e.target); } });
    }, { rootMargin: "0px 0px -10% 0px" });
    reveal.forEach((el) => io.observe(el));
  }

  // ---------- taal ----------
  document.querySelectorAll(".lang button").forEach((b) => b.addEventListener("click", () => applyLang(b.dataset.lang)));
  let start = "nl";
  try { start = localStorage.getItem("splitr.lang") || ""; } catch (e) { start = ""; }
  if (!start) {
    const nav = (navigator.language || "nl").slice(0, 2);
    start = nav === "fr" ? "fr" : nav === "nl" ? "nl" : "en";
  }
  const year = document.getElementById("year");
  if (year) year.textContent = String(new Date().getFullYear());
  applyLang(start);
})();
