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
      if (closeTimer) window.clearTimeout(closeTimer);
      closeTimer = window.setTimeout(closeMenu, 180);
    }

    moreWrap.addEventListener('mouseenter', openMenu);
    moreWrap.addEventListener('mouseleave', scheduleClose);

    moreBtn.addEventListener('click', function (e) {
      e.preventDefault();
      e.stopPropagation();
      if (moreWrap.classList.contains('is-open')) closeMenu();
      else openMenu();
    });

    document.addEventListener('click', function (e) {
      if (!moreWrap.contains(e.target)) closeMenu();
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') closeMenu();
    });
  }
})();
