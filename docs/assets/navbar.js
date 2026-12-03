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
    function closeMenu() {
      moreWrap.classList.remove('is-open');
      moreBtn.setAttribute('aria-expanded', 'false');
    }

    moreBtn.addEventListener('click', function (e) {
      e.preventDefault();
      e.stopPropagation();
      var open = moreWrap.classList.toggle('is-open');
      moreBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    });

    document.addEventListener('click', function (e) {
      if (!moreWrap.contains(e.target)) closeMenu();
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') closeMenu();
    });
  }
})();
