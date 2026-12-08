"use strict";

if ("serviceWorker" in navigator && location.protocol !== "file:") {
  navigator.serviceWorker.register("./service-worker.js").catch(error => {
    console.warn("Le mode hors ligne de Shōgrid est indisponible.", error);
  });
}
