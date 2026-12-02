/*
 * Rabbit's Journey — custom ad hook for the web build.
 *
 * The script is inert by default: with `enabled: false` (or without a client
 * id) it makes no network requests and touches no DOM. Configure it before
 * `ads.js` runs, for example in a small inline script in index.html:
 *
 *   <script>
 *     window.RABBIT_ADS = {
 *       enabled: true,
 *       provider: 'adsense',
 *       client: 'ca-pub-0000000000000000',
 *       slot: '1234567890',
 *       position: 'bottom'
 *     };
 *   </script>
 *   <script src="ads.js" defer></script>
 *
 * The banner is placed in a fixed strip at the top or bottom edge and reserves
 * space, so it never covers the game controls. AdSense needs an approved
 * account, a live ads.txt and a privacy policy; see docs/ads.md.
 */
(function () {
  'use strict';

  var defaults = {
    enabled: false,
    provider: 'adsense',
    client: '',
    slot: '',
    position: 'bottom', // 'top' | 'bottom'
    testMode: true,
  };

  var config = Object.assign({}, defaults, window.RABBIT_ADS || {});
  var banner = null;
  var bannerHeight = 60;

  function debug() {
    if (!config.testMode || !window.console) return;
    var args = Array.prototype.slice.call(arguments);
    args.unshift('[rabbit-ads]');
    console.info.apply(console, args);
  }

  function isConfigured() {
    return !!config.enabled && !!config.client && !!config.slot;
  }

  function injectStyles() {
    if (document.getElementById('rabbit-ad-styles')) return;
    var style = document.createElement('style');
    style.id = 'rabbit-ad-styles';
    style.textContent = [
      '#rabbit-ad-banner{position:fixed;left:0;right:0;z-index:9;',
      'display:flex;align-items:center;justify-content:center;',
      'background:#FFF7E8;border-color:#3A3226;',
      'box-sizing:content-box;overflow:hidden;}',
      '#rabbit-ad-banner[data-pos="top"]{top:0;border-bottom:2px solid #3A3226;}',
      '#rabbit-ad-banner[data-pos="bottom"]{bottom:0;border-top:2px solid #3A3226;}',
      '#rabbit-ad-banner .rabbit-ad-label{position:absolute;top:2px;left:4px;',
      'font:10px/1 system-ui,sans-serif;color:#6E6252;letter-spacing:.04em;}',
    ].join('');
    document.head.appendChild(style);
  }

  function loadAdsense() {
    if (document.querySelector('script[data-rabbit-adsense]')) return;
    var script = document.createElement('script');
    script.async = true;
    script.crossOrigin = 'anonymous';
    script.src =
      'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=' +
      encodeURIComponent(config.client);
    script.setAttribute('data-rabbit-adsense', 'true');
    document.head.appendChild(script);
  }

  function reserveSpace(height) {
    // Flutter sizes itself to the window, so the banner needs its own room.
    bannerHeight = height;
    var root = document.querySelector('flutter-view') || document.body;
    root.style.paddingTop = config.position === 'top' ? height + 'px' : '';
    root.style.paddingBottom = config.position === 'bottom' ? height + 'px' : '';
    window.dispatchEvent(new Event('resize'));
  }

  function showBanner() {
    if (!isConfigured()) {
      debug('banner requested but ads are not configured');
      return false;
    }
    if (banner) return true;

    injectStyles();
    banner = document.createElement('div');
    banner.id = 'rabbit-ad-banner';
    banner.setAttribute('data-pos', config.position === 'top' ? 'top' : 'bottom');

    var label = document.createElement('span');
    label.className = 'rabbit-ad-label';
    label.textContent = 'AD';
    banner.appendChild(label);

    var ins = document.createElement('ins');
    ins.className = 'adsbygoogle';
    ins.style.display = 'block';
    ins.style.width = '100%';
    ins.style.height = bannerHeight + 'px';
    ins.setAttribute('data-ad-client', config.client);
    ins.setAttribute('data-ad-slot', config.slot);
    ins.setAttribute('data-ad-format', 'horizontal');
    ins.setAttribute('data-full-width-responsive', 'true');
    banner.appendChild(ins);

    document.body.appendChild(banner);
    reserveSpace(bannerHeight);

    loadAdsense();
    (window.adsbygoogle = window.adsbygoogle || []).push({});
    debug('banner shown');
    return true;
  }

  function hideBanner() {
    if (!banner) return;
    banner.remove();
    banner = null;
    reserveSpace(0);
    debug('banner hidden');
  }

  /**
   * Interstitial hook. AdSense has no interstitial format for canvas games;
   * use Google Ad Manager, or show a full-screen HTML ad between levels.
   * Returns a promise so the game can await the result.
   */
  function showInterstitial() {
    debug('no interstitial provider configured');
    return Promise.resolve(false);
  }

  window.RabbitAds = {
    config: config,
    configured: isConfigured,
    showBanner: showBanner,
    hideBanner: hideBanner,
    showInterstitial: showInterstitial,
  };

  if (isConfigured()) {
    // Give Flutter a frame to mount before inserting the slot.
    window.addEventListener('flutter-first-frame', function () {
      setTimeout(showBanner, 400);
    });
  } else {
    debug('disabled — set window.RABBIT_ADS to enable');
  }
})();
