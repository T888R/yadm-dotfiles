// ==UserScript==
// @name         Netflix: block AV1, fall back to VP9
// @namespace    local
// @version      1.0
// @description  Make Netflix serve VP9 instead of AV1. Netflix picks a codec by
//               asking the browser what it can play; this answers "no" for AV1.
// @match        https://www.netflix.com/*
// @run-at       document-start
// @grant        none
// ==/UserScript==
//
// WHY THIS EXISTS
// ---------------
// Netflix now serves AV1 (video tags: EVEAV1, EVE_v2, av1-hd-bitrate-capped).
// Under Widevine on Linux the key system is com.widevine.alpha.SW_SECURE_DECODE,
// which mandates a SOFTWARE decode path -- so hardware decode is unavailable no
// matter what VA-API flags are set. AV1 1080p in software (dav1d) is far more
// expensive than VP9, and on Brave/Chromium 158 it loads the machine enough to
// disrupt audio on EVERY output device, not just the audio interface.
//
// Measured on this machine, same title, same CDM (4.10.3112.0):
//   Brave   / Chromium 158 : 20 dropped frames of 4262   -> audible stutter
//   Thorium / Chromium 138 :  2 dropped frames of  742   -> clean
//
// VP9 is in the CDM's codec list (vp8, vp09, avc1, av01), so the fallback is
// available. VP9 software decode is substantially cheaper than AV1.
//
// INSTALL
//   1. Add Violentmonkey or Tampermonkey to Brave
//   2. Create a new script and paste this in
//   3. Reload Netflix and re-check Ctrl+Shift+Alt+D -- the Video Track codec
//      should now read vp09.* instead of av01.*
//
// IF IT DOESN'T TAKE
//   Netflix may probe through a path not covered here. Check the console for
//   the "[block-av1]" lines below to see what it actually asked about, and
//   tell me -- the matcher can be widened.

(function () {
  'use strict';

  const isAv1 = (s) => typeof s === 'string' && /av01|[^a-z]av1[^a-z]?/i.test(s);
  let blocked = 0;

  // 1) MediaSource.isTypeSupported -- the main path Netflix's player uses
  if (window.MediaSource && MediaSource.isTypeSupported) {
    const orig = MediaSource.isTypeSupported.bind(MediaSource);
    MediaSource.isTypeSupported = function (type) {
      if (isAv1(type)) { blocked++; return false; }
      return orig(type);
    };
  }

  // 2) ManagedMediaSource, where present
  if (window.ManagedMediaSource && ManagedMediaSource.isTypeSupported) {
    const orig = ManagedMediaSource.isTypeSupported.bind(ManagedMediaSource);
    ManagedMediaSource.isTypeSupported = function (type) {
      if (isAv1(type)) { blocked++; return false; }
      return orig(type);
    };
  }

  // 3) HTMLMediaElement.canPlayType
  if (window.HTMLMediaElement && HTMLMediaElement.prototype.canPlayType) {
    const orig = HTMLMediaElement.prototype.canPlayType;
    HTMLMediaElement.prototype.canPlayType = function (type) {
      if (isAv1(type)) { blocked++; return ''; }
      return orig.call(this, type);
    };
  }

  // 4) MediaCapabilities.decodingInfo -- modern probe, Netflix uses it too
  if (navigator.mediaCapabilities && navigator.mediaCapabilities.decodingInfo) {
    const orig = navigator.mediaCapabilities.decodingInfo.bind(navigator.mediaCapabilities);
    navigator.mediaCapabilities.decodingInfo = function (cfg) {
      const ct = cfg && cfg.video && cfg.video.contentType;
      if (isAv1(ct)) {
        blocked++;
        return Promise.resolve({ supported: false, smooth: false, powerEfficient: false,
                                 configuration: cfg });
      }
      return orig(cfg);
    };
  }

  // 5) EME capability negotiation -- strip AV1 from requested video capabilities
  if (navigator.requestMediaKeySystemAccess) {
    const orig = navigator.requestMediaKeySystemAccess.bind(navigator);
    navigator.requestMediaKeySystemAccess = function (keySystem, configs) {
      let stripped = configs;
      try {
        stripped = (configs || []).map((c) => {
          if (!c || !Array.isArray(c.videoCapabilities)) return c;
          const kept = c.videoCapabilities.filter((v) => !isAv1(v && v.contentType));
          if (kept.length !== c.videoCapabilities.length) {
            blocked++;
            return Object.assign({}, c, { videoCapabilities: kept.length ? kept
                                                                         : c.videoCapabilities });
          }
          return c;
        });
      } catch (e) { /* fall through with originals */ }
      return orig(keySystem, stripped);
    };
  }

  setTimeout(() => console.log('[block-av1] AV1 probes refused so far:', blocked), 8000);
})();
