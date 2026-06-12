// </html> -->
//
// <!DOCTYPE html>
// <html>
//
// <head>
// <meta charset="utf-8" />
// <meta name="viewport" content="width=device-width, initial-scale=1" />
// <title>Maamaas – Opening app…</title>
// <script>
// (function () {
// const params = new URLSearchParams(window.location.search);
//
// const referralCode = params.get("referralCode");
// const campaignId = params.get("campaignId");
//
// let playStore =
// "https://play.google.com/store/apps/details?id=com.maamaas.app";
//
// let appUrl = null;
//
// if (referralCode) {
// appUrl =
// "intent://referral?referralCode=" +
// encodeURIComponent(referralCode) +
// "#Intent;scheme=https;package=com.maamaas.app;end;";
//
// playStore += "&referrer=" + encodeURIComponent("referralCode=" + referralCode);
// }
//
// else if (campaignId) {
// appUrl =
// "intent://campaign?campaignId=" +
// encodeURIComponent(campaignId) +
// "#Intent;scheme=https;package=com.maamaas.app;end;";
//
// playStore += "&referrer=" + encodeURIComponent("campaignId=" + campaignId);
// }
//
// else {
// window.location.href = playStore;
// return;
// }
//
// // fallback timer
// let hasBlurred = false;
//
// const timer = setTimeout(function () {
// if (!hasBlurred) {
// window.location.href = playStore;
// }
// }, 2000);
//
// window.addEventListener("blur", function () {
// hasBlurred = true;
// clearTimeout(timer);
// });
//
// // OPEN APP (IMPORTANT FIX)
// window.location.href = appUrl;
//
// })();
// </script>
//
//
//
// </head>
//
// <body>
// <p style="font-family:sans-serif;text-align:center;padding-top:80px;color:#444">
// Opening Maamaas…<br><br>
// <a href="https://play.google.com/store/apps/details?id=com.maamaas.app" style="font-size:13px;color:#aaa">
// Tap here if nothing happens
// </a>
// </p>
// </body>
//
// </html>
//