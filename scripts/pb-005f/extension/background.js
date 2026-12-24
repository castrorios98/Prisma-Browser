console.log("PB005F BG LOADED");
browser.tabs.onUpdated.addListener((tabId, changeInfo, tab) => {
  if (changeInfo.url) {
    console.log("PB005F onUpdated tab=" + tabId + " url=" + changeInfo.url);
  }
});