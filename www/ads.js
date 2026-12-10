/* Monster Mayhem 3D — Non-Intrusive Interstitial-Only AdMob Controller */
(function () {
  'use strict';

  const DEFAULT_CONFIG = {
    environment: 'production',
    isTesting: false,
    bannerEnabled: false,
    interstitialPacing: {
      skipFirstTransition: true,
      minTransitionsBetweenAds: 2,
      minCooldownSeconds: 180
    },
    android: {
      appId: 'ca-app-pub-3803404376404349~1199543663',
      interstitialId: 'ca-app-pub-3803404376404349/3717895793'
    }
  };

  let config = DEFAULT_CONFIG;
  let initialized = false;
  let adLoaded = false;
  let isLoading = false;
  let isShowing = false;
  let totalTransitions = 0;
  let transitionsSinceLastAd = 0;
  let lastAdShownAt = 0;

  function getAdMobPlugin() {
    if (!window.Capacitor) return null;
    if (typeof window.Capacitor.isNativePlatform === 'function' && !window.Capacitor.isNativePlatform()) {
      return null;
    }
    return (window.Capacitor.Plugins && window.Capacitor.Plugins.AdMob) || null;
  }

  async function loadConfig() {
    try {
      const resp = await fetch('admob.config.json', { cache: 'no-store' });
      if (resp.ok) {
        const parsed = await resp.json();
        config = Object.assign({}, DEFAULT_CONFIG, parsed);
        config.interstitialPacing = Object.assign(
          {},
          DEFAULT_CONFIG.interstitialPacing,
          parsed.interstitialPacing || {}
        );
        config.android = Object.assign({}, DEFAULT_CONFIG.android, parsed.android || {});
      }
    } catch (_) {
      // Offline or local file:// mode — keep default config
    }
  }

  async function preloadInterstitial() {
    const AdMob = getAdMobPlugin();
    if (!AdMob || !initialized || isLoading || adLoaded) return;
    if (typeof navigator !== 'undefined' && navigator.onLine === false) return;
    isLoading = true;
    try {
      await AdMob.prepareInterstitial({
        adId: config.android.interstitialId,
        isTesting: Boolean(config.isTesting)
      });
      adLoaded = true;
    } catch (_) {
      adLoaded = false;
    } finally {
      isLoading = false;
    }
  }

  async function init() {
    await loadConfig();
    const AdMob = getAdMobPlugin();
    if (!AdMob) return;
    try {
      await AdMob.initialize({
        initializeForTesting: Boolean(config.isTesting)
      });
      initialized = true;
      // Interstitial-only: never show banner ads
      preloadInterstitial();
    } catch (_) {
      initialized = false;
    }
  }

  function shouldShowInterstitial() {
    if (!initialized || !adLoaded || isShowing) return false;
    if (typeof navigator !== 'undefined' && navigator.onLine === false) return false;
    const pacing = config.interstitialPacing || DEFAULT_CONFIG.interstitialPacing;
    if (pacing.skipFirstTransition && totalTransitions <= 1) return false;
    if (transitionsSinceLastAd < (pacing.minTransitionsBetweenAds || 2)) return false;
    const now = Date.now();
    if (lastAdShownAt > 0 && (now - lastAdShownAt) < (pacing.minCooldownSeconds || 180) * 1000) {
      return false;
    }
    return true;
  }

  function runTransition(onContinue) {
    const done = typeof onContinue === 'function' ? onContinue : function () {};
    totalTransitions += 1;
    transitionsSinceLastAd += 1;

    const AdMob = getAdMobPlugin();
    if (!AdMob || !shouldShowInterstitial()) {
      if (initialized && !adLoaded) preloadInterstitial();
      done();
      return;
    }

    isShowing = true;
    adLoaded = false;
    let finished = false;

    const finish = function () {
      if (finished) return;
      finished = true;
      isShowing = false;
      lastAdShownAt = Date.now();
      transitionsSinceLastAd = 0;
      preloadInterstitial();
      done();
    };

    // Safety timeout so navigation can never stall
    const guard = setTimeout(finish, 8000);

    Promise.resolve(AdMob.showInterstitial())
      .then(function () {
        clearTimeout(guard);
        finish();
      })
      .catch(function () {
        clearTimeout(guard);
        finish();
      });
  }

  window.MM3DAds = {
    init: init,
    preloadInterstitial: preloadInterstitial,
    runTransition: runTransition
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init, { once: true });
  } else {
    init();
  }
})();
