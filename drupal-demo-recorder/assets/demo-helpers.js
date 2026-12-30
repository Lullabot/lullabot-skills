/**
 * Title screens and callouts for demo recordings.
 *
 * Inject it with page.addInitScript({ path }) before the first goto, next to
 * input-overlay.js. Draw title screens and callouts from the top frame;
 * __demoTightRect() also works on elements inside iframes. It adds:
 *
 * - window.__demoScreen({ step, title, text }) and window.__demoScreenHide():
 *   a full-screen section title. Save the same object in sessionStorage
 *   ('demoScreen') before navigating, and the title shows as the next page
 *   loads, so the page never flashes before its title.
 * - window.__demoTightRect(el): the rectangle around what an element draws
 *   (its text, form controls, images, and descendants with a background or
 *   border), rather than its full box, which often runs far past its content.
 *   Its position is in the top frame's viewport.
 * - window.__demoCallout(rect, label) and window.__demoCalloutHide(): a box
 *   around rect, its border drawn inside the padding so it stays centered,
 *   with the label in the first spot beside, above, below or left of it that
 *   covers no link, button or field.
 *
 * Colors: Lullabot's slide deck colors by default. Set window.__demoTheme =
 * { background, accent, muted } in an earlier init script for a project's
 * branding; muted is the subtitle's color.
 */
(() => {
  // Lullabot's slide deck title pages: near-black, the brand red, and a
  // gray-blue subtitle (grayscale 1000, primary 800 and primary-dark 500 in
  // lullabot.com's theme). The red is 5:1 on the background, AAA for large text.
  const theme = () => ({ background: '#01070b', accent: '#f81e00', muted: '#aebec9', ...(window.__demoTheme || {}) });
  const font = 'system-ui,-apple-system,"Segoe UI",sans-serif';

  window.__demoScreen = data => {
    const { background, accent, muted } = theme();
    let el = document.getElementById('demo-title-screen');
    if (!el) {
      el = document.createElement('div');
      el.id = 'demo-title-screen';
      el.style.cssText = `position:fixed;inset:0;z-index:2147483646;background:${background};color:#fff;display:flex;flex-direction:column;justify-content:center;align-items:flex-start;padding:0 12vw;font-family:${font};transition:opacity .6s ease;`;
      document.documentElement.appendChild(el);
    }
    el.replaceChildren();
    const add = (text, css) => {
      const div = document.createElement('div');
      div.textContent = text;
      div.style.cssText = css;
      el.appendChild(div);
    };
    if (data.step) add(data.step, `font-size:30px;font-weight:600;letter-spacing:.08em;text-transform:uppercase;color:${accent};margin-bottom:28px`);
    add(data.title, 'font-size:76px;font-weight:700;line-height:1.1;max-width:1400px');
    add('', `width:120px;height:8px;background:${accent};margin:40px 0`);
    if (data.text) add(data.text, `font-size:38px;line-height:1.4;max-width:1300px;color:${muted}`);
  };

  window.__demoScreenHide = () => {
    sessionStorage.removeItem('demoScreen');
    const el = document.getElementById('demo-title-screen');
    if (el) {
      el.style.opacity = '0';
      setTimeout(() => el.remove(), 700);
    }
  };

  let data = null;
  try {
    data = JSON.parse(sessionStorage.getItem('demoScreen') || 'null');
  } catch (e) {
    data = null;
  }
  // Init scripts can run before the page's <html> element exists.
  if (data && window.top === window) {
    if (document.documentElement) window.__demoScreen(data);
    else new MutationObserver((m, obs) => {
      if (document.documentElement) {
        obs.disconnect();
        window.__demoScreen(data);
      }
    }).observe(document, { childList: true });
  }

  const hasBackground = cs => cs.backgroundColor !== 'rgba(0, 0, 0, 0)' && cs.backgroundColor !== 'transparent';
  const hasBorder = cs => ['Top', 'Right', 'Bottom', 'Left'].some(s => parseFloat(cs[`border${s}Width`]) > 0 && cs[`border${s}Style`] !== 'none');
  const CONTROL = /^(INPUT|SELECT|TEXTAREA|BUTTON|IMG|SVG|VIDEO|CANVAS)$/i;

  // Moves a rectangle from this frame's viewport to the top frame's.
  const toTop = rect => {
    let { x, y } = rect;
    try {
      for (let w = window; w !== window.top && w.frameElement; w = w.parent) {
        const frame = w.frameElement;
        const r = frame.getBoundingClientRect();
        x += r.left + frame.clientLeft;
        y += r.top + frame.clientTop;
      }
    } catch (e) { /* cross-origin ancestor: best effort */ }
    return { ...rect, x, y };
  };

  window.__demoTightRect = el => {
    const outer = el.getBoundingClientRect();
    if (!outer.width && !outer.height && !el.checkVisibility()) throw new Error('__demoTightRect: the element is hidden');
    const whole = toTop({ x: outer.left, y: outer.top, width: outer.width, height: outer.height });
    const cs = getComputedStyle(el);
    // An element that draws its own box, such as a button, a message or a
    // fieldset, is boxed whole.
    if (CONTROL.test(el.tagName) || hasBackground(cs) || hasBorder(cs)) return whole;
    const boxes = [];
    // Visually hidden text is usually clipped to a 1px box.
    const visible = r => r.width > 1 && r.height > 1;
    const range = document.createRange();
    const walk = node => {
      if (node.nodeType === 3) {
        if (!node.textContent.trim()) return;
        range.selectNodeContents(node);
        for (const r of range.getClientRects()) if (visible(r)) boxes.push(r);
        return;
      }
      if (node.nodeType !== 1) return;
      const style = getComputedStyle(node);
      const r = node.getBoundingClientRect();
      // Skips a closed <details>' contents. An element with display: contents
      // has no box of its own, so checkVisibility() calls it hidden.
      if (style.display !== 'contents' && !node.checkVisibility()) return;
      // Themes often hide real checkboxes and radios and draw their own in
      // the same place.
      if (node.tagName === 'INPUT' && /^(checkbox|radio)$/.test(node.type) && visible(r)) {
        boxes.push(r);
        return;
      }
      if (style.visibility === 'hidden' || style.opacity === '0') return;
      // A wrapper can have no height and still show its content, such as
      // floated children.
      if (!visible(r) && style.display !== 'contents' && style.overflow !== 'visible') return;
      if (CONTROL.test(node.tagName)) {
        if (visible(r)) boxes.push(r);
        return;
      }
      if (visible(r) && (hasBackground(style) || hasBorder(style))) boxes.push(r);
      for (const child of node.childNodes) walk(child);
    };
    for (const child of el.childNodes) walk(child);
    if (!boxes.length) return whole;
    // Not clipped to the element: themes can pull a radio or checkbox
    // outside its form item with a negative margin.
    const x1 = Math.min(...boxes.map(r => r.left));
    const y1 = Math.min(...boxes.map(r => r.top));
    const x2 = Math.max(...boxes.map(r => r.right));
    const y2 = Math.max(...boxes.map(r => r.bottom));
    return toTop({ x: x1, y: y1, width: x2 - x1, height: y2 - y1 });
  };

  window.__demoCallout = (rect, label) => {
    window.__demoCalloutHide(0);
    const { background, accent } = theme();
    const pad = 8;
    const box = document.createElement('div');
    box.id = 'demo-callout';
    // border-box: the border is inside the padding, so it sits evenly around
    // the rectangle instead of running long on the right and bottom.
    box.style.cssText = `box-sizing:border-box;position:fixed;left:${rect.x - pad}px;top:${rect.y - pad}px;width:${rect.width + pad * 2}px;height:${rect.height + pad * 2}px;border:4px solid ${background};border-radius:10px;box-shadow:0 0 0 3px ${accent};z-index:2147483645;pointer-events:none;opacity:0;transition:opacity .4s ease;`;
    // On <html>, since a transform on <body> would shift a fixed box.
    document.documentElement.appendChild(box);
    if (label) {
      const tag = document.createElement('div');
      tag.textContent = label;
      tag.style.cssText = `position:absolute;left:-4px;bottom:calc(100% + 14px);white-space:nowrap;background:${background};color:#fff;font:600 22px/1.2 ${font};padding:10px 16px;border-radius:8px;`;
      box.appendChild(tag);
      // The first spot, beside, above, below or left of the box, that stays on
      // screen and covers no control, such as a button next to the subject.
      const gap = 18;
      const w = tag.getBoundingClientRect().width;
      const h = tag.getBoundingClientRect().height;
      const bx = rect.x - pad, by = rect.y - pad, bw = rect.width + pad * 2, bh = rect.height + pad * 2;
      const spots = [
        [bx + bw + gap, by + bh / 2 - h / 2],
        [bx, by - gap - h],
        [bx, by + bh + gap],
        [bx - gap - w, by + bh / 2 - h / 2],
      ];
      const hits = (a, b) => a.x < b.right && a.x + a.w > b.left && a.y < b.bottom && a.y + a.h > b.top;
      const inside = r => r.left >= bx && r.right <= bx + bw && r.top >= by && r.bottom <= by + bh;
      const controls = [...document.querySelectorAll('a, button, input, select, textarea, summary, [role="button"], [contenteditable="true"]')]
        .filter(el => el.checkVisibility({ visibilityProperty: true }))
        .map(el => el.getBoundingClientRect())
        .filter(r => r.width && r.height && !inside(r));
      const fits = ([x, y]) => x >= 8 && y >= 8 && x + w <= window.innerWidth - 8 && y + h <= window.innerHeight - 8
        && !controls.some(r => hits({ x, y, w, h }, r));
      // When no spot fits, above the box, moved back on screen even if that
      // covers part of the subject.
      const clamp = (v, max) => Math.max(8, Math.min(v, max - 8));
      const [x, y] = spots.find(fits)
        || [clamp(bx, window.innerWidth - w), clamp(by - gap - h, window.innerHeight - h)];
      tag.style.left = `${x - bx - 4}px`;
      tag.style.top = `${y - by - 4}px`;
      tag.style.bottom = '';
    }
    requestAnimationFrame(() => { box.style.opacity = '1'; });
  };

  window.__demoCalloutHide = (ms = 450) => {
    const el = document.getElementById('demo-callout');
    if (!el) return;
    if (!ms) return el.remove();
    el.style.opacity = '0';
    setTimeout(() => el.remove(), ms);
  };
})();
