// Plays a video, muted, while at least half of it is on screen, and pauses it
// when it leaves. Only videos with data-autoplay are touched:
// data-autoplay="loop" keeps looping, data-autoplay="once" plays to the end
// and then stays put. Nothing starts on its own when the reader has asked for
// reduced motion (checked live, so a change takes effect at once), and a
// video the reader pauses is left alone from then on.
// The controls stay in every case.
(function () {
  var videos = document.querySelectorAll("video[data-autoplay]");
  if (!videos.length || !("IntersectionObserver" in window)) return;
  var still = window.matchMedia("(prefers-reduced-motion: reduce)");

  var off = new WeakSet();   // finished "once" videos and ones the reader paused
  var ours = new WeakSet();  // pauses made by this script, not by the reader

  var watch = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      var v = entry.target;
      if (off.has(v)) return;
      if (entry.isIntersecting && !still.matches) {
        v.muted = true;
        v.playsInline = true;
        if (v.preload === "none") v.preload = "auto";
        var started = v.play();
        if (started && started.catch) started.catch(function () {});
      } else if (!v.paused) {
        ours.add(v);
        v.pause();
      }
    });
  }, { threshold: 0.5 });

  videos.forEach(function (v) {
    if (v.dataset.autoplay === "once") {
      v.loop = false;
      v.addEventListener("ended", function () { off.add(v); });
    }
    v.addEventListener("pause", function () {
      if (ours.has(v)) ours.delete(v);
      else if (!v.ended) off.add(v);
    });
    watch.observe(v);
  });

  // The reader can turn reduced motion on or off while the page is open: stop
  // what this script started, or let the observer start it again on the next
  // scroll. A video the reader started by hand is theirs and is left alone.
  var onChange = function () {
    if (!still.matches) return;
    videos.forEach(function (v) {
      if (!v.paused && v.muted) { ours.add(v); v.pause(); }
    });
  };
  if (still.addEventListener) still.addEventListener("change", onChange);
  else if (still.addListener) still.addListener(onChange);
})();
