// Scales the 390 x 844 phone screen to fit any window, so the mockup looks the same on a phone or a laptop.
(function () {
  function fit() {
    var stage = document.getElementById('stage');
    var box = document.querySelector('.stage-box');
    if (!stage || !box) return;
    var s = Math.min(window.innerWidth / 390, window.innerHeight / 844);
    if (window.innerWidth > 500) s = Math.min(s * 0.96, 1.25);
    stage.style.transform = 'scale(' + s + ')';
    box.style.width = (390 * s) + 'px';
    box.style.height = (844 * s) + 'px';
  }
  window.addEventListener('resize', fit);
  document.addEventListener('DOMContentLoaded', fit);
  fit();
})();
