(() => {
  const DomTweaker = {
    rules: [],
    observer: null,

    addRule(rule) {
      this.rules.push(rule);
      this.applyRuleToRoot(rule, document);
      return this;
    },

    applyRuleToRoot(rule, root) {
      if (!rule || !rule.selector) return;
      const targets = [];
      if (root instanceof Element && root.matches(rule.selector)) {
        targets.push(root);
      }
      if (root.querySelectorAll) {
        targets.push(...root.querySelectorAll(rule.selector));
      }

      for (const el of targets) {
        if (rule.remove) {
          el.remove();
          continue;
        }
        if (typeof rule.text === 'string') {
          el.textContent = rule.text;
        }
        if (typeof rule.html === 'string') {
          el.innerHTML = rule.html;
        }
        if (rule.attrs && typeof rule.attrs === 'object') {
          for (const [k, v] of Object.entries(rule.attrs)) {
            if (v === null || v === false) el.removeAttribute(k);
            else el.setAttribute(k, String(v));
          }
        }
        if (Array.isArray(rule.addClass)) {
          el.classList.add(...rule.addClass);
        }
        if (Array.isArray(rule.removeClass)) {
          el.classList.remove(...rule.removeClass);
        }
        if (rule.style && typeof rule.style === 'object') {
          for (const [prop, val] of Object.entries(rule.style)) {
            el.style.setProperty(prop, String(val));
          }
        }
        if (typeof rule.transform === 'function') {
          rule.transform(el);
        }
      }
    },

    runAll(root = document) {
      for (const rule of this.rules) {
        this.applyRuleToRoot(rule, root);
      }
    },

    watch() {
      if (this.observer) return this;
      this.observer = new MutationObserver((mutations) => {
        for (const m of mutations) {
          for (const node of m.addedNodes) {
            if (node.nodeType === Node.ELEMENT_NODE) {
              this.runAll(node);
            }
          }
        }
      });
      this.observer.observe(document.documentElement || document.body, {
        childList: true,
        subtree: true
      });
      return this;
    }
  };

  window.DomTweaker = DomTweaker;

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', () => {
      DomTweaker.runAll(document);
      DomTweaker.watch();
    }, { once: true });
  } else {
    DomTweaker.runAll(document);
    DomTweaker.watch();
  }
})();
