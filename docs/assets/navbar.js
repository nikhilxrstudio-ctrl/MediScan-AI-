(function () {
  var navbar = document.querySelector('.navbar');
  if (navbar) {
    function syncFloatingNavbar() {
      navbar.classList.toggle('is-scrolled', window.scrollY > 18);
    }
    syncFloatingNavbar();
    window.addEventListener('scroll', syncFloatingNavbar, { passive: true });
  }

  var moreWrap = document.querySelector('.nav-more-wrap');
  var moreBtn = document.querySelector('.nav-more-btn');
  if (moreWrap && moreBtn) {
    var closeTimer = null;

    function isDesktop() {
      return window.innerWidth > 720;
    }

    function openMenu() {
      if (closeTimer) {
        window.clearTimeout(closeTimer);
        closeTimer = null;
      }
      moreWrap.classList.add('is-open');
      moreBtn.setAttribute('aria-expanded', 'true');
    }

    function closeMenu() {
      if (closeTimer) {
        window.clearTimeout(closeTimer);
        closeTimer = null;
      }
      moreWrap.classList.remove('is-open');
      moreBtn.setAttribute('aria-expanded', 'false');
    }

    function scheduleClose() {
      if (!isDesktop()) return;
      if (closeTimer) window.clearTimeout(closeTimer);
      closeTimer = window.setTimeout(closeMenu, 180);
    }

    var dropdownHead = moreWrap.querySelector('.nav-dropdown-head');
    if (dropdownHead && !dropdownHead.querySelector('.nav-sheet-close')) {
      var closeBtn = document.createElement('button');
      closeBtn.type = 'button';
      closeBtn.className = 'nav-sheet-close';
      closeBtn.setAttribute('aria-label', 'Close menu');
      closeBtn.innerHTML = '&times;';
      dropdownHead.appendChild(closeBtn);
      closeBtn.addEventListener('click', function (e) {
        e.preventDefault();
        e.stopPropagation();
        closeMenu();
      });
    }

    moreWrap.addEventListener('mouseenter', function () {
      if (isDesktop()) openMenu();
    });
    moreWrap.addEventListener('mouseleave', scheduleClose);

    moreBtn.addEventListener('click', function (e) {
      e.preventDefault();
      e.stopPropagation();
      if (moreWrap.classList.contains('is-open')) closeMenu();
      else openMenu();
    });

    var links = moreWrap.querySelectorAll('.nav-dropdown a');
    for (var i = 0; i < links.length; i++) {
      links[i].addEventListener('click', closeMenu);
    }

    document.addEventListener('click', function (e) {
      if (!moreWrap.contains(e.target) || e.target === moreWrap) closeMenu();
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') closeMenu();
    });
  }

  var scrollTopBtn = document.querySelector('.scroll-top-btn');
  if (!scrollTopBtn && document.body) {
    scrollTopBtn = document.createElement('button');
    scrollTopBtn.type = 'button';
    scrollTopBtn.className = 'scroll-top-btn';
    scrollTopBtn.setAttribute('aria-label', 'Back to top');
    scrollTopBtn.setAttribute('title', 'Back to top');
    scrollTopBtn.innerHTML =
      '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
      '<line x1="12" y1="19" x2="12" y2="5" />' +
      '<polyline points="5 12 12 5 19 12" />' +
      '</svg>';
    document.body.appendChild(scrollTopBtn);
  }
  if (scrollTopBtn) {
    function syncScrollTopBtn() {
      scrollTopBtn.classList.toggle('is-visible', window.scrollY > 420);
    }
    syncScrollTopBtn();
    window.addEventListener('scroll', syncScrollTopBtn, { passive: true });
    scrollTopBtn.addEventListener('click', function () {
      window.scrollTo({ top: 0, behavior: 'smooth' });
    });
  }
})();
