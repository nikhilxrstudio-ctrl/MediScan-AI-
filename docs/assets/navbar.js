(function () {
  var navbar = document.querySelector('.navbar');
  if (!navbar) return;

  function syncFloatingNavbar() {
    navbar.classList.toggle('is-scrolled', window.scrollY > 18);
  }

  syncFloatingNavbar();
  window.addEventListener('scroll', syncFloatingNavbar, { passive: true });
})();
