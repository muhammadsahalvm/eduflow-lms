// Self-heal for browsers that installed the pre-fix React service worker.
// That worker used the SPA fallback for /mobile/ and served the React shell.
(function () {
  var key = 'eduflow-mobile-sw-retry';
  var retried = false;
  try {
    retried = sessionStorage.getItem(key) === '1';
  } catch (_) {}

  if (!location.pathname.startsWith('/mobile/')) {
    try {
      sessionStorage.removeItem(key);
    } catch (_) {}
    return;
  }

  if (retried) return;

  var reload = function () {
    try {
      sessionStorage.setItem(key, '1');
    } catch (_) {}
    location.reload();
  };

  if (navigator.serviceWorker && navigator.serviceWorker.getRegistrations) {
    navigator.serviceWorker
      .getRegistrations()
      .then(function (registrations) {
        return Promise.all(
          registrations.map(function (registration) {
            return registration.unregister();
          })
        );
      })
      .catch(function () {})
      .then(reload);
  } else {
    reload();
  }
})();
