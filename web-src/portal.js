// Point the Kiwix link at port 8090 on whatever host this page was loaded from
// (the tailnet name over Tailscale, or 127.0.0.1 on the M2 itself).
(function () {
  var a = document.getElementById("kiwix-link");
  if (a && location.hostname) {
    a.href = location.protocol + "//" + location.hostname + ":8090/";
  }
})();
